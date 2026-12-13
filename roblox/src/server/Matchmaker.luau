--!strict

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

export type SortedMap = {
	GetAsync: (self: any, key: string) -> (any, any),
	SetAsync: (self: any, key: string, value: any, expiration: number, sortKey: any) -> boolean,
	UpdateAsync: (self: any, key: string, transform: (any, any) -> (any, any), expiration: number) -> (any, any),
	RemoveAsync: (self: any, key: string) -> (),
	GetRangeAsync: (self: any, direction: any, count: number) -> { { key: string, value: any, sortKey: any } },
}

export type Mode = {
	placeId: number,
	players: number,
	maxPartySize: number?,
	skill: { base: number, perSecond: number, max: number }?,
	regionAfter: number?,
}

export type Options = {
	modes: { [string]: Mode },
	prefix: string?,
	heartbeat: number?,
	ticketTtl: number?,
	leaseTtl: number?,
	matchTtl: number?,
	claimTimeout: number?,
	pageSize: number?,
	teleportAttempts: number?,
	retryDelay: number?,
	floodDelay: number?,
	departTimeout: number?,
	requestAttempts: number?,
	getSortedMap: ((name: string) -> SortedMap)?,
	onRequeued: ((players: { Player }, reason: string) -> ())?,
}

export type MatchRecord = {
	matchId: string,
	mode: string,
	placeId: number,
	members: { number },
	tickets: { string },
	status: string,
}

export type ReceiverOptions = {
	prefix: string?,
	serverId: string?,
	arrivalTimeout: number?,
	minPlayers: number?,
	lateJoin: boolean?,
	requestAttempts: number?,
	getSortedMap: ((name: string) -> SortedMap)?,
	onReady: (players: { Player }, record: MatchRecord, reason: string) -> (),
	onAbandon: ((players: { Player }, record: MatchRecord?, reason: string) -> ())?,
	onRejected: ((player: Player, reason: string) -> ())?,
}

type Ticket = {
	id: string,
	mode: string,
	members: { number },
	skill: number,
	region: string,
	enqueuedAt: number,
	state: string,
	matchId: string?,
	serverId: string?,
	placeId: number?,
	observedAt: number,
	sentAt: { [number]: number },
	failures: { [number]: number },
}

type Entry = { key: string, value: { [string]: any } }

local function defaultSortedMap(name: string): SortedMap
	return MemoryStoreService:GetSortedMap(name) :: any
end

local function attempt(tries: number, fn: () -> ...any): (boolean, any)
	local ok, result = false, nil
	for index = 1, tries do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if index < tries then
			task.wait(0.5 * 2 ^ (index - 1))
		end
	end
	warn("[Matchmaker] request failed: " .. tostring(result))
	return false, result
end

local function tolerance(mode: Mode, waited: number): number
	local skill = mode.skill
	if skill == nil then
		return math.huge
	end
	return math.min(skill.base + skill.perSecond * math.max(waited, 0), skill.max)
end

local function pick(candidates: { Entry }, target: number): { Entry }?
	local via: { [number]: { Entry } } = { [0] = {} }
	if target == 0 then
		return via[0]
	end
	for _, candidate in candidates do
		local size = candidate.value.size
		for sum = target - size, 0, -1 do
			local base = via[sum]
			if base and via[sum + size] == nil then
				local chosen = table.clone(base)
				table.insert(chosen, candidate)
				via[sum + size] = chosen
			end
		end
		if via[target] then
			return via[target]
		end
	end
	return nil
end

local function waitingValue(ticket: Ticket): { [string]: any }
	return {
		mode = ticket.mode,
		members = table.clone(ticket.members),
		size = #ticket.members,
		skill = ticket.skill,
		region = ticket.region,
		enqueuedAt = ticket.enqueuedAt,
		status = "waiting",
	}
end

local Matchmaker = {}
Matchmaker.__index = Matchmaker

export type Matchmaker = typeof(setmetatable(
	{} :: {
		_options: Options,
		_map: (name: string) -> SortedMap,
		_holder: string,
		_tickets: { [string]: Ticket },
		_byUser: { [number]: string },
		_leader: { [string]: boolean },
		_connections: { RBXScriptConnection },
		_running: boolean,
	},
	Matchmaker
))

function Matchmaker.new(options: Options): Matchmaker
	for name, mode in options.modes do
		assert(type(mode.placeId) == "number", name .. ": placeId is required")
		assert(mode.players >= 1 and mode.players % 1 == 0, name .. ": players must be a positive integer")
		assert((mode.maxPartySize or mode.players) <= mode.players, name .. ": maxPartySize cannot exceed players")
	end
	local heartbeat = options.heartbeat or 5
	assert((options.ticketTtl or 30) > heartbeat * 2, "ticketTtl must exceed two heartbeats")
	assert((options.leaseTtl or 15) > heartbeat * 2, "leaseTtl must exceed two heartbeats")
	assert((options.pageSize or 200) <= 200, "GetRangeAsync returns at most 200 items")
	return setmetatable({
		_options = options,
		_map = options.getSortedMap or defaultSortedMap,
		_holder = HttpService:GenerateGUID(false),
		_tickets = {},
		_byUser = {},
		_leader = {},
		_connections = {},
		_running = false,
	}, Matchmaker)
end

function Matchmaker._tries(self: Matchmaker): number
	return self._options.requestAttempts or 3
end

function Matchmaker._ticketMap(self: Matchmaker, mode: string): SortedMap
	return self._map((self._options.prefix or "MM_") .. "Tickets_" .. mode)
end

function Matchmaker._matchMap(self: Matchmaker): SortedMap
	return self._map((self._options.prefix or "MM_") .. "Matches")
end

function Matchmaker._ticketOf(self: Matchmaker, userId: number): Ticket?
	local id = self._byUser[userId]
	return if id then self._tickets[id] else nil
end

function Matchmaker._present(self: Matchmaker, ticket: Ticket, except: Player?): { Player }
	local list = {}
	for _, userId in ticket.members do
		local player = Players:GetPlayerByUserId(userId)
		if player and player ~= except and self._byUser[userId] == ticket.id then
			table.insert(list, player)
		end
	end
	return list
end

function Matchmaker._forget(self: Matchmaker, ticket: Ticket)
	if self._tickets[ticket.id] == ticket then
		self._tickets[ticket.id] = nil
	end
	for _, userId in ticket.members do
		if self._byUser[userId] == ticket.id then
			self._byUser[userId] = nil
		end
	end
end

function Matchmaker._finish(self: Matchmaker, ticket: Ticket)
	self:_forget(ticket)
	local map = self:_ticketMap(ticket.mode)
	attempt(self:_tries(), function()
		map:RemoveAsync(ticket.id)
	end)
end

function Matchmaker.enqueue(
	self: Matchmaker,
	party: { Player },
	modeName: string,
	skill: number,
	region: string
): (string?, string?)
	local mode = self._options.modes[modeName]
	if mode == nil then
		return nil, "unknown mode"
	end
	if #party == 0 or #party > (mode.maxPartySize or mode.players) then
		return nil, "party size"
	end
	if type(skill) ~= "number" or skill ~= skill or math.abs(skill) == math.huge then
		return nil, "invalid skill"
	end
	if type(region) ~= "string" or #region == 0 or #region > 32 then
		return nil, "invalid region"
	end
	local members = {}
	for _, player in party do
		if player.Parent ~= Players or self._byUser[player.UserId] or table.find(members, player.UserId) then
			return nil, "player unavailable"
		end
		table.insert(members, player.UserId)
	end
	local ticket: Ticket = {
		id = HttpService:GenerateGUID(false),
		mode = modeName,
		members = members,
		skill = skill,
		region = region,
		enqueuedAt = os.time(),
		state = "waiting",
		observedAt = 0,
		sentAt = {},
		failures = {},
	}
	self._tickets[ticket.id] = ticket
	for _, userId in members do
		self._byUser[userId] = ticket.id
	end
	local map = self:_ticketMap(modeName)
	local ok = attempt(self:_tries(), function()
		map:SetAsync(ticket.id, waitingValue(ticket), self._options.ticketTtl or 30, ticket.enqueuedAt)
	end)
	if not ok then
		self:_forget(ticket)
		return nil, "memory store unavailable"
	end
	if self._tickets[ticket.id] ~= ticket then
		self:_finish(ticket)
		return nil, "player unavailable"
	end
	if ticket.members ~= members then
		attempt(self:_tries(), function()
			map:UpdateAsync(ticket.id, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.status ~= "waiting" then
					return nil, nil
				end
				return waitingValue(ticket), sortKey
			end, self._options.ticketTtl or 30)
		end)
	end
	return ticket.id, nil
end

function Matchmaker._cancel(self: Matchmaker, ticket: Ticket): boolean
	local map = self:_ticketMap(ticket.mode)
	local ok, value = attempt(self:_tries(), function()
		return map:UpdateAsync(ticket.id, function(old: any, sortKey: any)
			if type(old) == "table" and old.status ~= "waiting" then
				return nil, nil
			end
			return { status = "cancelled" }, sortKey
		end, self._options.heartbeat or 5)
	end)
	if not ok or value == nil then
		return false
	end
	self:_finish(ticket)
	return true
end

function Matchmaker.cancel(self: Matchmaker, player: Player): boolean
	local ticket = self:_ticketOf(player.UserId)
	if ticket == nil or ticket.state ~= "waiting" then
		return false
	end
	return self:_cancel(ticket)
end

function Matchmaker.ticketOf(self: Matchmaker, player: Player): (string?, string?)
	local ticket = self:_ticketOf(player.UserId)
	if ticket == nil then
		return nil, nil
	end
	return ticket.id, ticket.state
end

function Matchmaker.isLeader(self: Matchmaker, mode: string): boolean
	return self._leader[mode] == true
end

function Matchmaker._requeue(self: Matchmaker, ticket: Ticket, reason: string)
	if self._tickets[ticket.id] ~= ticket then
		return
	end
	local players = self:_present(ticket)
	local members = {}
	for _, player in players do
		table.insert(members, player.UserId)
	end
	if #members == 0 then
		self:_finish(ticket)
		return
	end
	for _, userId in ticket.members do
		if not table.find(members, userId) and self._byUser[userId] == ticket.id then
			self._byUser[userId] = nil
		end
	end
	ticket.members = members
	ticket.state = "waiting"
	ticket.matchId, ticket.serverId, ticket.placeId = nil, nil, nil
	table.clear(ticket.sentAt)
	table.clear(ticket.failures)
	local map = self:_ticketMap(ticket.mode)
	attempt(self:_tries(), function()
		map:UpdateAsync(ticket.id, function()
			return waitingValue(ticket), ticket.enqueuedAt
		end, self._options.ticketTtl or 30)
	end)
	local handler = self._options.onRequeued
	if handler then
		task.spawn(handler, players, reason)
	end
end

function Matchmaker._teleportOptions(_self: Matchmaker, ticket: Ticket)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = ticket.serverId :: string
	options:SetTeleportData({ matchId = ticket.matchId, mode = ticket.mode })
	return options
end

function Matchmaker._teleport(self: Matchmaker, ticket: Ticket)
	local options = self:_teleportOptions(ticket)
	local attempts = self._options.teleportAttempts or 3
	for index = 1, attempts do
		local players = self:_present(ticket)
		if #players == 0 then
			self:_finish(ticket)
			return
		end
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(ticket.placeId :: number, players, options)
		end)
		if self._tickets[ticket.id] ~= ticket or ticket.state ~= "teleporting" then
			return
		end
		if ok then
			local now = os.clock()
			for _, player in players do
				ticket.sentAt[player.UserId] = now
			end
			return
		end
		warn(string.format("[Matchmaker] teleport attempt %d for %s failed: %s", index, ticket.id, tostring(err)))
		if index < attempts then
			task.wait(self._options.retryDelay or 2)
		end
	end
	self:_requeue(ticket, "teleport error")
end

function Matchmaker._retry(
	self: Matchmaker,
	ticket: Ticket,
	player: Player,
	options: Instance?,
	delay: number,
	reason: string
)
	local userId = player.UserId
	local attempts = self._options.teleportAttempts or 3
	ticket.sentAt[userId] = nil
	while true do
		ticket.failures[userId] = (ticket.failures[userId] or 0) + 1
		if ticket.failures[userId] >= attempts then
			self:_requeue(ticket, reason)
			return
		end
		task.wait(delay)
		if self._tickets[ticket.id] ~= ticket or ticket.state ~= "teleporting" or player.Parent ~= Players then
			return
		end
		local ok = pcall(function()
			TeleportService:TeleportAsync(
				ticket.placeId :: number,
				{ player },
				options or self:_teleportOptions(ticket)
			)
		end)
		if ok then
			ticket.sentAt[userId] = os.clock()
			return
		end
	end
end

function Matchmaker._onInitFailed(
	self: Matchmaker,
	player: Player,
	result: Enum.TeleportResult,
	_message: string,
	_placeId: number,
	options: Instance?
)
	local ticket = self:_ticketOf(player.UserId)
	if ticket == nil or ticket.state ~= "teleporting" then
		return
	end
	if result ~= Enum.TeleportResult.Failure and result ~= Enum.TeleportResult.Flooded then
		self:_requeue(ticket, "teleport rejected")
		return
	end
	local delay = if result == Enum.TeleportResult.Flooded
		then self._options.floodDelay or 15
		else self._options.retryDelay or 2
	self:_retry(ticket, player, options, delay, "teleport init failed")
end

function Matchmaker._checkDepartures(self: Matchmaker, ticket: Ticket)
	local timeout = self._options.departTimeout or 30
	local now = os.clock()
	for _, player in self:_present(ticket) do
		local sentAt = ticket.sentAt[player.UserId]
		if sentAt and now - sentAt >= timeout then
			task.spawn(self._retry, self, ticket, player, nil, 0, "never departed")
		end
	end
end

function Matchmaker._onPlayerRemoving(self: Matchmaker, player: Player)
	local ticket = self:_ticketOf(player.UserId)
	if ticket == nil then
		return
	end
	local remaining = self:_present(ticket, player)
	self._byUser[player.UserId] = nil
	if #remaining == 0 then
		if ticket.state == "waiting" then
			self:_cancel(ticket)
		else
			self:_finish(ticket)
		end
	elseif ticket.state == "waiting" then
		local members = {}
		for _, other in remaining do
			table.insert(members, other.UserId)
		end
		ticket.members = members
		local map = self:_ticketMap(ticket.mode)
		attempt(self:_tries(), function()
			map:UpdateAsync(ticket.id, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.status ~= "waiting" then
					return nil, nil
				end
				return waitingValue(ticket), sortKey
			end, self._options.ticketTtl or 30)
		end)
	end
end

function Matchmaker._service(self: Matchmaker, ticket: Ticket)
	if self._tickets[ticket.id] ~= ticket then
		return
	end
	if ticket.state == "teleporting" then
		self:_checkDepartures(ticket)
	end
	local map = self:_ticketMap(ticket.mode)
	local ok, value = pcall(function()
		return map:UpdateAsync(ticket.id, function(old: any, sortKey: any)
			if old ~= nil then
				return old, sortKey
			elseif ticket.state == "waiting" then
				return waitingValue(ticket), ticket.enqueuedAt
			end
			return nil, nil
		end, self._options.ticketTtl or 30)
	end)
	if not ok or type(value) ~= "table" or self._tickets[ticket.id] ~= ticket then
		return
	end
	if ticket.state == "waiting" and value.status == "matched" then
		ticket.state = "matched"
		ticket.matchId, ticket.serverId = value.matchId, value.serverId
		ticket.observedAt = os.clock()
	elseif ticket.state == "matched" and value.status == "waiting" then
		ticket.state = "waiting"
		ticket.matchId, ticket.serverId = nil, nil
	end
	if ticket.state ~= "matched" then
		return
	end
	local matches = self:_matchMap()
	local fetched, record = pcall(function()
		return matches:GetAsync(ticket.serverId :: string)
	end)
	if fetched and type(record) == "table" and record.status == "ready" and record.matchId == ticket.matchId then
		ticket.placeId = record.placeId
		ticket.state = "teleporting"
		task.spawn(self._teleport, self, ticket)
	elseif os.clock() - ticket.observedAt >= (self._options.claimTimeout or 30) then
		self:_requeue(ticket, "match not confirmed")
	end
end

function Matchmaker._lease(self: Matchmaker, modeName: string): boolean
	local leases = self._map((self._options.prefix or "MM_") .. "Leases")
	local holder = self._holder
	local ok, value = pcall(function()
		return leases:UpdateAsync(modeName, function(old: any)
			if type(old) == "table" and old.holder ~= holder then
				return nil, nil
			end
			return { holder = holder }, nil
		end, self._options.leaseTtl or 15)
	end)
	local leader = ok and type(value) == "table" and value.holder == holder
	self._leader[modeName] = leader
	return leader
end

function Matchmaker._release(self: Matchmaker, map: SortedMap, keys: { string }, matchId: string)
	for _, key in keys do
		attempt(self:_tries(), function()
			map:UpdateAsync(key, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.matchId ~= matchId then
					return nil, nil
				end
				old.status, old.matchId, old.serverId = "waiting", nil, nil
				return old, sortKey
			end, self._options.ticketTtl or 30)
		end)
	end
end

function Matchmaker._form(self: Matchmaker, modeName: string, mode: Mode, group: { Entry }): boolean
	local tickets = self:_ticketMap(modeName)
	local matches = self:_matchMap()
	local matchId = HttpService:GenerateGUID(false)
	local serverId = HttpService:GenerateGUID(false)
	local record: MatchRecord = {
		matchId = matchId,
		mode = modeName,
		placeId = mode.placeId,
		members = {},
		tickets = {},
		status = "forming",
	}
	for _, entry in group do
		table.insert(record.tickets, entry.key)
		for _, userId in entry.value.members do
			table.insert(record.members, userId)
		end
	end
	local matchTtl = self._options.matchTtl or 300
	local reserved = attempt(1, function()
		matches:SetAsync(serverId, record, matchTtl, nil)
	end)
	if not reserved then
		return false
	end
	local claimed = {}
	for _, entry in group do
		local ok, value = attempt(1, function()
			return tickets:UpdateAsync(entry.key, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.status ~= "waiting" or old.size ~= entry.value.size then
					return nil, nil
				end
				old.status, old.matchId, old.serverId = "matched", matchId, serverId
				return old, sortKey
			end, self._options.ticketTtl or 30)
		end)
		if not ok or value == nil then
			self:_release(tickets, claimed, matchId)
			attempt(1, function()
				matches:RemoveAsync(serverId)
			end)
			return false
		end
		table.insert(claimed, entry.key)
	end
	local confirmed, ready = attempt(1, function()
		return matches:UpdateAsync(serverId, function(old: any)
			if type(old) ~= "table" or old.status ~= "forming" then
				return nil, nil
			end
			old.status = "ready"
			return old, nil
		end, matchTtl)
	end)
	if not confirmed or ready == nil then
		self:_release(tickets, claimed, matchId)
		attempt(1, function()
			matches:RemoveAsync(serverId)
		end)
		return false
	end
	return true
end

function Matchmaker._match(self: Matchmaker, modeName: string, mode: Mode): number
	local map = self:_ticketMap(modeName)
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, self._options.pageSize or 200)
	end)
	if not ok then
		warn("[Matchmaker] reading " .. modeName .. " tickets failed: " .. tostring(items))
		return 0
	end
	local pool: { Entry } = {}
	for _, item in items do
		local value = item.value
		if
			type(value) == "table"
			and value.status == "waiting"
			and type(value.size) == "number"
			and value.size >= 1
			and value.size % 1 == 0
			and type(value.skill) == "number"
			and type(value.enqueuedAt) == "number"
			and type(value.members) == "table"
		then
			table.insert(pool, { key = item.key, value = value })
		end
	end
	local now = os.time()
	local used: { [string]: boolean } = {}
	local formed = 0
	for index, anchor in pool do
		if not self._leader[modeName] then
			break
		end
		if not used[anchor.key] and anchor.value.size <= mode.players then
			local waited = now - anchor.value.enqueuedAt
			local allowed = tolerance(mode, waited)
			local anyRegion = mode.regionAfter ~= nil and waited >= mode.regionAfter
			local candidates = {}
			for other = index + 1, #pool do
				local candidate = pool[other]
				local value = candidate.value
				if
					not used[candidate.key]
					and math.abs(value.skill - anchor.value.skill) <= allowed
					and (anyRegion or value.region == anchor.value.region)
				then
					table.insert(candidates, candidate)
				end
			end
			local rest = pick(candidates, mode.players - anchor.value.size)
			if rest then
				local group = { anchor }
				for _, entry in rest do
					table.insert(group, entry)
				end
				for _, entry in group do
					used[entry.key] = true
				end
				if self:_form(modeName, mode, group) then
					formed += 1
				end
			end
		end
	end
	return formed
end

function Matchmaker.tick(self: Matchmaker)
	local tickets = {}
	for _, ticket in self._tickets do
		table.insert(tickets, ticket)
	end
	for _, ticket in tickets do
		self:_service(ticket)
	end
	for modeName, mode in self._options.modes do
		if self:_lease(modeName) then
			self:_match(modeName, mode)
		end
	end
end

function Matchmaker.start(self: Matchmaker): Matchmaker
	assert(not self._running, "Matchmaker already started")
	self._running = true
	table.insert(
		self._connections,
		(
			TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
				self:_onInitFailed(player, result, message, placeId, options)
			end)
		)
	)
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self:_onPlayerRemoving(player)
	end)))
	task.spawn(function()
		while self._running do
			local ok, err = pcall(self.tick, self)
			if not ok then
				warn("[Matchmaker] tick failed: " .. tostring(err))
			end
			task.wait(self._options.heartbeat or 5)
		end
	end)
	return self
end

function Matchmaker.stop(self: Matchmaker)
	self._running = false
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

local Receiver = {}
Receiver.__index = Receiver

export type Receiver = typeof(setmetatable(
	{} :: {
		record: MatchRecord?,
		started: boolean,
		closed: boolean,
		_options: ReceiverOptions,
		_admitted: { [Player]: boolean },
		_loaded: boolean,
		_waiting: { thread },
		_connections: { RBXScriptConnection },
	},
	Receiver
))

function Matchmaker.receive(options: ReceiverOptions): Receiver
	assert(type(options.onReady) == "function", "onReady is required")
	return setmetatable({
		record = nil :: MatchRecord?,
		started = false,
		closed = false,
		_options = options,
		_admitted = {},
		_loaded = false,
		_waiting = {},
		_connections = {},
	}, Receiver)
end

local function teleportHint(player: Player): string?
	local ok, data = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	if ok and type(data) == "table" and type(data.matchId) == "string" then
		return data.matchId
	end
	return nil
end

function Receiver.isAdmitted(self: Receiver, player: Player): boolean
	return self._admitted[player] == true and player.Parent == Players
end

function Receiver.admitted(self: Receiver): { Player }
	local list = {}
	for player in self._admitted do
		if player.Parent == Players then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a: Player, b: Player): boolean
		return a.UserId < b.UserId
	end)
	return list
end

function Receiver._reject(self: Receiver, player: Player, reason: string)
	local handler = self._options.onRejected
	if handler then
		task.spawn(handler, player, reason)
	else
		player:Kick("This match server is not expecting you.")
	end
end

function Receiver._begin(self: Receiver, reason: string)
	local record = self.record
	if self.started or self.closed or record == nil then
		return
	end
	self.started = true
	local onReady = self._options.onReady
	local players = self:admitted()
	local ok, err = pcall(function()
		onReady(players, record, reason)
	end)
	if not ok then
		warn("[Matchmaker] onReady failed: " .. tostring(err))
	end
end

function Receiver._abandon(self: Receiver, reason: string)
	if self.started or self.closed then
		return
	end
	self.closed = true
	local handler = self._options.onAbandon
	if handler then
		task.spawn(handler, self:admitted(), self.record, reason)
	end
end

function Receiver._arrive(self: Receiver, player: Player)
	if not self._loaded then
		table.insert(self._waiting, coroutine.running())
		coroutine.yield()
	end
	if player.Parent ~= Players then
		return
	end
	local record = self.record
	if record == nil or self.closed then
		self:_reject(player, "no match")
		return
	end
	local hint = teleportHint(player)
	if hint ~= nil and hint ~= record.matchId then
		warn(string.format("[Matchmaker] %d arrived with teleport data for another match", player.UserId))
	end
	if not table.find(record.members, player.UserId) then
		self:_reject(player, "not in match")
		return
	end
	if self.started and not self._options.lateJoin then
		self:_reject(player, "match started")
		return
	end
	self._admitted[player] = true
	if not self.started and #self:admitted() == #record.members then
		self:_begin("complete")
	end
end

function Receiver._load(self: Receiver)
	local options = self._options
	local serverId = options.serverId or game.PrivateServerId
	local record = nil
	if serverId ~= "" then
		local matches = (options.getSortedMap or defaultSortedMap)((options.prefix or "MM_") .. "Matches")
		local ok, value = attempt(options.requestAttempts or 5, function()
			return matches:GetAsync(serverId)
		end)
		if ok and type(value) == "table" and value.status == "ready" and type(value.members) == "table" then
			record = value
		end
	end
	self.record = record
	self._loaded = true
	local waiting = self._waiting
	self._waiting = {}
	for _, thread in waiting do
		task.spawn(thread)
	end
	if record == nil then
		self:_abandon("no match record")
		return
	end
	task.delay(options.arrivalTimeout or 60, function()
		if self.started or self.closed then
			return
		end
		local arrived = #self:admitted()
		if arrived > 0 and arrived >= (options.minPlayers or #record.members) then
			self:_begin("timeout")
		else
			self:_abandon("timeout")
		end
	end)
end

function Receiver.start(self: Receiver): Receiver
	assert(#self._connections == 0, "Receiver already started")
	table.insert(self._connections, (Players.PlayerAdded:Connect(function(player: Player)
		self:_arrive(player)
	end)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self._admitted[player] = nil
	end)))
	for _, player in Players:GetPlayers() do
		task.spawn(self._arrive, self, player)
	end
	task.spawn(self._load, self)
	return self
end

function Receiver.stop(self: Receiver)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return Matchmaker
