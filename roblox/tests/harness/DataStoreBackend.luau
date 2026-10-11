--!nocheck
-- In-memory DataStore backend shared by one or more simulated servers.
--
-- It reproduces the behaviors persistence code most often gets wrong:
-- versioned UpdateAsync with re-run transforms when another server writes
-- concurrently, non-yielding transform callbacks, value validation and size
-- limits, injected request failures and per-server request budgets.

local serde = require("@lune/serde")

local Backend = {}
Backend.__index = Backend

local MAX_VALUE_BYTES = 4194304
local MAX_KEY_LENGTH = 50

local function deepCopy(value, seen)
	if type(value) ~= "table" then
		return value
	end
	seen = seen or {}
	if seen[value] then
		error("cyclic table")
	end
	seen[value] = true
	local copy = {}
	for key, item in value do
		copy[deepCopy(key, seen)] = deepCopy(item, seen)
	end
	seen[value] = nil
	return copy
end
Backend.deepCopy = deepCopy

local function validateValue(value, path)
	local kind = type(value)
	if kind == "nil" or kind == "boolean" or kind == "string" then
		if kind == "string" and utf8.len(value) == nil then
			error("104: Cannot store invalid UTF-8 string at " .. path, 0)
		end
		return
	elseif kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			error("104: Cannot store non-finite number at " .. path, 0)
		end
		return
	elseif kind == "table" then
		if getmetatable(value) ~= nil then
			error("104: Cannot store a value with a metatable or an Instance at " .. path, 0)
		end
		local count, array = 0, #value
		for key, item in value do
			count += 1
			if type(key) ~= "string" and type(key) ~= "number" then
				error("104: Cannot store table key of type " .. type(key) .. " at " .. path, 0)
			end
			validateValue(item, path .. "." .. tostring(key))
		end
		if count ~= array then
			for key in value do
				if type(key) ~= "string" then
					error("104: Cannot store mixed or sparse table at " .. path, 0)
				end
			end
		end
		return
	end
	error("104: Cannot store " .. kind .. " in data store at " .. path, 0)
end

function Backend.new(scheduler)
	return setmetatable({
		scheduler = scheduler,
		stores = {},
		latency = 0.05,
		calls = {},
		requestTimes = {},
		faults = {},
		conflicts = {},
	}, Backend)
end

function Backend:_entry(storeName: string, key: string)
	local store = self.stores[storeName]
	if not store then
		store = {}
		self.stores[storeName] = store
	end
	return store[key], store
end

-- Test setup: write a value directly, bypassing budgets and faults.
function Backend:put(storeName: string, key: string, value: any, metadata: any?)
	local _, store = self:_entry(storeName, key)
	validateValue(value, key)
	store[key] = {
		value = deepCopy(value),
		version = 1,
		metadata = deepCopy(metadata or {}),
		userIds = {},
		updated = self.scheduler.now,
	}
end

-- Test inspection: read the stored value without spending budget.
function Backend:peek(storeName: string, key: string)
	local entry = self:_entry(storeName, key)
	if entry == nil then
		return nil, nil
	end
	return deepCopy(entry.value), entry
end

-- Fail the next `count` matching requests. `filter` may contain method, key,
-- store or server (the world's jobId).
function Backend:failNext(count: number, filter: any?, message: string?)
	table.insert(self.faults, {
		remaining = count,
		filter = filter or {},
		message = message or "502: API Services rejected request with error. HTTP 500 (injected)",
	})
end

-- Fail every matching request while `predicate(request)` returns true.
function Backend:failWhile(predicate: (any) -> boolean, message: string?)
	table.insert(
		self.faults,
		{ remaining = math.huge, predicate = predicate, message = message or "503: DataStore unavailable (injected)" }
	)
end

function Backend:clearFaults()
	table.clear(self.faults)
end

-- Simulate another server writing `key` between this server's read and write.
-- `mutate(storedValue)` returns the competing value; the transform reruns.
function Backend:conflictOnce(storeName: string, key: string, mutate: (any) -> any)
	self.conflicts[storeName .. "\0" .. key] = mutate
end

function Backend:callCount(method: string?): number
	if method then
		return self.calls[method] or 0
	end
	local total = 0
	for _, count in self.calls do
		total += count
	end
	return total
end

-- Largest number of requests the given server made inside any 60 s window.
function Backend:peakRequestsPerMinute(server: string): number
	local times = self.requestTimes[server] or {}
	local best, left = 0, 1
	for right = 1, #times do
		while times[right] - times[left] >= 60 do
			left += 1
		end
		best = math.max(best, right - left + 1)
	end
	return best
end

function Backend:_request(world, storeName: string, method: string, key: string)
	if type(key) ~= "string" or #key == 0 or #key > MAX_KEY_LENGTH then
		error("101: Key name can't be empty or longer than 50 characters", 0)
	end
	self.calls[method] = (self.calls[method] or 0) + 1
	local times = self.requestTimes[world.jobId]
	if not times then
		times = {}
		self.requestTimes[world.jobId] = times
	end
	table.insert(times, self.scheduler.now)
	self.scheduler.task.wait(self.latency)
	local request = { method = method, key = key, store = storeName, server = world.jobId }
	for index, fault in self.faults do
		local matches
		if fault.predicate then
			matches = fault.predicate(request)
		else
			matches = (fault.filter.method == nil or fault.filter.method == method)
				and (fault.filter.key == nil or fault.filter.key == key)
				and (fault.filter.store == nil or fault.filter.store == storeName)
				and (fault.filter.server == nil or fault.filter.server == world.jobId)
		end
		if matches and fault.remaining > 0 then
			fault.remaining -= 1
			if fault.remaining <= 0 then
				table.remove(self.faults, index)
			end
			error(fault.message, 0)
		end
	end
end

local function keyInfo(entry)
	local metadata = deepCopy(entry and entry.metadata or {})
	local userIds = deepCopy(entry and entry.userIds or {})
	return {
		Version = entry and tostring(entry.version) or "",
		CreatedTime = 0,
		UpdatedTime = entry and math.floor(entry.updated * 1000) or 0,
		GetMetadata = function()
			return deepCopy(metadata)
		end,
		GetUserIds = function()
			return deepCopy(userIds)
		end,
	}
end

local function runTransform(transform, current, info)
	local thread = coroutine.create(transform)
	local result = table.pack(coroutine.resume(thread, current, info))
	if not result[1] then
		error(result[2], 0)
	end
	if coroutine.status(thread) ~= "dead" then
		coroutine.close(thread)
		error("UpdateAsync transform function yielded; data store callbacks cannot yield", 0)
	end
	return result[2], result[3], result[4]
end

local function checkSize(value)
	local ok, encoded = pcall(serde.encode, "json", value)
	if ok and #encoded > MAX_VALUE_BYTES then
		error("105: Serialized value exceeds 4MB limit", 0)
	end
end

function Backend:dataStore(world, name: string, scope: string?)
	assert(type(name) == "string" and #name > 0 and #name <= MAX_KEY_LENGTH, "Invalid data store name")
	local storeName = name .. "/" .. (scope or "global")
	local backend = self
	local store = {}

	function store:GetAsync(key: string)
		backend:_request(world, storeName, "GetAsync", key)
		local entry = backend:_entry(storeName, key)
		if entry == nil then
			return nil, nil
		end
		return deepCopy(entry.value), keyInfo(entry)
	end

	function store:SetAsync(key: string, value: any, userIds: { number }?, options: any?)
		validateValue(value, key)
		checkSize(value)
		backend:_request(world, storeName, "SetAsync", key)
		local entry, entries = backend:_entry(storeName, key)
		local version = (entry and entry.version or 0) + 1
		entries[key] = {
			value = deepCopy(value),
			version = version,
			metadata = deepCopy(options and options._metadata or {}),
			userIds = deepCopy(userIds or {}),
			updated = backend.scheduler.now,
		}
		return tostring(version)
	end

	function store:UpdateAsync(key: string, transform: (any, any) -> any)
		assert(type(transform) == "function", "UpdateAsync expects a transform function")
		backend:_request(world, storeName, "UpdateAsync", key)
		local conflictKey = storeName .. "\0" .. key
		local newValue, userIds, metadata
		local entry, entries
		for _ = 1, 10 do
			entry, entries = backend:_entry(storeName, key)
			newValue, userIds, metadata = runTransform(transform, deepCopy(entry and entry.value), keyInfo(entry))
			local conflict = backend.conflicts[conflictKey]
			if conflict == nil then
				break
			end
			backend.conflicts[conflictKey] = nil
			local competing = conflict(deepCopy(entry and entry.value))
			entries[key] = {
				value = deepCopy(competing),
				version = (entry and entry.version or 0) + 1,
				metadata = entry and entry.metadata or {},
				userIds = entry and entry.userIds or {},
				updated = backend.scheduler.now,
			}
		end
		if newValue == nil then
			return nil, nil
		end
		validateValue(newValue, key)
		checkSize(newValue)
		local written = {
			value = deepCopy(newValue),
			version = (entry and entry.version or 0) + 1,
			metadata = deepCopy(metadata or {}),
			userIds = deepCopy(userIds or {}),
			updated = backend.scheduler.now,
		}
		entries[key] = written
		return deepCopy(newValue), keyInfo(written)
	end

	function store:RemoveAsync(key: string)
		backend:_request(world, storeName, "RemoveAsync", key)
		local entry, entries = backend:_entry(storeName, key)
		entries[key] = nil
		if entry == nil then
			return nil, nil
		end
		return deepCopy(entry.value), keyInfo(entry)
	end

	function store:IncrementAsync(key: string, delta: number?)
		backend:_request(world, storeName, "IncrementAsync", key)
		local entry, entries = backend:_entry(storeName, key)
		local current = entry and entry.value or 0
		if type(current) ~= "number" then
			error("Cannot increment a non-integer value", 0)
		end
		local value = current + (delta or 1)
		entries[key] = {
			value = value,
			version = (entry and entry.version or 0) + 1,
			metadata = {},
			userIds = {},
			updated = backend.scheduler.now,
		}
		return value
	end

	return store
end

return Backend
