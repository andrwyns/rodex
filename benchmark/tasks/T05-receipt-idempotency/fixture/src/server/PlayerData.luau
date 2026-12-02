--!strict

local PlayerDataStore = require(script.Parent.PlayerDataStore)

local PlayerData = {}
PlayerData.__index = PlayerData

function PlayerData.new(options: { storeName: string, template: { [string]: any } })
	local store = PlayerDataStore.new({
		storeName = options.storeName,
		template = options.template,
		keyPrefix = "Player_",
		lockExpiry = 120,
		autosaveInterval = 30,
		maxRequestAttempts = 2,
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

function PlayerData.waitFor(self: any, player: Player, timeout: number?): { [string]: any }?
	local profile = self._store:waitForProfile(player, timeout or 30)
	return profile and profile.Data
end

function PlayerData.update(self: any, player: Player, fn: (data: { [string]: any }) -> ()): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:update(fn) ~= nil
end

function PlayerData.save(self: any, player: Player): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:saveAsync()
end

return PlayerData
