--!strict
-- Server-authoritative coin pickup. `credit` persists the reward and returns
-- false when it could not (for example, data not loaded): the coin stays.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)

type Options = {
	folder: Folder,
	remote: RemoteEvent,
	credit: (player: Player, value: number) -> boolean,
	respawnTime: number,
	maxDistance: number,
}

local Coins = {}
Coins.__index = Coins

function Coins.new(options: Options)
	return setmetatable({
		_options = options,
		_collected = {} :: { [BasePart]: boolean },
		_limiter = RateLimiter.new({ capacity = 8, refillPerSecond = 8 }),
	}, Coins)
end

function Coins._collect(self: any, player: Player, coin: any)
	local options: Options = self._options
	if typeof(coin) ~= "Instance" or not coin:IsA("BasePart") or coin.Parent ~= options.folder then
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
	if (root.Position - coin.Position).Magnitude > options.maxDistance then
		return
	end
	local value = coin:GetAttribute("Value")
	if type(value) ~= "number" or value ~= value or value <= 0 or value == math.huge then
		return
	end
	if not options.credit(player, value) then
		return
	end
	self._collected[coin] = true
	coin.Transparency = 1
	task.delay(options.respawnTime, function()
		if coin.Parent == options.folder then
			coin.Transparency = 0
		end
		self._collected[coin] = nil
	end)
end

function Coins.start(self: any)
	self._options.remote.OnServerEvent:Connect(function(player: Player, coin: any)
		self:_collect(player, coin)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		self._limiter:remove(player)
	end)
end

return Coins
