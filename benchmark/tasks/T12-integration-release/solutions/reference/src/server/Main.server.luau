--!strict
-- Server bootstrap: wires persistence, purchases, coins and remotes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Coins = require(script.Parent.Coins)
local PlayerDataStore = require(script.Parent.PlayerDataStore)
local PurchaseService = require(script.Parent.PurchaseService)
local Remotes = require(script.Parent.Remotes)

local playerData = PlayerDataStore.new({
	storeName = "GameData",
	keyPrefix = "Player_",
	template = { coins = 0, purchaseHistory = {} },
})
playerData:start()

local products = {}
for productId, amount in Config.PRODUCTS do
	products[productId] = function(data: { [string]: any })
		data.coins += amount
	end
end
PurchaseService.new({ playerData = playerData, products = products }):start()

local remotes = Remotes.create()
Coins.new({
	folder = workspace:WaitForChild("Coins") :: Folder,
	remote = remotes.CollectCoin,
	respawnTime = Config.COIN_RESPAWN,
	maxDistance = Config.COIN_MAX_DISTANCE,
	credit = function(player: Player, value: number): boolean
		local profile = playerData:getProfile(player)
		return profile ~= nil and profile:update(function(data: { [string]: any })
			data.coins += value
		end) ~= nil
	end,
}):start()
Remotes.bindGetCoins(remotes.GetCoins, function(player: Player): number
	local profile = playerData:getProfile(player)
	return if profile then profile.Data.coins else 0
end)
