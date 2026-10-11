--!strict
-- Fake RBXScriptSignal. Handlers run immediately in their own thread, which
-- matches Immediate signal behavior; tests that depend on ordering should not
-- assume Deferred semantics.

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local signal = self._signal
	for index, connection in signal._connections do
		if connection == self then
			table.remove(signal._connections, index)
			break
		end
	end
end

function Signal.new(scheduler: any, name: string?)
	return setmetatable({
		_scheduler = scheduler,
		_connections = {},
		_waiting = {},
		_name = name or "Signal",
		_destroyed = false,
		fireCount = 0,
	}, Signal)
end

function Signal:Connect(handler: (...any) -> ())
	assert(type(handler) == "function", "Attempt to connect failed: Passed value is not a function")
	local connection = setmetatable({ Connected = not self._destroyed, _signal = self, _handler = handler }, Connection)
	if not self._destroyed then
		table.insert(self._connections, connection)
	end
	return connection
end

Signal.ConnectParallel = Signal.Connect

function Signal:Once(handler: (...any) -> ())
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		handler(...)
	end)
	return connection
end

function Signal:Wait()
	local thread = coroutine.running()
	table.insert(self._waiting, thread)
	return coroutine.yield()
end

function Signal:Fire(...)
	self.fireCount += 1
	local snapshot = table.clone(self._connections)
	for _, connection in snapshot do
		if connection.Connected then
			self._scheduler:spawn(connection._handler, ...)
		end
	end
	local waiting = self._waiting
	self._waiting = {}
	for _, thread in waiting do
		self._scheduler:spawn(thread, ...)
	end
end

function Signal:connectionCount(): number
	return #self._connections
end

function Signal:waitingCount(): number
	return #self._waiting
end

function Signal:DisconnectAll()
	for _, connection in table.clone(self._connections) do
		connection:Disconnect()
	end
end

function Signal:destroy()
	self:DisconnectAll()
	self._destroyed = true
end

Signal.__tostring = function(self)
	return "Signal " .. self._name
end

return Signal
