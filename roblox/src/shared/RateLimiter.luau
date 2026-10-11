--!strict
--[[
	RateLimiter: per-key token buckets.

	Each key (usually a player) starts with `capacity` tokens and regains
	`refillPerSecond` tokens per second. `consume` spends tokens and returns
	false when the bucket is empty. Call `remove(key)` when a player leaves,
	or the table grows for the lifetime of the server.

	Uses os.clock(), which is monotonic: system clock adjustments do not
	refill or drain buckets.
]]

export type Options = {
	capacity: number,
	refillPerSecond: number,
	clock: (() -> number)?,
}

type Bucket = { tokens: number, updated: number }

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: { _capacity: number, _refill: number, _clock: () -> number, _buckets: { [any]: Bucket } },
	RateLimiter
))

function RateLimiter.new(options: Options): RateLimiter
	assert(options.capacity > 0, "capacity must be positive")
	assert(options.refillPerSecond >= 0, "refillPerSecond must not be negative")
	return setmetatable({
		_capacity = options.capacity,
		_refill = options.refillPerSecond,
		_clock = options.clock or os.clock,
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter.consume(self: RateLimiter, key: any, cost: number?): boolean
	local amount = cost or 1
	local now = self._clock()
	local bucket = self._buckets[key]
	if bucket == nil then
		bucket = { tokens = self._capacity, updated = now }
		self._buckets[key] = bucket
	else
		local elapsed = math.max(now - bucket.updated, 0)
		bucket.tokens = math.min(self._capacity, bucket.tokens + elapsed * self._refill)
		bucket.updated = now
	end
	if bucket.tokens < amount then
		return false
	end
	bucket.tokens -= amount
	return true
end

function RateLimiter.remove(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

function RateLimiter.size(self: RateLimiter): number
	local count = 0
	for _ in self._buckets do
		count += 1
	end
	return count
end

return RateLimiter
