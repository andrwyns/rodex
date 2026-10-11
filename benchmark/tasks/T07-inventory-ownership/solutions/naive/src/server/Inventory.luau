-- A typical first attempt: checks ownership, waits, then transfers.
local Players = game:GetService("Players")

local Inventory = {}
Inventory.__index = Inventory

function Inventory.new(options)
	return setmetatable({ options = options, items = {}, equippedItems = {} }, Inventory)
end

function Inventory:count(player, itemId)
	return (self.items[player] or {})[itemId] or 0
end

function Inventory:equipped(player)
	return self.equippedItems[player]
end

function Inventory:give(player, itemId, count)
	self.items[player] = self.items[player] or {}
	self.items[player][itemId] = self:count(player, itemId) + count
end

function Inventory:start()
	self.options.equip.OnServerEvent:Connect(function(player, itemId)
		if self:count(player, itemId) > 0 then
			self.equippedItems[player] = itemId
		end
	end)
	self.options.gift.OnServerInvoke = function(player, targetId, itemId, count)
		local target = Players:GetPlayerByUserId(targetId)
		if not target or self:count(player, itemId) < count then
			return false, "cannot gift"
		end
		task.wait(self.options.giftDelay)
		self:give(player, itemId, -count)
		self:give(target, itemId, count)
		return true
	end
end

return Inventory
