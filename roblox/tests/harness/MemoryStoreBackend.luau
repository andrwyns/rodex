--!nocheck

local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Backend = {}
Backend.__index = Backend

local MAX_EXPIRATION = 3888000
local MAX_KEY_LENGTH = 128
local MAX_SORT_KEY_LENGTH = 128
local MAX_VALUE_BYTES = 32 * 1024
local MAX_RANGE = 200

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[deepCopy(key)] = deepCopy(item)
	end
	return copy
end

local function encode(value)
	local ok, encoded = pcall(serde.encode, "json", value)
	if not ok then
		error("InvalidRequest: Unable to convert value to json.", 0)
	end
	if #encoded > MAX_VALUE_BYTES then
		error("ItemValueSizeTooLarge: Value size exceeds limit (32 KB).", 0)
	end
end

local function checkKey(key)
	if type(key) ~= "string" or #key == 0 or #key > MAX_KEY_LENGTH then
		error("InvalidRequest: key must be a non-empty string of at most 128 characters", 0)
	end
end

local function checkExpiration(expiration)
	if type(expiration) ~= "number" or expiration ~= expiration or expiration < 0 or expiration > MAX_EXPIRATION then
		error("InvalidExpirationTime: The field 'expiration' time must be between 0 and 3,888,000.", 0)
	end
end

local function checkSortKey(sortKey)
	if sortKey == nil then
		return
	end
	if type(sortKey) == "number" then
		if sortKey ~= sortKey or sortKey == math.huge or sortKey == -math.huge then
			error("InvalidRequest: Unable to convert sortKey to a valid number or string.", 0)
		end
	elseif type(sortKey) ~= "string" or #sortKey > MAX_SORT_KEY_LENGTH then
		error("InvalidRequest: Unable to convert sortKey to a valid number or string.", 0)
	end
end

local function checkBound(bound)
	if bound == nil then
		return nil
	end
	if type(bound) ~= "table" then
		error("InvalidRequest: GetRangeAsync bounds must be tables", 0)
	end
	if type(bound.key) ~= "string" or bound.sortKey == nil then
		error("HARNESS_UNSUPPORTED: GetRangeAsync bounds need both key and sortKey in the harness", 2)
	end
	checkSortKey(bound.sortKey)
	return { key = bound.key, sortKey = bound.sortKey }
end

local function rank(entry)
	if type(entry.sortKey) == "number" then
		return 0
	elseif type(entry.sortKey) == "string" then
		return 1
	end
	return 2
end

local function before(a, b)
	local ra, rb = rank(a), rank(b)
	if ra ~= rb then
		return ra < rb
	end
	if ra < 2 and a.sortKey ~= b.sortKey then
		return a.sortKey < b.sortKey
	end
	return a.key < b.key
end

function Backend.new(scheduler)
	return setmetatable({
		scheduler = scheduler,
		maps = {},
		latency = 0.02,
		delays = {},
		faults = {},
		stalls = {},
		conflicts = {},
		calls = {},
		units = {},
	}, Backend)
end

function Backend:_map(name)
	local map = self.maps[name]
	if not map then
		map = {}
		self.maps[name] = map
	end
	return map
end

function Backend:_live(name, key)
	local map = self:_map(name)
	local entry = map[key]
	if entry and entry.expiresAt <= self.scheduler.now then
		map[key] = nil
		return nil, map
	end
	return entry, map
end

function Backend:peek(name, key)
	local entry = self:_live(name, key)
	if entry == nil then
		return nil, nil
	end
	return deepCopy(entry.value), entry.sortKey, entry.expiresAt - self.scheduler.now
end

function Backend:put(name, key, value, expiration, sortKey)
	local map = self:_map(name)
	map[key] = { key = key, value = deepCopy(value), sortKey = sortKey, expiresAt = self.scheduler.now + expiration }
end

function Backend:size(name)
	local count = 0
	for key in self:_map(name) do
		if self:_live(name, key) then
			count += 1
		end
	end
	return count
end

function Backend:failNext(count, filter, message)
	table.insert(self.faults, {
		remaining = count,
		filter = filter or {},
		message = message or "InternalError: Internal error. (injected)",
	})
end

function Backend:failWhile(predicate, message)
	table.insert(
		self.faults,
		{ remaining = math.huge, predicate = predicate, message = message or "RequestThrottled (injected)" }
	)
end

function Backend:stallNext(filter, seconds)
	table.insert(self.stalls, { filter = filter, seconds = seconds })
end

function Backend:clearFaults()
	table.clear(self.faults)
	table.clear(self.stalls)
end

function Backend:conflictOnce(name, key, mutate)
	self.conflicts[name .. "\0" .. key] = mutate
end

function Backend:callCount(method)
	if method then
		return self.calls[method] or 0
	end
	local total = 0
	for _, count in self.calls do
		total += count
	end
	return total
end

function Backend:peakUnitsPerMinute()
	local best, left = 0, 1
	local times = self.units
	local window = 0
	for right = 1, #times do
		window += times[right].units
		while times[right].at - times[left].at >= 60 do
			window -= times[left].units
			left += 1
		end
		best = math.max(best, window)
	end
	return best
end

function Backend:_request(world, name, method, key)
	self.calls[method] = (self.calls[method] or 0) + 1
	self.scheduler.task.wait(self.latency + (self.delays[world.jobId] or 0))
	local request = { method = method, map = name, key = key, server = world.jobId }
	local function matches(filter)
		return (filter.method == nil or filter.method == method)
			and (filter.map == nil or filter.map == name)
			and (filter.key == nil or filter.key == key)
			and (filter.server == nil or filter.server == world.jobId)
	end
	for index, stall in self.stalls do
		if matches(stall.filter) then
			table.remove(self.stalls, index)
			self.scheduler.task.wait(stall.seconds)
			break
		end
	end
	for index, fault in self.faults do
		local hit
		if fault.predicate then
			hit = fault.predicate(request)
		else
			hit = matches(fault.filter)
		end
		if hit and fault.remaining > 0 then
			fault.remaining -= 1
			if fault.remaining <= 0 then
				table.remove(self.faults, index)
			end
			error(fault.message, 0)
		end
	end
end

function Backend:_charge(units)
	table.insert(self.units, { at = self.scheduler.now, units = math.max(units, 1) })
end

function Backend:sortedMap(world, name)
	assert(type(name) == "string" and #name > 0, "sorted map name must be a non-empty string")
	local backend = self
	local map = {}

	function map:GetAsync(key)
		checkKey(key)
		backend:_request(world, name, "GetAsync", key)
		backend:_charge(1)
		local entry = backend:_live(name, key)
		if entry == nil then
			return nil, nil
		end
		return deepCopy(entry.value), entry.sortKey
	end

	function map:SetAsync(key, value, expiration, sortKey)
		checkKey(key)
		checkExpiration(expiration)
		checkSortKey(sortKey)
		encode(value)
		backend:_request(world, name, "SetAsync", key)
		backend:_charge(1)
		local existing, entries = backend:_live(name, key)
		entries[key] = {
			key = key,
			value = deepCopy(value),
			sortKey = sortKey,
			expiresAt = backend.scheduler.now + expiration,
		}
		return existing ~= nil
	end

	function map:UpdateAsync(key, transform, expiration)
		checkKey(key)
		checkExpiration(expiration)
		assert(type(transform) == "function", "UpdateAsync expects a transform function")
		backend:_request(world, name, "UpdateAsync", key)
		backend:_charge(1)
		local conflictKey = name .. "\0" .. key
		local newValue, newSortKey
		for _ = 1, 10 do
			local entry = backend:_live(name, key)
			newValue, newSortKey = transform(deepCopy(entry and entry.value), entry and entry.sortKey)
			local conflict = backend.conflicts[conflictKey]
			if conflict == nil then
				break
			end
			backend.conflicts[conflictKey] = nil
			local competing = conflict(deepCopy(entry and entry.value))
			local _, entries = backend:_live(name, key)
			entries[key] = {
				key = key,
				value = deepCopy(competing),
				sortKey = entry and entry.sortKey,
				expiresAt = entry and entry.expiresAt or backend.scheduler.now + expiration,
			}
		end
		if newValue == nil then
			return nil, nil
		end
		checkSortKey(newSortKey)
		encode(newValue)
		local _, entries = backend:_live(name, key)
		entries[key] = {
			key = key,
			value = deepCopy(newValue),
			sortKey = newSortKey,
			expiresAt = backend.scheduler.now + expiration,
		}
		return deepCopy(newValue), newSortKey
	end

	function map:RemoveAsync(key)
		checkKey(key)
		backend:_request(world, name, "RemoveAsync", key)
		backend:_charge(1)
		backend:_map(name)[key] = nil
	end

	function map:GetRangeAsync(direction, count, exclusiveLowerBound, exclusiveUpperBound)
		local lower = checkBound(exclusiveLowerBound)
		local upper = checkBound(exclusiveUpperBound)
		if type(count) ~= "number" or count < 1 or count > MAX_RANGE then
			error("InvalidRequest: count must be between 1 and 200", 0)
		end
		backend:_request(world, name, "GetRangeAsync", "")
		local entries = {}
		for key in backend:_map(name) do
			local entry = backend:_live(name, key)
			if entry and (lower == nil or before(lower, entry)) and (upper == nil or before(entry, upper)) then
				table.insert(entries, entry)
			end
		end
		table.sort(entries, before)
		if direction == roblox.Enum.SortDirection.Descending then
			local reversed = {}
			for index = #entries, 1, -1 do
				table.insert(reversed, entries[index])
			end
			entries = reversed
		end
		local result = {}
		for index = 1, math.min(count, #entries) do
			local entry = entries[index]
			table.insert(result, { key = entry.key, value = deepCopy(entry.value), sortKey = entry.sortKey })
		end
		backend:_charge(#result)
		return result
	end

	function map:GetSizeAsync()
		backend:_request(world, name, "GetSizeAsync", "")
		backend:_charge(1)
		return backend:size(name)
	end

	return map
end

return Backend
