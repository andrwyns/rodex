--!strict
-- Benchmark contract adapter over the reference PlayerDataStore.
local PlayerDataStore = require(script.Parent.PlayerDataStore)

local PlayerData = {}
PlayerData.__index = PlayerData

function PlayerData.new(options: {
	storeName: string,
	template: { [string]: any },
	lockExpiry: number?,
	autosaveInterval: number?,
})
	local store = PlayerDataStore.new({
		storeName = options.storeName,
		template = options.template,
		keyPrefix = "Player_",
		lockExpiry = options.lockExpiry or 300,
		autosaveInterval = options.autosaveInterval or 60,
	})
	return setmetatable({ _store = store }, PlayerData)
end

function PlayerData.start(self: any)
	self._store:start()
end

function PlayerData.get(self: any, player: Player): { [string]: any }?
	local profile = self._store:getProfile(player)
	return profile and profile.Data
end

function PlayerData.update(self: any, player: Player, mutate: (data: { [string]: any }) -> ()): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:update(mutate) ~= nil
end

function PlayerData.save(self: any, player: Player): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:saveAsync()
end

return PlayerData
