--!strict
-- Deterministic virtual-time scheduler that stands in for Roblox's task library.
-- Time only advances when every runnable thread is waiting, so tests of
-- retries, lock expiry and rate limits run instantly and repeatably.

export type Scheduler = {
	now: number,
	errors: { string },
	task: any,
	spawn: (self: Scheduler, fn: any, ...any) -> thread,
	run: (self: Scheduler, until_: (() -> boolean)?, maxSeconds: number?) -> boolean,
	advance: (self: Scheduler, seconds: number) -> (),
	pending: (self: Scheduler) -> number,
}

local Scheduler = {}
Scheduler.__index = Scheduler

local MIN_WAIT = 1 / 60

function Scheduler.new()
	local self = setmetatable({}, Scheduler) :: any
	self.now = 0
	self.errors = {}
	self._seq = 0
	self._timed = {} -- { time, seq, thread, args }
	self._deferred = {}
	self._cancelled = setmetatable({}, { __mode = "k" })
	self._waitStart = setmetatable({}, { __mode = "k" })
	self.task = self:_makeTaskLibrary()
	return self
end

function Scheduler:_resume(thread: thread, ...)
	if self._cancelled[thread] or coroutine.status(thread) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		local message = tostring(err)
		table.insert(self.errors, message .. "\n" .. debug.traceback(thread))
	end
end

function Scheduler:spawn(fn: any, ...): thread
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	self:_resume(thread, ...)
	return thread
end

function Scheduler:_push(at: number, thread: thread, args: { any }?)
	self._seq += 1
	table.insert(self._timed, { time = at, seq = self._seq, thread = thread, args = args })
end

function Scheduler:_popNext()
	local bestIndex, best = nil, nil
	for index, entry in self._timed do
		if best == nil or entry.time < best.time or (entry.time == best.time and entry.seq < best.seq) then
			bestIndex, best = index, entry
		end
	end
	if bestIndex then
		table.remove(self._timed, bestIndex)
	end
	return best
end

function Scheduler:_makeTaskLibrary()
	local scheduler = self
	local library = {}

	function library.spawn(fn: any, ...)
		return scheduler:spawn(fn, ...)
	end

	function library.defer(fn: any, ...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		table.insert(scheduler._deferred, { thread = thread, args = table.pack(...) })
		return thread
	end

	function library.delay(seconds: number?, fn: any, ...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		scheduler:_push(scheduler.now + math.max(seconds or 0, 0), thread, table.pack(...))
		return thread
	end

	function library.wait(seconds: number?)
		local thread = coroutine.running()
		local duration = math.max(seconds or 0, MIN_WAIT)
		local started = scheduler.now
		scheduler:_push(started + duration, thread, nil)
		coroutine.yield()
		return scheduler.now - started
	end

	function library.cancel(thread: thread)
		scheduler._cancelled[thread] = true
		for index = #scheduler._timed, 1, -1 do
			if scheduler._timed[index].thread == thread then
				table.remove(scheduler._timed, index)
			end
		end
		if coroutine.status(thread) == "suspended" then
			coroutine.close(thread)
		end
	end

	function library.synchronize() end
	function library.desynchronize() end

	return library
end

function Scheduler:_runDeferred(): boolean
	if #self._deferred == 0 then
		return false
	end
	local batch = self._deferred
	self._deferred = {}
	for _, entry in batch do
		self:_resume(entry.thread, table.unpack(entry.args, 1, entry.args.n))
	end
	return true
end

-- Run until `until_` returns true, nothing remains, or `maxSeconds` of virtual
-- time elapse. Returns true when `until_` was satisfied (or there was nothing to run).
function Scheduler:run(until_: (() -> boolean)?, maxSeconds: number?): boolean
	local deadline = self.now + (maxSeconds or 3600)
	while true do
		while self:_runDeferred() do
		end
		if until_ and until_() then
			return true
		end
		local nextEntry = self:_popNext()
		if nextEntry == nil then
			return until_ == nil
		end
		if nextEntry.time > deadline then
			self:_push(nextEntry.time, nextEntry.thread, nextEntry.args)
			self.now = deadline
			return false
		end
		self.now = math.max(self.now, nextEntry.time)
		if nextEntry.args then
			self:_resume(nextEntry.thread, table.unpack(nextEntry.args, 1, nextEntry.args.n))
		else
			self:_resume(nextEntry.thread)
		end
	end
end

-- Run everything due within the next `seconds` of virtual time.
function Scheduler:advance(seconds: number)
	local target = self.now + seconds
	while true do
		while self:_runDeferred() do
		end
		local nextEntry = self:_popNext()
		if nextEntry == nil then
			break
		end
		if nextEntry.time > target then
			self:_push(nextEntry.time, nextEntry.thread, nextEntry.args)
			break
		end
		self.now = math.max(self.now, nextEntry.time)
		if nextEntry.args then
			self:_resume(nextEntry.thread, table.unpack(nextEntry.args, 1, nextEntry.args.n))
		else
			self:_resume(nextEntry.thread)
		end
	end
	self.now = target
	while self:_runDeferred() do
	end
end

function Scheduler:pending(): number
	return #self._timed + #self._deferred
end

return Scheduler
