--!strict
-- Shop network layer: every client value is validated before use; prices,
-- stock limits and balances come from server data only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Validate = require(ReplicatedStorage.Shared.Validate)
local RemoteGuard = require(script.Parent.RemoteGuard)

local ITEM_ID = Validate.string({ maxLength = 32, pattern = "^[%w_]+$" })
local RATE = { capacity = 5, refillPerSecond = 5 }
local checkBuy = Validate.args({ ITEM_ID, Validate.integer({ min = 1, max = 99 }) })

local ShopRemotes = {}
ShopRemotes.__index = ShopRemotes

function ShopRemotes.new(options: { wallet: any, buy: RemoteFunction, equip: RemoteEvent })
	return setmetatable({
		_options = options,
		_loadouts = {} :: { [Player]: { string } },
		_guard = RemoteGuard.new(),
		_buyLimiter = RateLimiter.new(RATE),
	}, ShopRemotes)
end

function ShopRemotes.getLoadout(self: any, player: Player): { string }
	return table.clone(self._loadouts[player] or {})
end

function ShopRemotes._buy(self: any, player: Player, ...: any): (boolean, string?)
	if not self._buyLimiter:consume(player) then
		return false, "slow down"
	end
	if not checkBuy(...) then
		return false, "invalid request"
	end
	local itemId: string, quantity: number = ...
	local item = Catalog[itemId]
	if item == nil then
		return false, "unknown item"
	end
	local wallet = self._options.wallet
	if wallet:getCount(player, itemId) + quantity > item.maxStack then
		return false, "stack limit"
	end
	local cost = item.price * quantity
	if not wallet:spend(player, cost) then
		return false, "insufficient coins"
	end
	if not pcall(wallet.addItem, wallet, player, itemId, quantity) then
		wallet:setCoins(player, wallet:getCoins(player) + cost)
		return false, "purchase failed"
	end
	return true, nil
end

function ShopRemotes.start(self: any)
	local wallet = self._options.wallet
	self._options.buy.OnServerInvoke = function(player: Player, ...: any): (boolean, string?)
		local ok, result, reason = pcall(self._buy, self, player, ...)
		if not ok then
			return false, "purchase failed"
		end
		return result, reason
	end
	self._guard:onEvent(self._options.equip, {
		args = { Validate.array(ITEM_ID, { maxLength = 3 }) },
		rate = RATE,
		allow = function(player: Player, loadout: { string }): (boolean, string?)
			local seen = {}
			for _, itemId in loadout do
				if seen[itemId] or wallet:getCount(player, itemId) <= 0 then
					return false, "invalid loadout"
				end
				seen[itemId] = true
			end
			return true, nil
		end,
	}, function(player: Player, loadout: { string })
		self._loadouts[player] = table.clone(loadout)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		self._loadouts[player] = nil
		self._buyLimiter:remove(player)
	end)
end

return ShopRemotes
