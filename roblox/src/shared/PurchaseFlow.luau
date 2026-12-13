--!strict

export type Status = "idle" | "confirming" | "pending" | "granted" | "denied" | "unknown"

export type Options = {
	timeout: number?,
	clock: (() -> number)?,
}

type Record = {
	status: Status,
	requestId: string?,
	sentAt: number?,
	reason: string?,
}

local PurchaseFlow = {}
PurchaseFlow.__index = PurchaseFlow

export type Flow = typeof(setmetatable(
	{} :: {
		timeout: number,
		_clock: () -> number,
		_records: { [string]: Record },
		_confirming: string?,
		_generation: number,
		_sequence: number,
	},
	PurchaseFlow
))

function PurchaseFlow.new(options: Options?): Flow
	local settings: Options = options or {}
	local timeout = settings.timeout or 15
	assert(type(timeout) == "number" and timeout == timeout and timeout > 0, "timeout must be a positive number")
	return setmetatable({
		timeout = timeout,
		_clock = settings.clock or os.clock,
		_records = {},
		_confirming = nil :: string?,
		_generation = 1,
		_sequence = 0,
	}, PurchaseFlow)
end

local function record(self: Flow, itemId: string): Record
	assert(type(itemId) == "string" and itemId ~= "", "itemId must be a non-empty string")
	local existing = self._records[itemId]
	if existing then
		return existing
	end
	local created: Record = { status = "idle" }
	self._records[itemId] = created
	return created
end

function PurchaseFlow.status(self: Flow, itemId: string): (Status, string?)
	local entry = self._records[itemId]
	if not entry then
		return "idle", nil
	end
	return entry.status, entry.reason
end

function PurchaseFlow.canOpen(self: Flow, itemId: string): boolean
	local status = self:status(itemId)
	return status == "idle" or status == "granted" or status == "denied"
end

function PurchaseFlow.confirming(self: Flow): string?
	return self._confirming
end

function PurchaseFlow.open(self: Flow, itemId: string): boolean
	if not self:canOpen(itemId) then
		return false
	end
	self:cancel()
	local entry = record(self, itemId)
	entry.status = "confirming"
	entry.reason = nil
	self._confirming = itemId
	return true
end

function PurchaseFlow.cancel(self: Flow): boolean
	local itemId = self._confirming
	if itemId == nil then
		return false
	end
	self._confirming = nil
	local entry = self._records[itemId]
	if entry and entry.status == "confirming" then
		entry.status = "idle"
	end
	return true
end

function PurchaseFlow.confirm(self: Flow): (string?, string?)
	local itemId = self._confirming
	if itemId == nil then
		return nil, nil
	end
	local entry = record(self, itemId)
	self._confirming = nil
	self._sequence += 1
	local requestId = string.format("%d:%d", self._generation, self._sequence)
	entry.status = "pending"
	entry.requestId = requestId
	entry.sentAt = self._clock()
	entry.reason = nil
	return itemId, requestId
end

function PurchaseFlow.resolve(self: Flow, itemId: string, requestId: string, granted: boolean, reason: string?): boolean
	local entry = self._records[itemId]
	if not entry or entry.requestId ~= requestId then
		return false
	end
	if entry.status ~= "pending" and entry.status ~= "unknown" then
		return false
	end
	entry.status = if granted then "granted" else "denied"
	entry.reason = reason
	entry.sentAt = nil
	return true
end

function PurchaseFlow.tick(self: Flow): { string }
	local now = self._clock()
	local expired: { string } = {}
	for itemId, entry in self._records do
		if entry.status == "pending" and entry.sentAt and now - entry.sentAt >= self.timeout then
			entry.status = "unknown"
			entry.reason = "timeout"
			table.insert(expired, itemId)
		end
	end
	table.sort(expired)
	return expired
end

function PurchaseFlow.reconcile(self: Flow, itemId: string): boolean
	local entry = self._records[itemId]
	if not entry or entry.status ~= "unknown" then
		return false
	end
	entry.status = "idle"
	entry.requestId = nil
	entry.reason = nil
	return true
end

function PurchaseFlow.acknowledge(self: Flow, itemId: string): boolean
	local entry = self._records[itemId]
	if not entry or (entry.status ~= "granted" and entry.status ~= "denied") then
		return false
	end
	entry.status = "idle"
	entry.requestId = nil
	entry.reason = nil
	return true
end

function PurchaseFlow.reset(self: Flow)
	self._generation += 1
	self._sequence = 0
	self._confirming = nil
	table.clear(self._records)
end

return PurchaseFlow
