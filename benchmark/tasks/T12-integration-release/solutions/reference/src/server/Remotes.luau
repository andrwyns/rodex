--!strict
-- Creates the client-facing remotes and binds read-only queries.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)

local Remotes = {}

function Remotes.create(): { CollectCoin: RemoteEvent, GetCoins: RemoteFunction }
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	local collect = Instance.new("RemoteEvent")
	collect.Name = "CollectCoin"
	collect.Parent = folder
	local getCoins = Instance.new("RemoteFunction")
	getCoins.Name = "GetCoins"
	getCoins.Parent = folder
	folder.Parent = ReplicatedStorage
	return { CollectCoin = collect, GetCoins = getCoins }
end

-- GetCoins returns a number; extra requests beyond the rate limit get the
-- last known value instead of an error.
function Remotes.bindGetCoins(remote: RemoteFunction, read: (player: Player) -> number)
	local limiter = RateLimiter.new({ capacity = 4, refillPerSecond = 2 })
	local last: { [Player]: number } = {}
	remote.OnServerInvoke = function(player: Player): number
		if limiter:consume(player) then
			last[player] = read(player)
		end
		return last[player] or 0
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:remove(player)
		last[player] = nil
	end)
end

return Remotes
