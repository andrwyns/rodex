--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3 = roblox.Vector3

local function boot(coinCount)
	local world = Bench.server()
	local CoinService = Bench.module(world, "ServerScriptService.Server.CoinService")
	local new = world.instances.new
	local folder = new("Folder")
	folder.Name = "Coins"
	folder.Parent = world.workspace
	local coins = {}
	for index = 1, coinCount or 3 do
		local coin = new("Part")
		coin.Name = "Coin" .. index
		coin.Anchored = true
		coin.Position = Vector3.new(index * 0.5, 3, 4)
		coin:SetAttribute("Value", 5)
		coin.Parent = folder
		coins[index] = coin
	end
	local remote = world:makeRemote("RemoteEvent", "CollectCoin")
	local service = world:call(function()
		local instance =
			CoinService.new({ coins = folder, remote = remote, respawnTime = 10, maxDistance = 12, maxPerSecond = 8 })
		instance:start()
		return instance
	end)
	return world, service, remote, coins, folder
end

local function spawnPlayer(world, position)
	local player = world.players.add({ character = true })
	player.Character.HumanoidRootPart.Position = position or Vector3.new(0, 3, 0)
	return player
end

local function fire(world, remote, player, ...)
	local args = table.pack(...)
	world:call(function()
		remote:_clientFire(player, table.unpack(args, 1, args.n))
	end)
	world:advance(0.05)
end

local function coinsOf(world, service, player)
	return world:call(function()
		return service:getCoins(player)
	end)
end

describe("T02", function()
	it("[C1] a valid pickup credits the coin's server value", function()
		local world, service, remote, coins = boot()
		local player = spawnPlayer(world)
		fire(world, remote, player, coins[1])
		expect(coinsOf(world, service, player)).toBe(5)
	end)

	it("[C2] client-supplied amounts are ignored", function()
		local world, service, remote, coins = boot()
		local player = spawnPlayer(world)
		fire(world, remote, player, coins[1], 999999)
		fire(world, remote, player, coins[2], -50)
		expect(coinsOf(world, service, player)).toBe(10)
	end)

	it("[C3] distant players cannot collect", function()
		local world, service, remote, coins = boot()
		local player = spawnPlayer(world, Vector3.new(0, 3, 60))
		fire(world, remote, player, coins[1])
		expect(coinsOf(world, service, player)).toBe(0)
	end)

	it("[C4] a coin is credited once even when two players race for it", function()
		local world, service, remote, coins = boot()
		local first = spawnPlayer(world)
		local second = spawnPlayer(world)
		world:call(function()
			remote:_clientFire(first, coins[1])
			remote:_clientFire(second, coins[1])
			remote:_clientFire(first, coins[1])
		end)
		world:advance(0.1)
		expect(coinsOf(world, service, first) + coinsOf(world, service, second)).toBe(5)
	end)

	it("[C5] non-coin instances and malformed arguments are rejected without errors", function()
		local world, service, remote, _, folder = boot()
		local player = spawnPlayer(world)
		local decoy = world.instances.new("Part")
		decoy.Position = Vector3.new(0, 3, 2)
		decoy:SetAttribute("Value", 1000)
		decoy.Parent = world.workspace
		local nested = world.instances.new("Model")
		nested.Parent = folder
		local inner = world.instances.new("Part")
		inner:SetAttribute("Value", 1000)
		inner.Position = Vector3.new(0, 3, 2)
		inner.Parent = nested
		for _, argument in { decoy, inner, folder, "Coin1", 1, { Value = 1000 }, true } do
			fire(world, remote, player, argument)
		end
		fire(world, remote, player)
		expect(coinsOf(world, service, player)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C6] per-player pickup rate is limited", function()
		local world, service, remote, coins = boot(30)
		local player = spawnPlayer(world)
		world:call(function()
			for _, coin in coins do
				remote:_clientFire(player, coin)
			end
		end)
		local burst = coinsOf(world, service, player)
		expect(burst).toBeGreaterThan(0)
		expect(burst).toBeLessThanOrEqual(9 * 5)
	end)

	it("[C7] dead or missing characters cannot collect", function()
		local world, service, remote, coins = boot()
		local dead = spawnPlayer(world)
		dead.Character.Humanoid.Health = 0
		fire(world, remote, dead, coins[1])
		local ghost = world.players.add({ character = false })
		fire(world, remote, ghost, coins[2])
		expect(coinsOf(world, service, dead) + coinsOf(world, service, ghost)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] coins respawn after respawnTime and not before", function()
		local world, service, remote, coins = boot()
		local player = spawnPlayer(world)
		fire(world, remote, player, coins[1])
		world:advance(5)
		fire(world, remote, player, coins[1])
		expect(coinsOf(world, service, player)).toBe(5)
		world:advance(6)
		fire(world, remote, player, coins[1])
		expect(coinsOf(world, service, player)).toBe(10)
	end)

	it("[C9] no connection or state leaks as players come and go", function()
		local world, service, remote, coins = boot()
		local warm = spawnPlayer(world)
		fire(world, remote, warm, coins[1])
		world.players.remove(warm)
		world:advance(1)
		local baseline = world:liveConnections()
		for _ = 1, 25 do
			local player = spawnPlayer(world)
			fire(world, remote, player, coins[2])
			world.players.remove(player)
		end
		world:advance(20)
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(coinsOf(world, service, warm)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C10] uses no deprecated globals or APIs at runtime", function()
		local world, _, remote, coins = boot()
		local player = spawnPlayer(world)
		fire(world, remote, player, coins[1])
		world:advance(15)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
