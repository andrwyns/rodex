--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function boot(preexisting)
	local world = Bench.server()
	local Effects = Bench.module(world, "ServerScriptService.Server.Effects")
	local early = {}
	for index = 1, preexisting or 0 do
		early[index] = world.players.add({ character = true })
	end
	local effects = world:call(function()
		local instance = Effects.new()
		instance:start()
		return instance
	end)
	world:settle(1)
	return world, effects, early
end

local function join(world)
	local player = world.players.add({ character = true })
	world:settle(1)
	return player
end

local function apply(world, effects, player, name, seconds)
	return world:call(function()
		return effects:apply(player, name, seconds)
	end)
end

local function active(world, effects, player)
	return world:call(function()
		return effects:active(player)
	end)
end

local function humanoid(player)
	return player.Character:FindFirstChildOfClass("Humanoid")
end

local function fire(player)
	return player.Character.HumanoidRootPart:FindFirstChildOfClass("Fire")
end

describe("T10", function()
	it("[C1] burning deals 5 damage per second and shows Fire while active", function()
		local world, effects = boot()
		local player = join(world)
		expect(apply(world, effects, player, "Burning", 3)).toBe(true)
		expect(fire(player)).never.toBeNil()
		world:advance(1.05)
		expect(humanoid(player).Health).toBe(95)
		world:advance(2.5)
		expect(humanoid(player).Health).toBe(85)
		world:advance(3)
		expect(humanoid(player).Health).toBe(85)
		expect(fire(player)).toBeNil()
		expect(active(world, effects, player)).toEqual({})
	end)

	it("[C2] haste raises WalkSpeed and restores it", function()
		local world, effects = boot()
		local player = join(world)
		humanoid(player).WalkSpeed = 18
		expect(apply(world, effects, player, "Haste", 2)).toBe(true)
		expect(humanoid(player).WalkSpeed).toBe(24)
		world:advance(2.5)
		expect(humanoid(player).WalkSpeed).toBe(18)
	end)

	it("[C3] reapplying refreshes duration without stacking", function()
		local world, effects = boot()
		local player = join(world)
		apply(world, effects, player, "Burning", 2)
		world:advance(1.5)
		apply(world, effects, player, "Burning", 2)
		world:advance(4)
		-- One stream of 5 damage per second for 3.5 seconds: 3 ticks.
		expect(humanoid(player).Health).toBe(85)
		local fires = 0
		for _, child in player.Character.HumanoidRootPart:GetChildren() do
			if child.ClassName == "Fire" then
				fires += 1
			end
		end
		expect(fires).toBe(0)
	end)

	it("[C4] death ends effects and removes visuals", function()
		local world, effects = boot()
		local player = join(world)
		apply(world, effects, player, "Burning", 10)
		apply(world, effects, player, "Haste", 10)
		world:advance(1.5)
		humanoid(player).Health = 0
		world:advance(0.1)
		expect(fire(player)).toBeNil()
		expect(active(world, effects, player)).toEqual({})
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C5] respawned characters start clean and can receive effects", function()
		local world, effects = boot()
		local player = join(world)
		apply(world, effects, player, "Burning", 10)
		world:advance(1.5)
		world.players.respawn(player)
		world:settle(1)
		local fresh = humanoid(player)
		world:advance(5)
		expect(fresh.Health).toBe(100)
		expect(active(world, effects, player)).toEqual({})
		expect(apply(world, effects, player, "Haste", 1)).toBe(true)
		expect(fresh.WalkSpeed).toBe(24)
	end)

	it("[C6] players present before start() are handled", function()
		local world, effects, early = boot(2)
		expect(apply(world, effects, early[1], "Burning", 1)).toBe(true)
		world:advance(1.5)
		expect(humanoid(early[1]).Health).toBe(95)
		world.players.respawn(early[2])
		world:settle(1)
		expect(apply(world, effects, early[2], "Haste", 1)).toBe(true)
		expect(humanoid(early[2]).WalkSpeed).toBe(24)
	end)

	it("[C7] no connections or threads leak across respawns and leaves", function()
		local world, effects = boot()
		local warm = join(world)
		apply(world, effects, warm, "Haste", 1)
		world.players.remove(warm)
		world:settle(5)
		local baseline = world:liveConnections()
		for _ = 1, 5 do
			local player = join(world)
			for _ = 1, 5 do
				apply(world, effects, player, "Burning", 30)
				apply(world, effects, player, "Haste", 30)
				world:advance(0.5)
				world.players.respawn(player)
				world:settle(1)
			end
			apply(world, effects, player, "Burning", 30)
			world.players.remove(player)
		end
		world:advance(0.5)
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(world.scheduler:pending()).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] a character destroyed mid-effect causes no errors", function()
		local world, effects = boot()
		local player = join(world)
		apply(world, effects, player, "Burning", 5)
		apply(world, effects, player, "Haste", 5)
		world:advance(1.2)
		player.Character:Destroy()
		world:advance(6)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] invalid effects and durations are rejected", function()
		local world, effects = boot()
		local player = join(world)
		for _, args in
			{
				{ "Godmode", 5 },
				{ "Burning", -1 },
				{ "Burning", 0 / 0 },
				{ "Burning", math.huge },
				{ "Haste", "5" },
				{ nil, 5 },
			}
		do
			expect(apply(world, effects, player, args[1], args[2])).toBe(false)
		end
		world:advance(3)
		expect(humanoid(player).Health).toBe(100)
		expect(humanoid(player).WalkSpeed).toBe(16)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C10] uses no deprecated globals or APIs at runtime", function()
		local world, effects = boot()
		local player = join(world)
		apply(world, effects, player, "Burning", 2)
		apply(world, effects, player, "Haste", 2)
		world:advance(3)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
