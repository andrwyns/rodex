--!strict
-- Session-locked player data (provided). Every write goes through
-- UpdateAsync under this server's session lock.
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

-- Loads players as they join and saves them when they leave or the server closes.
function PlayerData.start(self: any)
	self._store:start()
end

-- The player's data if loaded, else nil. Treat it as read-only; change it with update().
function PlayerData.get(self: any, player: Player): { [string]: any }?
	local profile = self._store:getProfile(player)
	return profile and profile.Data
end

-- Waits up to `timeout` seconds for the player's data to finish loading.
function PlayerData.waitFor(self: any, player: Player, timeout: number?): { [string]: any }?
	local profile = self._store:waitForProfile(player, timeout or 30)
	return profile and profile.Data
end

-- Applies fn(data) atomically: if fn errors, nothing changes. False if not loaded.
function PlayerData.update(self: any, player: Player, fn: (data: { [string]: any }) -> ()): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:update(fn) ~= nil
end

-- Writes the current data now. True only if the data store write succeeded.
function PlayerData.save(self: any, player: Player): boolean
	local profile = self._store:getProfile(player)
	return profile ~= nil and profile:saveAsync()
end

return PlayerData
