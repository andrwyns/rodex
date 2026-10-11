--!nocheck
local fs = require("@lune/fs")
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3 = roblox.Vector3

-- Deterministic positions (Lune has no Roblox Random datatype).
local function lcg(seed)
	local state = seed
	return function(low, high)
		state = (state * 48271) % 2147483647
		return low + (high - low) * state / 2147483647
	end
end
local here = debug.info(1, "s"):match("^(.*)[/\\]")
local CALIBRATION = fs.readFile(here .. "/calibration/PerFramePads.luau")

local function makePads(world, positions)
	local folder = world.instances.new("Folder")
	folder.Name = "HealingPads"
	for index, position in positions do
		local pad = world.instances.new("Part")
		pad.Name = "Pad" .. index
		pad.Anchored = true
		pad.Position = position
		pad.Parent = folder
	end
	folder.Parent = world.workspace
	return folder
end

local function boot(positions, moduleOverride)
	local world = Bench.server()
	local HealingPads
	if moduleOverride then
		local module = world.instances.new("ModuleScript")
		module.Name = "Calibration"
		world:setSource(module, moduleOverride, "calibration/PerFramePads")
		module.Parent = world.game:GetService("ServerScriptService")
		HealingPads = world:require("ServerScriptService.Calibration")
	else
		HealingPads = Bench.module(world, "ServerScriptService.Server.HealingPads")
	end
	local folder = makePads(world, positions or { Vector3.new(0, 0, 0) })
	local service = world:call(function()
		return HealingPads.new({ pads = folder, radius = 15, amount = 5, interval = 0.2 })
	end)
	return world, service, folder
end

local function start(world, service)
	world:call(function()
		service:start()
	end)
end

local function placed(world, position, health)
	local player = world.players.add({ character = true })
	player.Character.HumanoidRootPart.Position = position
	player.Character.Humanoid.Health = health or 50
	return player
end

local function health(player)
	return player.Character.Humanoid.Health
end

describe("T11", function()
	it("[C1] heals nearby players at the configured rate only", function()
		local world, service = boot()
		local near = placed(world, Vector3.new(10, 0, 0))
		local far = placed(world, Vector3.new(20, 0, 0))
		start(world, service)
		world:step(60, 1 / 60)
		expect(math.abs(health(near) - 75)).toBeLessThanOrEqual(5)
		expect(health(far)).toBe(50)
	end)

	it("[C2] heals once per tick near several pads", function()
		local world, service = boot({ Vector3.new(0, 0, 0), Vector3.new(2, 0, 0), Vector3.new(0, 0, 2) })
		local player = placed(world, Vector3.new(1, 0, 1))
		start(world, service)
		world:step(60, 1 / 60)
		expect(math.abs(health(player) - 75)).toBeLessThanOrEqual(5)
	end)

	it("[C3] never exceeds MaxHealth or heals the dead", function()
		local world, service = boot()
		local almost = placed(world, Vector3.new(1, 0, 0), 98)
		local dead = placed(world, Vector3.new(2, 0, 0), 50)
		dead.Character.Humanoid.Health = 0
		start(world, service)
		world:step(60, 1 / 60)
		expect(health(almost)).toBe(100)
		expect(health(dead)).toBe(0)
	end)

	it("[C4] CPU cost at 50 players x 300 pads is at most 35% of a per-frame scan", function()
		local positions = {}
		local random = lcg(7)
		for index = 1, 300 do
			positions[index] = Vector3.new(random(-500, 500), 0, random(-500, 500))
		end
		local function measure(source)
			local world, service = boot(positions, source)
			local rng = lcg(11)
			for _ = 1, 50 do
				placed(world, Vector3.new(rng(-500, 500), 0, rng(-500, 500)), 10)
			end
			start(world, service)
			world:step(30, 1 / 60)
			local began = os.clock()
			world:step(120, 1 / 60)
			return os.clock() - began
		end
		local candidate = measure(nil)
		local baseline = measure(CALIBRATION)
		expect(candidate / baseline).toBeLessThanOrEqual(0.35)
	end)

	it("[C5] pads added or removed at runtime take effect", function()
		local world, service, folder = boot({ Vector3.new(0, 0, 0) })
		local player = placed(world, Vector3.new(200, 0, 0))
		start(world, service)
		local pad = world.instances.new("Part")
		pad.Anchored = true
		pad.Position = Vector3.new(195, 0, 0)
		pad.Parent = folder
		world:step(60, 1 / 60)
		expect(health(player)).toBeGreaterThan(60)
		pad:Destroy()
		local before = health(player)
		world:step(60, 1 / 60)
		expect(health(player)).toBe(before)
	end)

	it("[C6] stop() ends healing and disconnects everything", function()
		local world, service = boot()
		local baseline = world:liveConnections()
		local player = placed(world, Vector3.new(1, 0, 0))
		baseline = world:liveConnections()
		start(world, service)
		world:step(30, 1 / 60)
		world:call(function()
			service:stop()
		end)
		local before = health(player)
		world:step(60, 1 / 60)
		expect(health(player)).toBe(before)
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
	end)

	it("[C7] respawns and leaving players cause no errors", function()
		local world, service = boot()
		start(world, service)
		for _ = 1, 10 do
			local player = placed(world, Vector3.new(1, 0, 0))
			world:step(10, 1 / 60)
			world.players.respawn(player)
			world:step(10, 1 / 60)
			player.Character:Destroy()
			world:step(5, 1 / 60)
			world.players.remove(player)
		end
		world:step(30, 1 / 60)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] uses no deprecated globals or APIs at runtime", function()
		local world, service = boot()
		placed(world, Vector3.new(1, 0, 0))
		start(world, service)
		world:step(60, 1 / 60)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
