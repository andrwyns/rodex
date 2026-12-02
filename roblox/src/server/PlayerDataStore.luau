--!strict
--[[
	PlayerDataStore: session-locked player persistence on GlobalDataStore.

	Guarantees, given a working DataStoreService:
	  * Every read and write goes through UpdateAsync. Loading atomically
	    writes this server's session lock; saving succeeds only while the key
	    still holds that lock, so a server that lost its session can never
	    overwrite newer data written elsewhere.
	  * A missing key (new player) and a failed read are different outcomes.
	    A failed or refused load produces no profile, so there is nothing that
	    could later save default data over a real record.
	  * Locks held by another server are respected until they expire
	    (`lockExpiry`, refreshed by every autosave). A crashed server's lock
	    therefore blocks that player for up to `lockExpiry` seconds.
	  * PlayerRemoving and BindToClose share one idempotent release, so a
	    profile is saved and unlocked once even when both fire.
	  * Request failures are retried with bounded exponential backoff.

	Not provided (use a mature library such as ProfileStore if you need
	them): cross-key transactions, global/offline updates, versioned
	rollback, Messaging-based lock stealing, data size budgeting.

	Schema migrations run inside UpdateAsync and must be pure and non-yielding.

	Profile mutations go through `profile:update(fn)`, which applies `fn` to a
	copy and commits only if it returns without error. `fn` must not yield.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

export type Options = {
	storeName: string,
	template: { [string]: any },
	keyPrefix: string?,
	schemaVersion: number?,
	migrate: ((data: { [string]: any }, fromVersion: number) -> { [string]: any })?,
	autosaveInterval: number?,
	lockExpiry: number?,
	maxRequestAttempts: number?,
	lockWaitAttempts: number?,
	lockRetryDelay: number?,
	retryBaseDelay: number?,
	shutdownBudget: number?,
	onSessionLost: ((player: Player) -> ())?,
	onLoadFailed: ((player: Player, reason: string) -> ())?,
	dataStore: GlobalDataStore?,
}

type Waiter = { threads: { thread }, done: boolean, value: any }

local function newWaiter(): Waiter
	return { threads = {}, done = false, value = nil }
end

local function resolve(waiter: Waiter, value: any)
	if waiter.done then
		return
	end
	waiter.done = true
	waiter.value = value
	local threads = waiter.threads
	waiter.threads = {}
	for _, thread in threads do
		task.spawn(thread, value)
	end
end

-- Yields until `waiter` resolves or `timeout` seconds pass (returns nil on timeout).
local function await(waiter: Waiter, timeout: number?): any
	if waiter.done then
		return waiter.value
	end
	local thread = coroutine.running()
	local finished = false
	local wrapped = coroutine.create(function(value)
		if not finished then
			finished = true
			task.spawn(thread, value)
		end
	end)
	table.insert(waiter.threads, wrapped)
	if timeout then
		task.delay(timeout, function()
			if not finished then
				finished = true
				local index = table.find(waiter.threads, wrapped)
				if index then
					table.remove(waiter.threads, index)
				end
				task.spawn(thread, nil)
			end
		end)
	end
	return coroutine.yield()
end

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value :: any do
		copy[deepCopy(key)] = deepCopy(item)
	end
	return copy :: any
end

local Profile = {}
Profile.__index = Profile

export type Profile = typeof(setmetatable(
	{} :: {
		Player: Player,
		Data: { [string]: any },
		IsNew: boolean,
		_owner: any,
		_key: string,
		_sessionId: string,
		_active: boolean,
		_releasing: boolean,
		_version: number,
		_savedVersion: number,
		_saving: boolean,
		_saveQueue: { thread },
		_release: Waiter?,
	},
	Profile
))

function Profile.isActive(self: Profile): boolean
	return self._active and not self._releasing
end

-- Applies `mutate` to a copy of Data and commits it if `mutate` succeeds.
-- Returns the new data version, or nil when the profile is not writable.
function Profile.update(self: Profile, mutate: (data: { [string]: any }) -> ()): number?
	if not self:isActive() then
		return nil
	end
	local draft = deepCopy(self.Data)
	mutate(draft)
	self.Data = draft
	self._version += 1
	return self._version
end

-- True once a successful write includes the given data version.
function Profile.isSaved(self: Profile, version: number): boolean
	return self._savedVersion >= version
end

-- Writes the current data. Returns true when the write succeeded under this
-- server's session lock.
function Profile.saveAsync(self: Profile): boolean
	if not self._active then
		return false
	end
	return self._owner:_save(self, false)
end

local PlayerDataStore = {}
PlayerDataStore.__index = PlayerDataStore

export type PlayerDataStore = typeof(setmetatable(
	{} :: {
		_options: Options,
		_store: GlobalDataStore,
		_profiles: { [Player]: Profile },
		_loads: { [Player]: Waiter },
		_releases: { [Player]: Waiter },
		_connections: { RBXScriptConnection },
		_running: boolean,
		_closing: boolean,
		_random: Random,
	},
	PlayerDataStore
))

function PlayerDataStore.new(options: Options): PlayerDataStore
	assert(type(options.storeName) == "string", "storeName is required")
	assert(type(options.template) == "table", "template is required")
	local autosave = options.autosaveInterval or 60
	local expiry = options.lockExpiry or 300
	assert(expiry > autosave * 2, "lockExpiry must exceed two autosave intervals so live sessions keep their lock")
	return setmetatable({
		_options = options,
		_store = options.dataStore or DataStoreService:GetDataStore(options.storeName),
		_profiles = {},
		_loads = {},
		_releases = {},
		_connections = {},
		_running = false,
		_closing = false,
		_random = Random.new(),
	}, PlayerDataStore)
end

function PlayerDataStore._backoff(self: PlayerDataStore, attempt: number): number
	local base = self._options.retryBaseDelay or 1
	return math.min(base * 2 ^ (attempt - 1), 16) * (0.75 + 0.5 * self._random:NextNumber())
end

function PlayerDataStore._key(self: PlayerDataStore, player: Player): string
	return (self._options.keyPrefix or "player_") .. tostring(player.UserId)
end

-- Loads the player's data and takes the session lock. Returns the profile, or
-- nil and a reason when the session or data cannot be opened.
function PlayerDataStore.loadAsync(self: PlayerDataStore, player: Player): (Profile?, string?)
	local existing = self._profiles[player]
	if existing then
		return existing, nil
	end
	local pending = self._loads[player]
	if pending then
		local result = await(pending)
		return result and result.profile, result and result.reason
	end
	local waiter = newWaiter()
	self._loads[player] = waiter
	local profile, reason = self:_load(player)
	self._loads[player] = nil
	resolve(waiter, { profile = profile, reason = reason })
	return profile, reason
end

function PlayerDataStore._load(self: PlayerDataStore, player: Player): (Profile?, string?)
	local options = self._options
	local key = self:_key(player)
	local sessionId = HttpService:GenerateGUID(false)
	local expiry = options.lockExpiry or 300
	local schema = options.schemaVersion or 1
	local errors, lockWaits = 0, 0
	local maxErrors = options.maxRequestAttempts or 4
	local maxLockWaits = options.lockWaitAttempts or 6

	while true do
		if self._closing then
			return nil, "closing"
		end
		if player.Parent ~= Players then
			return nil, "left"
		end
		local outcome = "error"
		local ok, result = pcall(function()
			return self._store:UpdateAsync(
				key,
				function(stored: any, keyInfo: DataStoreKeyInfo?): (any, { number }?, any)
					local now = os.time()
					local session = { id = sessionId, jobId = game.JobId, time = now }
					if stored == nil then
						outcome = "new"
						return { data = deepCopy(options.template), schema = schema, session = session },
							{ player.UserId },
							keyInfo and keyInfo:GetMetadata()
					end
					if type(stored) ~= "table" or type(stored.data) ~= "table" then
						outcome = "corrupt"
						return nil, nil, nil
					end
					local held = stored.session
					if
						type(held) == "table"
						and held.id ~= sessionId
						and type(held.time) == "number"
						and now - held.time < expiry
					then
						outcome = "locked"
						return nil, nil, nil
					end
					local fromVersion = if stored.schema == nil then 1 else stored.schema
					if type(fromVersion) ~= "number" then
						outcome = "corrupt"
						return nil, nil, nil
					end
					if fromVersion > schema then
						outcome = "newer schema"
						return nil, nil, nil
					end
					if fromVersion < schema and options.migrate then
						-- A failed migration must leave both the data and its lock untouched.
						local migrated, data = pcall(options.migrate, stored.data, fromVersion)
						if not migrated or type(data) ~= "table" then
							outcome = "migration failed"
							return nil, nil, nil
						end
						stored.data = data
						stored.schema = schema
					end
					outcome = if type(held) == "table" and held.id ~= sessionId then "takeover" else "loaded"
					stored.session = session
					return stored, { player.UserId }, keyInfo and keyInfo:GetMetadata()
				end
			)
		end)

		if ok and (outcome == "new" or outcome == "loaded" or outcome == "takeover") then
			local record = result :: any
			local data = record.data
			for field, default in options.template do
				if data[field] == nil then
					data[field] = deepCopy(default)
				end
			end
			local profile: Profile = setmetatable(
				{
					Player = player,
					Data = data,
					IsNew = outcome == "new",
					_owner = self,
					_key = key,
					_sessionId = sessionId,
					_active = true,
					_releasing = false,
					_version = 0,
					_savedVersion = 0,
					_saving = false,
					_saveQueue = {},
					_release = nil,
				} :: any,
				Profile
			)
			if outcome == "takeover" then
				warn(string.format("[PlayerDataStore] took over an expired session lock for %d", player.UserId))
			end
			self._profiles[player] = profile
			if player.Parent ~= Players or self._closing then
				-- The player left (or the server began closing) while loading.
				self:_releaseProfile(player, profile)
				return nil, "left"
			end
			return profile, nil
		elseif ok and (outcome == "corrupt" or outcome == "newer schema" or outcome == "migration failed") then
			return nil, outcome
		elseif ok and outcome == "locked" then
			lockWaits += 1
			if lockWaits >= maxLockWaits then
				return nil, "locked"
			end
			task.wait(options.lockRetryDelay or 5)
		else
			errors += 1
			if errors >= maxErrors then
				return nil, "error: " .. tostring(result)
			end
			task.wait(self:_backoff(errors))
		end
	end
end

-- Serialized write of the current data. `release` also clears the lock.
function PlayerDataStore._save(self: PlayerDataStore, profile: Profile, release: boolean): boolean
	while profile._saving do
		table.insert(profile._saveQueue, coroutine.running())
		coroutine.yield()
	end
	if not profile._active then
		return false
	end
	profile._saving = true
	local snapshot = deepCopy(profile.Data)
	local version = profile._version
	local schema = self._options.schemaVersion or 1
	local maxErrors = self._options.maxRequestAttempts or 4
	local saved = false
	for attempt = 1, maxErrors do
		local outcome = "error"
		local ok, err = pcall(function()
			self._store:UpdateAsync(
				profile._key,
				function(stored: any, keyInfo: DataStoreKeyInfo?): (any, { number }?, any)
					if
						type(stored) ~= "table"
						or type(stored.session) ~= "table"
						or stored.session.id ~= profile._sessionId
					then
						outcome = "lost"
						return nil, nil, nil
					end
					stored.data = snapshot
					stored.schema = schema
					stored.savedAt = os.time()
					if release then
						stored.session = nil
					else
						stored.session.time = os.time()
					end
					outcome = "saved"
					return stored, { profile.Player.UserId }, keyInfo and keyInfo:GetMetadata()
				end
			)
		end)
		if ok and outcome == "saved" then
			saved = true
			profile._savedVersion = math.max(profile._savedVersion, version)
			break
		elseif ok and outcome == "lost" then
			self:_invalidate(profile)
			break
		end
		warn(string.format("[PlayerDataStore] save attempt %d for %s failed: %s", attempt, profile._key, tostring(err)))
		if attempt < maxErrors then
			task.wait(self:_backoff(attempt))
		end
	end
	if release then
		profile._active = false
	end
	profile._saving = false
	-- Wake every queued writer; the first to run takes the next turn and the
	-- rest queue again (or return if the profile was released meanwhile).
	local queued = profile._saveQueue
	profile._saveQueue = {}
	for _, thread in queued do
		task.spawn(thread)
	end
	return saved
end

function PlayerDataStore._invalidate(self: PlayerDataStore, profile: Profile)
	if not profile._active then
		return
	end
	profile._active = false
	if rawequal(self._profiles[profile.Player], profile) then
		self._profiles[profile.Player] = nil
	end
	warn(string.format("[PlayerDataStore] session lost for %s; another server owns this data", profile._key))
	local handler = self._options.onSessionLost
	if handler then
		task.spawn(handler, profile.Player)
	elseif profile.Player.Parent == Players then
		profile.Player:Kick("Your data was opened on another server. Please rejoin.")
	end
end

-- Returns the loaded, writable profile for `player`, or nil.
function PlayerDataStore.getProfile(self: PlayerDataStore, player: Player): Profile?
	local profile = self._profiles[player]
	if profile and profile:isActive() then
		return profile
	end
	return nil
end

-- Waits for an in-progress load. Returns nil if loading failed, the player
-- left, or `timeout` passed.
function PlayerDataStore.waitForProfile(self: PlayerDataStore, player: Player, timeout: number?): Profile?
	local profile = self:getProfile(player)
	if profile then
		return profile
	end
	local pending = self._loads[player]
	if pending == nil then
		return nil
	end
	local result = await(pending, timeout)
	local loaded = result and result.profile
	if loaded and loaded:isActive() then
		return loaded
	end
	return nil
end

-- Final save and unlock. Safe to call repeatedly and from several threads;
-- all callers receive the same result.
function PlayerDataStore.releaseAsync(self: PlayerDataStore, player: Player): boolean
	local pendingLoad = self._loads[player]
	if pendingLoad then
		-- A load that finishes after the player left releases on its own.
		await(pendingLoad)
	end
	local profile = self._profiles[player]
	if not profile then
		local finished = self._releases[player]
		return if finished then await(finished) else true
	end
	return self:_releaseProfile(player, profile)
end

function PlayerDataStore._releaseProfile(self: PlayerDataStore, player: Player, profile: Profile): boolean
	if profile._release then
		return await(profile._release)
	end
	local waiter = newWaiter()
	profile._release = waiter
	self._releases[player] = waiter
	profile._releasing = true
	local saved = self:_save(profile, true)
	profile._active = false
	if rawequal(self._profiles[player], profile) then
		self._profiles[player] = nil
	end
	resolve(waiter, saved)
	if self._releases[player] == waiter then
		self._releases[player] = nil
	end
	if not saved then
		warn(
			string.format(
				"[PlayerDataStore] final save failed for %s; its lock expires in %ds",
				profile._key,
				self._options.lockExpiry or 300
			)
		)
	end
	return saved
end

function PlayerDataStore._autosaveLoop(self: PlayerDataStore)
	local interval = self._options.autosaveInterval or 60
	while self._running do
		local batch = {}
		for _, profile in self._profiles do
			table.insert(batch, profile)
		end
		if #batch == 0 then
			task.wait(interval)
		else
			-- Spread writes across the interval instead of bursting.
			local gap = interval / #batch
			for _, profile in batch do
				if not self._running then
					break
				end
				if profile:isActive() then
					task.spawn(function()
						self:_save(profile, false)
					end)
				end
				task.wait(gap)
			end
		end
	end
end

-- Connects player lifecycle, shutdown and autosave. Call once on the server.
function PlayerDataStore.start(self: PlayerDataStore)
	assert(not self._running, "PlayerDataStore already started")
	self._running = true
	local function onPlayerAdded(player: Player)
		local profile, reason = self:loadAsync(player)
		if profile == nil and reason ~= "left" and reason ~= "closing" and player.Parent == Players then
			local handler = self._options.onLoadFailed
			if handler then
				handler(player, reason or "unknown")
			else
				player:Kick("Your data could not be loaded. Please rejoin in a moment.")
			end
		end
	end
	table.insert(self._connections, (Players.PlayerAdded:Connect(onPlayerAdded)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self:releaseAsync(player)
	end)))
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	game:BindToClose(function()
		-- Roblox allows 30 seconds for all BindToClose callbacks combined.
		self._closing = true
		self._running = false
		local deadline = os.clock() + (self._options.shutdownBudget or 25)
		local remaining = 0
		local allDone = newWaiter()
		local function track(work: () -> ())
			remaining += 1
			task.spawn(function()
				work()
				remaining -= 1
				if remaining == 0 then
					resolve(allDone, true)
				end
			end)
		end
		-- Loads in flight see `_closing` and release whatever they acquired.
		for _, waiter in table.clone(self._loads) do
			track(function()
				await(waiter)
			end)
		end
		for player, profile in table.clone(self._profiles) do
			track(function()
				self:_releaseProfile(player, profile)
			end)
		end
		if remaining > 0 then
			await(allDone, math.max(deadline - os.clock(), 0))
		end
	end)
	task.spawn(function()
		self:_autosaveLoop()
	end)
end

function PlayerDataStore.stop(self: PlayerDataStore)
	self._running = false
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return PlayerDataStore
