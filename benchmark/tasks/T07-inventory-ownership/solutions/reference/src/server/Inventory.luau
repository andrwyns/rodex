--!strict
-- Server-owned inventory. A gift is reserved (removed from the sender)
-- synchronously when accepted, so no later request can spend the same items.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Validate = require(ReplicatedStorage.Shared.Validate)

type Catalog = { [string]: { giftable: boolean, maxStack: number } }
type Options = { catalog: Catalog, equip: RemoteEvent, gift: RemoteFunction, giftDelay: number? }

local checkGift = Validate.args({
	Validate.integer({ min = 1 }),
	Validate.string({ maxLength = 32, pattern = "^[%w_]+$" }),
	Validate.integer({ min = 1, max = 1000 }),
})
local checkEquip = Validate.args({ Validate.string({ maxLength = 32, pattern = "^[%w_]+$" }) })

local Inventory = {}
Inventory.__index = Inventory

function Inventory.new(options: Options)
	return setmetatable({
		_options = options,
		_items = {} :: { [Player]: { [string]: number } },
		_equipped = {} :: { [Player]: string },
		_incoming = {} :: { [Player]: { [string]: number } },
		_limiter = RateLimiter.new({ capacity = 2, refillPerSecond = 2 }),
		_connections = {} :: { RBXScriptConnection },
	}, Inventory)
end

function Inventory.count(self: any, player: Player, itemId: string): number
	local items = self._items[player]
	return items and items[itemId] or 0
end

function Inventory.equipped(self: any, player: Player): string?
	return self._equipped[player]
end

function Inventory._set(self: any, player: Player, itemId: string, amount: number)
	local items = self._items[player] or {}
	items[itemId] = if amount > 0 then amount else nil
	self._items[player] = items
	if amount <= 0 and self._equipped[player] == itemId then
		self._equipped[player] = nil
	end
end

function Inventory.give(self: any, player: Player, itemId: string, count: number)
	assert(self._options.catalog[itemId], "unknown item")
	self:_set(player, itemId, self:count(player, itemId) + count)
end

function Inventory._gift(self: any, sender: Player, ...: any): (boolean, string?)
	if not self._limiter:consume(sender) then
		return false, "slow down"
	end
	if not checkGift(...) then
		return false, "invalid request"
	end
	local targetId: number, itemId: string, count: number = ...
	local item = self._options.catalog[itemId]
	local target = Players:GetPlayerByUserId(targetId)
	if item == nil or not item.giftable then
		return false, "not giftable"
	end
	if target == nil or target == sender then
		return false, "invalid target"
	end
	if self:count(sender, itemId) < count then
		return false, "not enough items"
	end
	local incoming = self._incoming[target] or {}
	if self:count(target, itemId) + (incoming[itemId] or 0) + count > item.maxStack then
		return false, "receiver is full"
	end
	-- Reserve now: the items leave the sender before anything can yield.
	self:_set(sender, itemId, self:count(sender, itemId) - count)
	incoming[itemId] = (incoming[itemId] or 0) + count
	self._incoming[target] = incoming
	task.delay(self._options.giftDelay or 2, function()
		local pending = self._incoming[target]
		if pending then
			pending[itemId] = (pending[itemId] or count) - count
		end
		if target.Parent == Players then
			self:_set(target, itemId, self:count(target, itemId) + count)
		elseif sender.Parent == Players then
			self:_set(sender, itemId, self:count(sender, itemId) + count)
		end
	end)
	return true, nil
end

function Inventory.start(self: any)
	local options: Options = self._options
	options.gift.OnServerInvoke = function(player: Player, ...: any): (boolean, string?)
		local ok, accepted, reason = pcall(self._gift, self, player, ...)
		if not ok then
			return false, "gift failed"
		end
		return accepted, reason
	end
	table.insert(
		self._connections,
		(options.equip.OnServerEvent:Connect(function(player: Player, ...: any)
			if checkEquip(...) then
				local itemId: string = ...
				if self:count(player, itemId) > 0 then
					self._equipped[player] = itemId
				end
			end
		end))
	)
	table.insert(
		self._connections,
		(Players.PlayerRemoving:Connect(function(player: Player)
			self._items[player] = nil
			self._equipped[player] = nil
			self._incoming[player] = nil
			self._limiter:remove(player)
		end))
	)
end

return Inventory
