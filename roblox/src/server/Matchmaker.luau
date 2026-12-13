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
	GetRangeAsync: (
		self: any,
		direction: any,
		count: number,
		exclusiveLowerBound: any?,
		exclusiveUpperBound: any?
	) -> { { key: string, value: any, sortKey: any } },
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
	shards: number?,
	scanLimit: number?,
	matchesPerTick: number?,
	backfillScan: number?,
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
	skill: number?,
	region: string?,
	fills: { { id: string, members: { number }, tickets: { string }, status: string } }?,
}

export type Stats = {
	rangeReads: number,
	rangeUnits: number,
	scanned: number,
	formed: number,
	filled: number,
	aborted: number,
}

export type SlotOptions = {
	skill: number?,
	region: string?,
}

export type ReceiverOptions = {
	prefix: string?,
	serverId: string?,
	arrivalTimeout: number?,
	minPlayers: number?,
	lateJoin: boolean?,
	requestAttempts: number?,
	heartbeat: number?,
	slotTtl: number?,
	recordTtl: number?,
	getSortedMap: ((name: string) -> SortedMap)?,
	onBackfilled: ((player: Player, record: MatchRecord) -> ())?,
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
	shard: number,
	matchId: string?,
	serverId: string?,
	fillId: string?,
	placeId: number?,
	observedAt: number,
	sentAt: { [number]: number },
	failures: { [number]: number },
}

type Entry = { key: string, value: { [string]: any }, sortKey: any, map: SortedMap }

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

local function rank(sortKey: any): number
	if type(sortKey) == "number" then
		return 0
	elseif type(sortKey) == "string" then
		return 1
	end
	return 2
end

local function precedes(a: { key: string, sortKey: any }, b: { key: string, sortKey: any }): boolean
	local ra, rb = rank(a.sortKey), rank(b.sortKey)
	if ra ~= rb then
		return ra < rb
	end
	if ra < 2 and a.sortKey ~= b.sortKey then
		return a.sortKey < b.sortKey
	end
	return a.key < b.key
end

local function boundOf(item: { key: string, sortKey: any }): { key: string, sortKey: any }
	return { key = item.key, sortKey = item.sortKey }
end

local function shardOf(members: { number }, shards: number): number
	local lowest = math.huge
	for _, userId in members do
		lowest = math.min(lowest, userId)
	end
	return lowest % shards + 1
end

local function fillReady(record: { [string]: any }, fillId: string?): boolean
	if fillId == nil then
		return true
	end
	if type(record.fills) ~= "table" then
		return false
	end
	for _, fill in record.fills do
		if type(fill) == "table" and fill.id == fillId then
			return fill.status == "ready"
		end
	end
	return false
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
		_cursors: { [string]: { [number]: { key: string, sortKey: any }? } },
		_stats: Stats,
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
	local shards = options.shards or 1
	assert(shards >= 1 and shards % 1 == 0, "shards must be a positive integer")
	assert((options.scanLimit or 400) >= 2 * shards, "scanLimit must allow two reads per shard")
	assert((options.backfillScan or 50) <= 200, "GetRangeAsync returns at most 200 items")
	return setmetatable({
		_options = options,
		_map = options.getSortedMap or defaultSortedMap,
		_holder = HttpService:GenerateGUID(false),
		_tickets = {},
		_byUser = {},
		_leader = {},
		_cursors = {},
		_stats = { rangeReads = 0, rangeUnits = 0, scanned = 0, formed = 0, filled = 0, aborted = 0 },
		_connections = {},
		_running = false,
	}, Matchmaker)
end

function Matchmaker._tries(self: Matchmaker): number
	return self._options.requestAttempts or 3
end

function Matchmaker._ticketMap(self: Matchmaker, mode: string, shard: number): SortedMap
	local prefix = self._options.prefix or "MM_"
	if shard <= 1 then
		return self._map(prefix .. "Tickets_" .. mode)
	end
	return self._map(prefix .. "Tickets" .. shard .. "_" .. mode)
end

function Matchmaker._slotMap(self: Matchmaker, mode: string): SortedMap
	return self._map((self._options.prefix or "MM_") .. "Slots_" .. mode)
end

function Matchmaker.stats(self: Matchmaker): Stats
	return table.clone(self._stats)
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
	local map = self:_ticketMap(ticket.mode, ticket.shard)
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
		shard = shardOf(members, self._options.shards or 1),
		observedAt = 0,
		sentAt = {},
		failures = {},
	}
	self._tickets[ticket.id] = ticket
	for _, userId in members do
		self._byUser[userId] = ticket.id
	end
	local map = self:_ticketMap(modeName, ticket.shard)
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
	local map = self:_ticketMap(ticket.mode, ticket.shard)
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
	ticket.matchId, ticket.serverId, ticket.placeId, ticket.fillId = nil, nil, nil, nil
	table.clear(ticket.sentAt)
	table.clear(ticket.failures)
	local map = self:_ticketMap(ticket.mode, ticket.shard)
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
		local map = self:_ticketMap(ticket.mode, ticket.shard)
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
	local map = self:_ticketMap(ticket.mode, ticket.shard)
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
		ticket.matchId, ticket.serverId, ticket.fillId = value.matchId, value.serverId, value.fillId
		ticket.observedAt = os.clock()
	elseif ticket.state == "matched" and value.status == "waiting" then
		ticket.state = "waiting"
		ticket.matchId, ticket.serverId, ticket.fillId = nil, nil, nil
	end
	if ticket.state ~= "matched" then
		return
	end
	local matches = self:_matchMap()
	local fetched, record = pcall(function()
		return matches:GetAsync(ticket.serverId :: string)
	end)
	if
		fetched
		and type(record) == "table"
		and record.status == "ready"
		and record.matchId == ticket.matchId
		and fillReady(record, ticket.fillId)
	then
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

function Matchmaker._release(self: Matchmaker, entries: { Entry }, matchId: string, fillId: string?)
	for _, entry in entries do
		attempt(self:_tries(), function()
			entry.map:UpdateAsync(entry.key, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.matchId ~= matchId or old.fillId ~= fillId then
					return nil, nil
				end
				old.status, old.matchId, old.serverId, old.fillId = "waiting", nil, nil, nil
				return old, sortKey
			end, self._options.ticketTtl or 30)
		end)
	end
end

function Matchmaker._claim(
	self: Matchmaker,
	group: { Entry },
	matchId: string,
	serverId: string,
	fillId: string?
): ({ Entry }, boolean)
	local claimed = {}
	for _, entry in group do
		local ok, value = attempt(1, function()
			return entry.map:UpdateAsync(entry.key, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.status ~= "waiting" or old.size ~= entry.value.size then
					return nil, nil
				end
				old.status, old.matchId, old.serverId, old.fillId = "matched", matchId, serverId, fillId
				return old, sortKey
			end, self._options.ticketTtl or 30)
		end)
		if not ok or value == nil then
			return claimed, false
		end
		table.insert(claimed, entry)
	end
	return claimed, true
end

function Matchmaker._form(self: Matchmaker, modeName: string, mode: Mode, group: { Entry }): boolean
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
		region = group[1].value.region,
	}
	local total, weight = 0, 0
	for _, entry in group do
		table.insert(record.tickets, entry.key)
		for _, userId in entry.value.members do
			table.insert(record.members, userId)
		end
		total += entry.value.skill * entry.value.size
		weight += entry.value.size
	end
	record.skill = total / weight
	local matchTtl = self._options.matchTtl or 300
	local reserved = attempt(1, function()
		matches:SetAsync(serverId, record, matchTtl, nil)
	end)
	if not reserved then
		return false
	end
	local claimed, complete = self:_claim(group, matchId, serverId, nil)
	if not complete then
		self:_release(claimed, matchId, nil)
		attempt(1, function()
			matches:RemoveAsync(serverId)
		end)
		self._stats.aborted += 1
		return false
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
		self:_release(claimed, matchId, nil)
		attempt(1, function()
			matches:RemoveAsync(serverId)
		end)
		self._stats.aborted += 1
		return false
	end
	self._stats.formed += 1
	return true
end

function Matchmaker._range(
	self: Matchmaker,
	map: SortedMap,
	count: number,
	after: { key: string, sortKey: any }?
): { any }?
	self._stats.rangeReads += 1
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, count, after)
	end)
	if not ok then
		warn("[Matchmaker] range read failed: " .. tostring(items))
		return nil
	end
	self._stats.rangeUnits += math.max(#items, 1)
	self._stats.scanned += #items
	return items
end

local function isWaiting(value: any): boolean
	return type(value) == "table"
		and value.status == "waiting"
		and type(value.size) == "number"
		and value.size >= 1
		and value.size % 1 == 0
		and type(value.skill) == "number"
		and type(value.enqueuedAt) == "number"
		and type(value.members) == "table"
end

function Matchmaker._scan(self: Matchmaker, modeName: string): { Entry }
	local shards = self._options.shards or 1
	local limit = self._options.scanLimit or 400
	local page = math.clamp(math.floor(limit / (2 * shards)), 1, self._options.pageSize or 200)
	local cursors = self._cursors[modeName]
	if cursors == nil then
		cursors = {}
		self._cursors[modeName] = cursors
	end
	local pool: { Entry } = {}
	local seen: { [string]: boolean } = {}
	local function collect(items: { any }, map: SortedMap)
		for _, item in items do
			if not seen[item.key] and isWaiting(item.value) then
				seen[item.key] = true
				table.insert(pool, { key = item.key, value = item.value, sortKey = item.sortKey, map = map })
			end
		end
	end
	for shard = 1, shards do
		local map = self:_ticketMap(modeName, shard)
		local head = self:_range(map, page, nil)
		if head == nil then
			continue
		end
		collect(head, map)
		if #head < page then
			cursors[shard] = nil
			continue
		end
		local after = boundOf(head[#head])
		local cursor = cursors[shard]
		if cursor and precedes(after, cursor) then
			after = cursor
		end
		local sweep = self:_range(map, page, after)
		if sweep then
			collect(sweep, map)
			cursors[shard] = if #sweep < page then nil else boundOf(sweep[#sweep])
		end
	end
	table.sort(pool, function(a: Entry, b: Entry): boolean
		return precedes(a, b)
	end)
	return pool
end

function Matchmaker._fill(
	self: Matchmaker,
	modeName: string,
	serverId: string,
	slot: { [string]: any },
	group: { Entry },
	size: number
): boolean
	local slots = self:_slotMap(modeName)
	local matches = self:_matchMap()
	local matchId: string = slot.matchId
	local fillId = HttpService:GenerateGUID(false)
	local slotTtl = if type(slot.ttl) == "number" then math.clamp(slot.ttl, 1, 3888000) else 30
	local matchTtl = self._options.matchTtl or 300
	local held, holding = attempt(1, function()
		return slots:UpdateAsync(serverId, function(old: any, sortKey: any)
			if type(old) ~= "table" or old.matchId ~= matchId or type(old.open) ~= "number" or old.open < size then
				return nil, nil
			end
			old.open -= size
			old.fills = if type(old.fills) == "table" then old.fills else {}
			table.insert(old.fills, { id = fillId, size = size })
			return old, sortKey
		end, slotTtl)
	end)
	if not held or holding == nil then
		self._stats.aborted += 1
		return false
	end
	local function abort(claimed: { Entry })
		self:_release(claimed, matchId, fillId)
		attempt(1, function()
			matches:UpdateAsync(serverId, function(old: any)
				if type(old) ~= "table" or type(old.fills) ~= "table" then
					return nil, nil
				end
				for index, fill in old.fills do
					if type(fill) == "table" and fill.id == fillId then
						table.remove(old.fills, index)
						return old, nil
					end
				end
				return nil, nil
			end, matchTtl)
		end)
		attempt(1, function()
			slots:UpdateAsync(serverId, function(old: any, sortKey: any)
				if type(old) ~= "table" or old.matchId ~= matchId or type(old.fills) ~= "table" then
					return nil, nil
				end
				for index, fill in old.fills do
					if type(fill) == "table" and fill.id == fillId then
						table.remove(old.fills, index)
						old.open += size
						return old, sortKey
					end
				end
				return nil, nil
			end, slotTtl)
		end)
		self._stats.aborted += 1
	end
	local members, keys = {}, {}
	for _, entry in group do
		table.insert(keys, entry.key)
		for _, userId in entry.value.members do
			table.insert(members, userId)
		end
	end
	local written, record = attempt(1, function()
		return matches:UpdateAsync(serverId, function(old: any)
			if type(old) ~= "table" or old.status ~= "ready" or old.matchId ~= matchId then
				return nil, nil
			end
			old.fills = if type(old.fills) == "table" then old.fills else {}
			table.insert(old.fills, { id = fillId, members = members, tickets = keys, status = "forming" })
			return old, nil
		end, matchTtl)
	end)
	if not written or record == nil then
		abort({})
		return false
	end
	local claimed, complete = self:_claim(group, matchId, serverId, fillId)
	if not complete then
		abort(claimed)
		return false
	end
	local done, value = attempt(1, function()
		return matches:UpdateAsync(serverId, function(old: any)
			if type(old) ~= "table" or old.matchId ~= matchId or type(old.fills) ~= "table" then
				return nil, nil
			end
			for _, fill in old.fills do
				if type(fill) == "table" and fill.id == fillId and fill.status == "forming" then
					fill.status = "ready"
					return old, nil
				end
			end
			return nil, nil
		end, matchTtl)
	end)
	if not done or value == nil then
		abort(claimed)
		return false
	end
	self._stats.filled += 1
	return true
end

function Matchmaker._backfill(
	self: Matchmaker,
	modeName: string,
	mode: Mode,
	pool: { Entry },
	used: { [string]: boolean },
	budget: number
): number
	local ads = self:_range(self:_slotMap(modeName), self._options.backfillScan or 50, nil)
	if ads == nil then
		return 0
	end
	local now = os.time()
	local attempts = 0
	for _, ad in ads do
		if attempts >= budget or not self._leader[modeName] then
			break
		end
		local slot = ad.value
		if
			type(slot) == "table"
			and type(slot.matchId) == "string"
			and type(slot.open) == "number"
			and slot.open >= 1
		then
			local chosen, size = {}, 0
			for _, entry in pool do
				local value = entry.value
				local waited = now - value.enqueuedAt
				local widened = mode.regionAfter ~= nil and waited >= mode.regionAfter
				if
					not used[entry.key]
					and size + value.size <= slot.open
					and (type(slot.skill) ~= "number" or math.abs(value.skill - slot.skill) <= tolerance(mode, waited))
					and (widened or slot.region == nil or value.region == slot.region)
				then
					table.insert(chosen, entry)
					size += value.size
				end
			end
			if #chosen > 0 then
				attempts += 1
				for _, entry in chosen do
					used[entry.key] = true
				end
				self:_fill(modeName, ad.key, slot, chosen, size)
			end
		end
	end
	return attempts
end

function Matchmaker._match(self: Matchmaker, modeName: string, mode: Mode): number
	local pool = self:_scan(modeName)
	if #pool == 0 then
		return 0
	end
	local budget = self._options.matchesPerTick or 20
	local used: { [string]: boolean } = {}
	local attempts = self:_backfill(modeName, mode, pool, used, budget)
	local now = os.time()
	local formed = 0
	for index, anchor in pool do
		if attempts >= budget or not self._leader[modeName] then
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
				attempts += 1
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
		_serverId: string,
		_capacity: number?,
		_slotOptions: SlotOptions,
		_since: number?,
		_seen: { [string]: number },
		_fillOf: { [number]: string },
		_refreshing: boolean,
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
		_serverId = "",
		_capacity = nil :: number?,
		_slotOptions = {} :: SlotOptions,
		_since = nil :: number?,
		_seen = {},
		_fillOf = {},
		_refreshing = false,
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
		local fillId = self:_backfillOf(player.UserId)
		if player.Parent ~= Players then
			return
		end
		if fillId == nil then
			self:_reject(player, "not in match")
			return
		end
		self._fillOf[player.UserId] = fillId
		self._admitted[player] = true
		local handler = self._options.onBackfilled
		if handler then
			task.spawn(handler, player, record)
		end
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
	self._serverId = serverId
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

function Receiver._map(self: Receiver, name: string): SortedMap
	local options = self._options
	return (options.getSortedMap or defaultSortedMap)((options.prefix or "MM_") .. name)
end

function Receiver._pending(self: Receiver, fillId: string, size: number, now: number): number
	local seen = self._seen[fillId]
	if seen == nil then
		seen = now
		self._seen[fillId] = now
	end
	if now - seen >= (self._options.arrivalTimeout or 60) then
		return 0
	end
	local arrived = 0
	for _, id in self._fillOf do
		if id == fillId then
			arrived += 1
		end
	end
	return math.max(size - arrived, 0)
end

function Receiver._backfillOf(self: Receiver, userId: number): string?
	local record = self.record
	if record == nil or self._since == nil then
		return nil
	end
	local options = self._options
	local ok, value = attempt(options.requestAttempts or 5, function()
		return self:_map("Matches"):GetAsync(self._serverId)
	end)
	if
		not ok
		or type(value) ~= "table"
		or value.status ~= "ready"
		or value.matchId ~= record.matchId
		or type(value.fills) ~= "table"
	then
		return nil
	end
	local now = os.clock()
	for _, fill in value.fills do
		if
			type(fill) == "table"
			and fill.status == "ready"
			and type(fill.id) == "string"
			and type(fill.members) == "table"
			and table.find(fill.members, userId)
		then
			local seen = self._seen[fill.id]
			if seen == nil then
				self._seen[fill.id] = now
				return fill.id
			end
			return if now - seen < (options.arrivalTimeout or 60) then fill.id else nil
		end
	end
	return nil
end

function Receiver._refreshSlots(self: Receiver): number?
	local record = self.record
	if record == nil or self._capacity == nil or self.closed then
		return nil
	end
	local options = self._options
	local tries = options.requestAttempts or 5
	local matchId = record.matchId
	local now = os.clock()
	local kept, live = attempt(tries, function()
		return self:_map("Matches"):UpdateAsync(self._serverId, function(old: any)
			if type(old) ~= "table" or old.status ~= "ready" or old.matchId ~= matchId then
				return nil, nil
			end
			if type(old.fills) == "table" then
				local fills = {}
				for _, fill in old.fills do
					if
						type(fill) == "table"
						and type(fill.id) == "string"
						and type(fill.members) == "table"
						and self:_pending(fill.id, #fill.members, now) > 0
					then
						table.insert(fills, fill)
					end
				end
				old.fills = fills
			end
			return old, nil
		end, options.recordTtl or 300)
	end)
	if not kept then
		return nil
	end
	if live == nil then
		warn("[Matchmaker] match record is gone; open slots withdrawn")
		self:closeSlots()
		return nil
	end
	local admitted = #self:admitted()
	local slotTtl = options.slotTtl or 30
	local skill = self._slotOptions.skill or record.skill
	local region = self._slotOptions.region or record.region
	local open = 0
	local saved, value = attempt(tries, function()
		return self:_map("Slots_" .. record.mode):UpdateAsync(self._serverId, function(old: any, sortKey: any)
			local capacity = self._capacity
			if capacity == nil then
				return nil, nil
			end
			local fills = {}
			local inflight = 0
			if type(old) == "table" and old.matchId == matchId and type(old.fills) == "table" then
				for _, fill in old.fills do
					if type(fill) == "table" and type(fill.id) == "string" and type(fill.size) == "number" then
						local pending = self:_pending(fill.id, fill.size, now)
						if pending > 0 then
							table.insert(fills, fill)
							inflight += pending
						end
					end
				end
			end
			open = math.max(capacity - admitted - inflight, 0)
			return {
				matchId = matchId,
				mode = record.mode,
				placeId = record.placeId,
				skill = skill,
				region = region,
				open = open,
				fills = fills,
				ttl = slotTtl,
			},
				if sortKey ~= nil then sortKey else self._since
		end, slotTtl)
	end)
	if not saved or value == nil then
		return nil
	end
	return open
end

function Receiver.openSlots(self: Receiver, capacity: number, slotOptions: SlotOptions?): number?
	assert(capacity >= 0 and capacity % 1 == 0, "capacity must be a non-negative integer")
	self._capacity = capacity
	self._slotOptions = slotOptions or {}
	if self._since == nil then
		self._since = os.time()
	end
	if not self._refreshing then
		self._refreshing = true
		task.spawn(function()
			while self._capacity ~= nil and not self.closed do
				task.wait(self._options.heartbeat or 5)
				if self._capacity ~= nil then
					self:_refreshSlots()
				end
			end
			self._refreshing = false
		end)
	end
	return self:_refreshSlots()
end

function Receiver.closeSlots(self: Receiver)
	self._capacity = nil
	local record = self.record
	if record == nil or self._since == nil then
		return
	end
	local slots = self:_map("Slots_" .. record.mode)
	attempt(self._options.requestAttempts or 5, function()
		slots:RemoveAsync(self._serverId)
	end)
end

function Receiver.stop(self: Receiver)
	if self._capacity ~= nil then
		task.spawn(self.closeSlots, self)
	end
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return Matchmaker
