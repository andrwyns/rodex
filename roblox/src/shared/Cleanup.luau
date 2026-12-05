--!strict

local Cleanup = {}
Cleanup.__index = Cleanup

export type Cleanup = typeof(setmetatable({} :: { _items: { any }, _destroyed: boolean }, Cleanup))

local function release(item: any)
	local kind = typeof(item)
	if kind == "function" then
		item()
	elseif kind == "thread" then
		if coroutine.status(item) ~= "dead" then
			pcall(task.cancel, item)
		end
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "table" then
		local object: any = item
		local method: any = object.Disconnect or object.Destroy or object.destroy
		if method == nil then
			error("Cleanup cannot release a table without Disconnect, Destroy or destroy", 3)
		end
		(method :: any)(object)
	else
		error("Cleanup cannot release a " .. kind, 3)
	end
end

function Cleanup.new(): Cleanup
	return setmetatable({ _items = {}, _destroyed = false }, Cleanup)
end

function Cleanup.add<T>(self: Cleanup, item: T): T
	assert(item ~= nil, "Cleanup:add received nil")
	if self._destroyed then
		release(item)
	else
		table.insert(self._items, item)
	end
	return item
end

function Cleanup.connect(self: Cleanup, signal: any, handler: (...any) -> ()): any
	return self:add(signal:Connect(handler))
end

function Cleanup.clean(self: Cleanup)
	local items = self._items
	self._items = {}
	local firstError: any = nil
	for index = #items, 1, -1 do
		local item = items[index]
		local ok, err = pcall(function()
			release(item)
		end)
		if not ok and firstError == nil then
			firstError = err
		end
	end
	if firstError ~= nil then
		error(firstError, 0)
	end
end

function Cleanup.destroy(self: Cleanup)
	self._destroyed = true
	self:clean()
end

function Cleanup.isDestroyed(self: Cleanup): boolean
	return self._destroyed
end

return Cleanup
