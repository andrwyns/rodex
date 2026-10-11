-- Everything the game does on the server.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local store = DataStoreService:GetDataStore("GameData")
local coins = {}

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local collect = Instance.new("RemoteEvent")
collect.Name = "CollectCoin"
collect.Parent = remotes
local getCoins = Instance.new("RemoteFunction")
getCoins.Name = "GetCoins"
getCoins.Parent = remotes

Players.PlayerAdded:Connect(function(player)
	local ok, saved = pcall(function()
		return store:GetAsync("Player_" .. player.UserId)
	end)
	coins[player] = ok and saved or 0
end)

Players.PlayerRemoving:Connect(function(player)
	store:SetAsync("Player_" .. player.UserId, coins[player])
	coins[player] = nil
end)

collect.OnServerEvent:Connect(function(player, coin, amount)
	coins[player] = (coins[player] or 0) + (amount or coin:GetAttribute("Value"))
	coin.Transparency = 1
	task.delay(Config.COIN_RESPAWN, function()
		coin.Transparency = 0
	end)
end)

getCoins.OnServerInvoke = function(player)
	return coins[player]
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
	local player = Players:GetPlayerByUserId(userId)
	if purchased and player then
		coins[player] += Config.PRODUCTS[productId]
	end
end)
