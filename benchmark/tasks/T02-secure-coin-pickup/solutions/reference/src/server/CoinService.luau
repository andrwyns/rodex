--!strict
-- Server-authoritative coin pickup: the client names a coin; the server
-- decides whether it is collectable and how much it is worth.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)

type Options = {
	coins: Folder,
	remote: RemoteEvent,
	respawnTime: number?,
	maxDistance: number?,
	maxPerSecond: number?,
}

local CoinService = {}
CoinService.__index = CoinService

function CoinService.new(options: Options)
	local perSecond = options.maxPerSecond or 8
	return setmetatable({
		_options = options,
		_balances = {} :: { [Player]: number },
		_collected = {} :: { [BasePart]: boolean },
		_limiter = RateLimiter.new({ capacity = perSecond, refillPerSecond = perSecond }),
		_connections = {} :: { RBXScriptConnection },
	}, CoinService)
end

function CoinService.getCoins(self: any, player: Player): number
	return self._balances[player] or 0
end

function CoinService._collect(self: any, player: Player, coin: any)
	local options: Options = self._options
	if typeof(coin) ~= "Instance" or not coin:IsA("BasePart") or coin.Parent ~= options.coins then
		return
	end
	if self._collected[coin] or not self._limiter:consume(player) then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or humanoid.Health <= 0 then
		return
	end
	if (root.Position - coin.Position).Magnitude > (options.maxDistance or 12) then
		return
	end
	local value = coin:GetAttribute("Value")
	if type(value) ~= "number" or value ~= value or value <= 0 or value == math.huge then
		return
	end
	self._collected[coin] = true
	coin.Transparency = 1
	self._balances[player] = (self._balances[player] or 0) + value
	task.delay(options.respawnTime or 10, function()
		if coin.Parent == options.coins then
			coin.Transparency = 0
		end
		self._collected[coin] = nil
	end)
end

function CoinService.start(self: any)
	table.insert(
		self._connections,
		(self._options.remote.OnServerEvent:Connect(function(player: Player, coin: any)
			self:_collect(player, coin)
		end))
	)
	table.insert(
		self._connections,
		(Players.PlayerRemoving:Connect(function(player: Player)
			self._balances[player] = nil
			self._limiter:remove(player)
		end))
	)
end

function CoinService.destroy(self: any)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return CoinService
