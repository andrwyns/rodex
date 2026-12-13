--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local DISTANCE = 20

local function boot(withWall)
	local world = Bench.server()
	local new = world.instances.new
	local map = new("Folder")
	map.Name = "Map"
	map.Parent = world.workspace
	if withWall then
		local wall = new("Part")
		wall.Name = "Wall"
		wall.Anchored = true
		wall.Size = Vector3.new(1, 20, 40)
		wall.Position = Vector3.new(10, 5, 0)
		wall.Parent = map
	end
	local Dash = Bench.module(world, "ServerScriptService.Server.Dash")
	local request = world:makeRemote("RemoteEvent", "Dash")
	local log = {}
	world:call(function()
		local dash = Dash.new({
			request = request,
			distance = DISTANCE,
			cooldown = 1.5,
			geometry = { map },
			onDash = function(player, from, to)
				table.insert(log, { player = player, from = from, to = to })
			end,
		})
		dash:start()
	end)
	return world, request, log
end

local function dasher(world, position)
	local player = world.players.add({ character = true })
	if position then
		player.Character:PivotTo(CFrame.new(position))
	end
	return player
end

local function root(player)
	return player.Character.HumanoidRootPart.Position
end

local function fire(world, request, player, ...)
	local args = table.pack(...)
	world:call(function()
		request:_clientFire(player, table.unpack(args, 1, args.n))
	end)
	world:advance(0.05)
end

local function close(a, b)
	return (a - b).Magnitude < 0.01
end

describe("T13", function()
	it("[C1] a valid dash moves the character the configured distance", function()
		local world, request = boot(false)
		local player = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, player, Vector3.new(1, 0, 0))
		expect(close(root(player), Vector3.new(DISTANCE, 3, 0))).toBe(true)
		world:advance(2)
		fire(world, request, player, Vector3.new(0, 0, -1))
		expect(close(root(player), Vector3.new(DISTANCE, 3, -DISTANCE))).toBe(true)
	end)

	it("[C2] onDash reports each accepted dash once with root positions", function()
		local world, request, log = boot(false)
		local player = dasher(world, Vector3.new(5, 3, 5))
		fire(world, request, player, Vector3.new(0, 0, 1))
		expect(#log).toBe(1)
		expect(log[1].player).toBe(player)
		expect(close(log[1].from, Vector3.new(5, 3, 5))).toBe(true)
		expect(close(log[1].to, root(player))).toBe(true)
	end)

	it("[C3] client-supplied distances, magnitudes and vertical aim are ignored", function()
		local world, request = boot(false)
		local first = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, first, Vector3.new(1, 0, 0), 500)
		expect((root(first) - Vector3.new(0, 3, 0)).Magnitude).toBeLessThanOrEqual(DISTANCE + 0.01)
		local second = dasher(world, Vector3.new(0, 3, 50))
		fire(world, request, second, Vector3.new(0, 0, 1000))
		expect(close(root(second), Vector3.new(0, 3, 50 + DISTANCE))).toBe(true)
		local third = dasher(world, Vector3.new(50, 3, 0))
		fire(world, request, third, Vector3.new(1, 5, 0))
		expect(close(root(third), Vector3.new(50 + DISTANCE, 3, 0))).toBe(true)
		local fourth = dasher(world, Vector3.new(-50, 3, 0))
		fire(world, request, fourth, Vector3.new(0, 1, 0))
		expect(close(root(fourth), Vector3.new(-50, 3, 0))).toBe(true)
	end)

	it("[C4] the cooldown is enforced per player", function()
		local world, request, log = boot(false)
		local spammer = dasher(world, Vector3.new(0, 3, 0))
		local other = dasher(world, Vector3.new(0, 3, 30))
		world:call(function()
			for _ = 1, 10 do
				request:_clientFire(spammer, Vector3.new(1, 0, 0))
			end
			request:_clientFire(other, Vector3.new(1, 0, 0))
		end)
		world:advance(1)
		fire(world, request, spammer, Vector3.new(1, 0, 0))
		expect(close(root(spammer), Vector3.new(DISTANCE, 3, 0))).toBe(true)
		expect(close(root(other), Vector3.new(DISTANCE, 3, 30))).toBe(true)
		expect(#log).toBe(2)
		world:advance(0.5)
		fire(world, request, spammer, Vector3.new(1, 0, 0))
		expect(close(root(spammer), Vector3.new(2 * DISTANCE, 3, 0))).toBe(true)
	end)

	it("[C5] malformed directions are rejected without errors", function()
		local world, request, log = boot(false)
		local player = dasher(world, Vector3.new(0, 3, 0))
		local bad = {
			Vector3.new(0 / 0, 0, 0),
			Vector3.new(math.huge, 0, 0),
			Vector3.new(-math.huge, 0, 1),
			Vector3.zero,
			"forward",
			7,
			{ X = 1, Y = 0, Z = 0 },
			CFrame.new(1, 0, 0),
			player.Character,
		}
		fire(world, request, player)
		for _, value in bad do
			fire(world, request, player, value)
		end
		expect(close(root(player), Vector3.new(0, 3, 0))).toBe(true)
		expect(#log).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C6] a dash cannot pass through static geometry", function()
		local world, request = boot(true)
		local player = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, player, Vector3.new(1, 0, 0))
		local position = root(player)
		expect(position.X).toBeLessThanOrEqual(8)
		expect(position.X).toBeGreaterThanOrEqual(0)
		local free = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, free, Vector3.new(-1, 0, 0))
		expect(close(root(free), Vector3.new(-DISTANCE, 3, 0))).toBe(true)
	end)

	it("[C7] rejected requests do not start the cooldown, and dead or missing characters cannot dash", function()
		local world, request, log = boot(false)
		local player = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, player, Vector3.new(0 / 0, 0, 0))
		fire(world, request, player, Vector3.new(1, 0, 0))
		expect(close(root(player), Vector3.new(DISTANCE, 3, 0))).toBe(true)
		local dead = dasher(world, Vector3.new(0, 3, 40))
		dead.Character:FindFirstChildOfClass("Humanoid").Health = 0
		fire(world, request, dead, Vector3.new(1, 0, 0))
		expect(close(root(dead), Vector3.new(0, 3, 40))).toBe(true)
		local ghost = world.players.add({ character = false })
		fire(world, request, ghost, Vector3.new(1, 0, 0))
		local rootless = dasher(world, Vector3.new(0, 3, -40))
		rootless.Character.HumanoidRootPart:Destroy()
		fire(world, request, rootless, Vector3.new(1, 0, 0))
		expect(#log).toBe(1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] leaving players cause no errors or leaks", function()
		local world, request = boot(false)
		local warm = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, warm, Vector3.new(1, 0, 0))
		world.players.remove(warm)
		world:advance(2)
		local baseline = world:liveConnections()
		for _ = 1, 20 do
			local player = dasher(world, Vector3.new(0, 3, 0))
			fire(world, request, player, Vector3.new(1, 0, 0))
			world.players.remove(player)
			fire(world, request, player, Vector3.new(1, 0, 0))
			world:advance(2)
		end
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local world, request = boot(true)
		local player = dasher(world, Vector3.new(0, 3, 0))
		fire(world, request, player, Vector3.new(1, 0, 0))
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
