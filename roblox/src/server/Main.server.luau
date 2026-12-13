--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Validate = require(ReplicatedStorage.Shared.Validate)
local PlayerDataStore = require(script.Parent.PlayerDataStore)
local PurchaseService = require(script.Parent.PurchaseService)
local RemoteGuard = require(script.Parent.RemoteGuard)
local Products = require(script.Parent.Products)
local Telemetry = require(script.Parent.Telemetry)

local playerData = PlayerDataStore.new({
	storeName = "PlayerData_v1",
	template = { coins = 0, inventory = {}, equipped = nil :: string?, purchaseHistory = {} },
})
playerData:start()

local telemetry = Telemetry.new():start()
local products, onGranted = telemetry:purchases(Products, {
	[1001] = { currency = "coins", sku = "Coins100" },
})
PurchaseService.new({ playerData = playerData, products = products, onGranted = onGranted }):start()

local folder = Remotes.create()
local guard = RemoteGuard.new()

guard:onEvent(folder.EquipItem :: RemoteEvent, {
	args = { Validate.string({ maxLength = 32, pattern = "^[%w_]+$" }) },
	rate = { capacity = 4, refillPerSecond = 2 },
	allow = function(player: Player, itemId: string)
		local profile = playerData:getProfile(player)
		if profile == nil then
			return false, "data not loaded"
		end
		return (profile.Data.inventory[itemId] or 0) > 0, "item not owned"
	end,
}, function(player: Player, itemId: string)
	local profile = playerData:getProfile(player)
	if profile then
		profile:update(function(data)
			data.equipped = itemId
		end)
	end
end)

guard:onInvoke(folder.GetProfileSummary :: RemoteFunction, {
	args = {},
	rate = { capacity = 3, refillPerSecond = 1 },
}, function(player: Player): { coins: number, equipped: string? }?
	local profile = playerData:getProfile(player)
	if profile == nil then
		return nil
	end
	return { coins = profile.Data.coins, equipped = profile.Data.equipped }
end)
