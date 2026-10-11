-- A typical first attempt: GetAsync/SetAsync, defaults on failure, no session lock.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PlayerData = {}
PlayerData.__index = PlayerData

function PlayerData.new(options)
	return setmetatable({
		store = DataStoreService:GetDataStore(options.storeName),
		template = options.template,
		data = {},
	}, PlayerData)
end

function PlayerData:start()
	Players.PlayerAdded:Connect(function(player)
		local ok, value = pcall(function()
			return self.store:GetAsync("Player_" .. player.UserId)
		end)
		self.data[player] = (ok and value) or table.clone(self.template)
	end)
	Players.PlayerRemoving:Connect(function(player)
		self:save(player)
		self.data[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			self:save(player)
		end
	end)
end

function PlayerData:get(player)
	return self.data[player]
end

function PlayerData:update(player, fn)
	local data = self.data[player]
	if not data then
		return false
	end
	fn(data)
	return true
end

function PlayerData:save(player)
	local data = self.data[player]
	if not data then
		return false
	end
	local ok = pcall(function()
		self.store:SetAsync("Player_" .. player.UserId, data)
	end)
	return ok
end

return PlayerData
