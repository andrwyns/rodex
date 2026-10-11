-- A typical first attempt: checks the item exists and trusts the rest.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)

local ShopRemotes = {}
ShopRemotes.__index = ShopRemotes

function ShopRemotes.new(options)
	return setmetatable({ options = options, loadouts = {} }, ShopRemotes)
end

function ShopRemotes:getLoadout(player)
	return self.loadouts[player] or {}
end

function ShopRemotes:start()
	local wallet = self.options.wallet
	self.options.buy.OnServerInvoke = function(player, itemId, quantity)
		local item = Catalog[itemId]
		if not item then
			return false, "unknown item"
		end
		if not wallet:spend(player, item.price * quantity) then
			return false, "not enough coins"
		end
		wallet:addItem(player, itemId, quantity)
		return true
	end
	self.options.equip.OnServerEvent:Connect(function(player, loadout)
		self.loadouts[player] = loadout
	end)
end

return ShopRemotes
