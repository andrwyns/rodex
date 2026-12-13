--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local GROUNDED = { grounded = true }
local AIRBORNE = { grounded = false }
local LAUNCH = math.sqrt(2 * 196.2 * 7.2)

local function setup(options)
	local world = World.new({ project = "roblox" })
	local MovementValidator = world:require("ServerScriptService.Server.MovementValidator")
	local validator = world:call(function()
		return MovementValidator.new(options)
	end)
	return world, validator, MovementValidator
end

local function run(validator, key, state, velocity, seconds, rate, context)
	local decisions = {}
	local steps = math.floor(seconds * rate + 0.5)
	for _ = 1, steps do
		state.time += 1 / rate
		state.position += velocity / rate
		local decision = validator:observe(key, state.time, state.position, context or GROUNDED)
		table.insert(decisions, decision)
		if decision.action ~= "ok" and decision.position then
			state.position = decision.position
		end
	end
	return decisions
end

local function count(decisions, action)
	local total = 0
	for _, decision in decisions do
		if decision.action == action then
			total += 1
		end
	end
	return total
end

local function firstNotOk(decisions)
	for index, decision in decisions do
		if decision.action ~= "ok" then
			return index, decision
		end
	end
	return nil, nil
end

local function start(validator, key, position)
	local state = { time = 0, position = position or Vector3.new(0, 3, 0) }
	validator:reset(key, state.time, state.position)
	return state
end

describe("MovementValidator", function()
	it("accepts walking, server speed buffs and latency bursts", function()
		local _, validator = setup()
		local state = start(validator, "walker")
		local walking = run(validator, "walker", state, Vector3.new(16, 0, 0), 10, 10)
		expect(count(walking, "ok")).toBe(#walking)
		local frozen = run(validator, "walker", state, Vector3.zero, 1, 10)
		expect(count(frozen, "ok")).toBe(#frozen)
		state.time += 0.05
		state.position += Vector3.new(16, 0, 0)
		expect(validator:observe("walker", state.time, state.position, GROUNDED).action).toBe("ok")
		local sprint = run(validator, "walker", state, Vector3.new(0, 0, 32), 5, 10, { grounded = true, maxSpeed = 32 })
		expect(count(sprint, "ok")).toBe(#sprint)
		expect(validator:scoreOf("walker")).toBe(0)
	end)

	it("corrects a teleport to the last good position without flagging on one sample", function()
		local _, validator = setup()
		local state = start(validator, "blinker")
		run(validator, "blinker", state, Vector3.new(16, 0, 0), 2, 10)
		local lastGood = state.position
		local decision = validator:observe("blinker", state.time + 0.1, lastGood + Vector3.new(400, 0, 0), GROUNDED)
		expect(decision.action).toBe("correct")
		expect(decision.reason).toBe("speed")
		expect(decision.position).toBe(lastGood)
		expect(decision.score).toBeLessThanOrEqual(30)
		local still = validator:observe("blinker", state.time + 0.15, lastGood + Vector3.new(400, 0, 0), GROUNDED)
		expect(still.action).toBe("correct")
		expect(still.score).toBeLessThanOrEqual(30)
		expect(validator:observe("blinker", state.time + 0.2, lastGood, GROUNDED).action).toBe("ok")
	end)

	it("flags repeated violations once and lets isolated ones decay", function()
		local _, validator = setup()
		local state = start(validator, "repeat")
		local actions = {}
		for index = 1, 10 do
			state.time += 1
			local decision = validator:observe("repeat", state.time, Vector3.new(0, 3, 300 * index), GROUNDED)
			table.insert(actions, decision.action)
		end
		local flags, firstFlag = 0, nil
		for index, action in actions do
			if action == "flag" then
				flags += 1
				firstFlag = firstFlag or index
			else
				expect(action).toBe("correct")
			end
		end
		expect(flags).toBe(1)
		expect(firstFlag).toBeGreaterThan(2)

		local quiet = start(validator, "quiet")
		local decision = validator:observe("quiet", 0.1, Vector3.new(0, 3, 500), GROUNDED)
		expect(decision.action).toBe("correct")
		expect(validator:scoreOf("quiet")).toBeGreaterThan(0)
		quiet.time = 0.1
		run(validator, "quiet", quiet, Vector3.zero, 20, 2)
		expect(validator:scoreOf("quiet")).toBe(0)
	end)

	it("corrects a sustained speed hack within seconds", function()
		local _, validator = setup()
		local state = start(validator, "racer")
		local decisions = run(validator, "racer", state, Vector3.new(32, 0, 0), 10, 10)
		local index = firstNotOk(decisions)
		expect(index).never.toBeNil()
		expect(index).toBeLessThanOrEqual(30)
		expect(state.position.X).toBeLessThan(16 * 1.15 * 10 + 30)
	end)

	it("allows granted knockback and dashes, and only while the grant lasts", function()
		local _, validator = setup()
		local granted = start(validator, "granted")
		local plain = start(validator, "plain")
		run(validator, "granted", granted, Vector3.zero, 2, 10)
		run(validator, "plain", plain, Vector3.zero, 2, 10)
		validator:grant("granted", granted.time, { duration = 0.3, speed = 200 })
		local knock = run(validator, "granted", granted, Vector3.new(200, 0, 0), 0.3, 10)
		expect(count(knock, "ok")).toBe(#knock)
		local ungranted = run(validator, "plain", plain, Vector3.new(200, 0, 0), 0.3, 10)
		expect(count(ungranted, "ok")).toBeLessThan(#ungranted)
		run(validator, "granted", granted, Vector3.zero, 3, 10)
		local expired = run(validator, "granted", granted, Vector3.new(200, 0, 0), 0.3, 10)
		expect(count(expired, "ok")).toBeLessThan(#expired)
		expect(function()
			validator:grant("granted", granted.time, { duration = 0 })
		end).toThrow("duration")
	end)

	it("accepts server teleports, including samples from before the client applied them", function()
		local _, validator = setup()
		local state = start(validator, "traveler")
		run(validator, "traveler", state, Vector3.new(16, 0, 0), 1, 10)
		local destination = Vector3.new(800, 3, -400)
		validator:teleported("traveler", state.time, destination)
		local stale = validator:observe("traveler", state.time + 0.05, state.position, GROUNDED)
		expect(stale.action).toBe("ok")
		expect(validator:observe("traveler", state.time + 0.1, state.position, GROUNDED).action).toBe("ok")
		expect(validator:observe("traveler", state.time + 0.2, destination, GROUNDED).action).toBe("ok")
		state.time += 0.2
		state.position = destination
		local after = run(validator, "traveler", state, Vector3.new(0, 0, 16), 1, 10)
		expect(count(after, "ok")).toBe(#after)
		local jail = Vector3.new(-900, 3, 0)
		validator:teleported("traveler", state.time, jail)
		expect(validator:observe("traveler", state.time + 0.5, state.position, GROUNDED).action).toBe("ok")
		local escaped = validator:observe("traveler", state.time + 1.5, state.position, GROUNDED)
		expect(escaped.action).toBe("correct")
		expect(escaped.position).toBe(jail)
	end)

	it("allows jumps and falls but corrects flight and hovering", function()
		local _, validator = setup()
		local state = start(validator, "jumper")
		for _ = 1, 5 do
			local air = 2 * LAUNCH / 196.2
			local steps = 30
			for step = 1, steps - 1 do
				local t = air * step / steps
				local y = 3 + LAUNCH * t - 98.1 * t * t
				local decision =
					validator:observe("jumper", state.time + t, Vector3.new(state.position.X, y, 0), AIRBORNE)
				expect(decision.action).toBe("ok")
			end
			state.time += air
			expect(validator:observe("jumper", state.time, state.position, GROUNDED).action).toBe("ok")
			state.time += 0.2
			expect(validator:observe("jumper", state.time, state.position, GROUNDED).action).toBe("ok")
		end

		start(validator, "faller", Vector3.new(0, 200, 0))
		for step = 1, 40 do
			local t = step / 20
			local decision = validator:observe("faller", t, Vector3.new(0, 200 - 98.1 * t * t, 0), AIRBORNE)
			expect(decision.action).toBe("ok")
		end

		local flyer = start(validator, "flyer")
		local climb = run(validator, "flyer", flyer, Vector3.new(0, 30, 0), 1.5, 10, AIRBORNE)
		local index, decision = firstNotOk(climb)
		expect(index).never.toBeNil()
		expect(decision.reason).toBe("vertical")

		local hover = start(validator, "hover")
		hover.position = Vector3.new(0, 9, 0)
		local held = run(validator, "hover", hover, Vector3.zero, 3, 10, AIRBORNE)
		local hoverIndex, hoverDecision = firstNotOk(held)
		expect(hoverIndex).never.toBeNil()
		expect(hoverIndex).toBeLessThanOrEqual(20)
		expect(hoverDecision.reason).toBe("vertical")

		local roofer = start(validator, "roofer")
		run(validator, "roofer", roofer, Vector3.new(0, 0, 16), 1, 10)
		local roof = validator:observe("roofer", roofer.time + 0.1, roofer.position + Vector3.new(0, 120, 0), GROUNDED)
		expect(roof.action).toBe("correct")
		expect(roof.reason).toBe("vertical")
		local stairs = run(validator, "roofer", roofer, Vector3.new(0, 8, 16), 2, 10)
		expect(count(stairs, "ok")).toBe(#stairs)
		local vault = validator:observe("roofer", roofer.time + 0.1, roofer.position - Vector3.new(0, 200, 0), GROUNDED)
		expect(vault.action).toBe("correct")
		expect(vault.reason).toBe("vertical")

		local pad = start(validator, "pad")
		validator:grant("pad", 0, { duration = 1.5, vertical = true })
		local launched = run(validator, "pad", pad, Vector3.new(0, 60, 0), 1, 10, AIRBORNE)
		expect(count(launched, "ok")).toBe(#launched)
		local landing = run(validator, "pad", pad, Vector3.new(0, -40, 0), 1.5, 10, AIRBORNE)
		expect(count(landing, "ok")).toBe(#landing)
	end)

	it("rebases seats, exemptions and respawns instead of reporting them", function()
		local _, validator = setup()
		local rider = start(validator, "rider")
		local riding =
			run(validator, "rider", rider, Vector3.new(300, 0, 0), 2, 10, { seated = true, grounded = false })
		expect(count(riding, "ok")).toBe(#riding)
		local swimming =
			run(validator, "rider", rider, Vector3.new(0, 40, 0), 1, 10, { exempt = true, grounded = false })
		expect(count(swimming, "ok")).toBe(#swimming)
		local walking = run(validator, "rider", rider, Vector3.new(16, 0, 0), 1, 10)
		expect(count(walking, "ok")).toBe(#walking)

		local _, limited = setup({ vehicleSpeed = 60 })
		local driver = start(limited, "driver")
		local fast = run(limited, "driver", driver, Vector3.new(300, 0, 0), 1, 10, { seated = true })
		expect(count(fast, "ok")).toBeLessThan(#fast)

		start(validator, "respawner")
		local teleport = validator:observe("respawner", 0.1, Vector3.new(500, 3, 0), GROUNDED)
		expect(teleport.action).toBe("correct")
		local before = validator:scoreOf("respawner")
		local spawn = Vector3.new(-700, 3, 700)
		validator:reset("respawner", 1, spawn)
		expect(validator:observe("respawner", 1.1, spawn + Vector3.new(1, 0, 0), GROUNDED).action).toBe("ok")
		expect(validator:scoreOf("respawner")).toBeGreaterThan(before - 3)
	end)

	it("rejects non-finite positions and ignores out-of-order samples", function()
		local _, validator = setup()
		local state = start(validator, "glitch")
		run(validator, "glitch", state, Vector3.new(16, 0, 0), 1, 10)
		local lastGood = state.position
		local nan = validator:observe("glitch", state.time + 0.1, Vector3.new(0 / 0, 3, 0), GROUNDED)
		expect(nan.action).toBe("correct")
		expect(nan.reason).toBe("invalid position")
		expect(nan.position).toBe(lastGood)
		local huge = validator:observe("glitch", state.time + 0.2, Vector3.new(math.huge, 3, 0), GROUNDED)
		expect(huge.action).toBe("correct")
		local score = validator:scoreOf("glitch")
		local old = validator:observe("glitch", state.time - 5, Vector3.new(9000, 3, 0), GROUNDED)
		expect(old.action).toBe("ok")
		expect(validator:scoreOf("glitch")).toBe(score)
		local unknown = validator:observe("newcomer", 1, Vector3.new(50, 3, 50), GROUNDED)
		expect(unknown.action).toBe("ok")
		validator:forget("newcomer")
		expect(validator:scoreOf("newcomer")).toBe(0)
	end)

	it("treats non-finite speed inputs as zero so they cannot disable later checks", function()
		local _, validator = setup()
		local inputs = {
			{ grounded = true, carrySpeed = 0 / 0 },
			{ grounded = true, maxSpeed = 0 / 0 },
			{ grounded = true, carrySpeed = -math.huge },
		}
		for index, context in inputs do
			local key = "poisoned" .. index
			local state = start(validator, key)
			run(validator, key, state, Vector3.zero, 0.2, 10, context)
			local hack = run(validator, key, state, Vector3.new(200, 0, 0), 2, 10)
			expect(count(hack, "ok")).toBeLessThan(#hack)
		end
		local granted = start(validator, "badgrant")
		validator:grant("badgrant", granted.time, { duration = 0.2, speed = 0 / 0 })
		run(validator, "badgrant", granted, Vector3.zero, 1, 10)
		local afterGrant = run(validator, "badgrant", granted, Vector3.new(200, 0, 0), 2, 10)
		expect(count(afterGrant, "ok")).toBeLessThan(#afterGrant)
	end)

	it("caps the carry speed reported by the ground part", function()
		local _, validator = setup()
		local conveyor = start(validator, "conveyor")
		local belt =
			run(validator, "conveyor", conveyor, Vector3.new(40, 0, 0), 2, 10, { grounded = true, carrySpeed = 40 })
		expect(count(belt, "ok")).toBe(#belt)
		local spoofed = start(validator, "spoofed")
		local flung =
			run(validator, "spoofed", spoofed, Vector3.new(500, 0, 0), 2, 10, { grounded = true, carrySpeed = 1e6 })
		expect(count(flung, "ok")).toBeLessThan(#flung)
		local _, train = setup({ maxCarrySpeed = 600 })
		local rider = start(train, "rider")
		local ride = run(train, "rider", rider, Vector3.new(500, 0, 0), 2, 10, { grounded = true, carrySpeed = 500 })
		expect(count(ride, "ok")).toBe(#ride)
		expect(validator.maxCarrySpeed).toBe(64)
	end)

	it("corrects movement through static geometry", function()
		local world = World.new({ project = "roblox" })
		local MovementValidator = world:require("ServerScriptService.Server.MovementValidator")
		local wall = world.instances.new("Part")
		wall.Anchored = true
		wall.Size = Vector3.new(1, 20, 20)
		wall.Position = Vector3.new(10, 5, 0)
		wall.Parent = world.workspace
		local validator = world:call(function()
			return MovementValidator.new({ obstructed = MovementValidator.staticObstruction({ wall }) })
		end)
		local state = start(validator, "ghost")
		local through = run(validator, "ghost", state, Vector3.new(16, 0, 0), 2, 10)
		local index, decision = firstNotOk(through)
		expect(index).never.toBeNil()
		expect(decision.reason).toBe("obstructed")
		expect(decision.position.X).toBeLessThan(10)
		local along = start(validator, "runner", Vector3.new(5, 3, -30))
		local parallel = run(validator, "runner", along, Vector3.new(0, 0, 16), 3, 10)
		expect(count(parallel, "ok")).toBe(#parallel)
	end)

	it("keeps a teleport made before the first sample of a new character", function()
		local world = World.new({ project = "roblox" })
		local floor = world.instances.new("Part")
		floor.Anchored = true
		floor.Size = Vector3.new(4000, 1, 4000)
		floor.Parent = world.workspace
		local MovementValidator = world:require("ServerScriptService.Server.MovementValidator")
		local validator = world:call(function()
			local instance = MovementValidator.new()
			instance:start({ interval = 0.1 })
			return instance
		end)
		local player = world.players.add({ character = true })
		local function arrive(destination)
			local root = player.Character.HumanoidRootPart
			local spawn = root.Position
			world:call(function()
				validator:teleportCharacter(player, CFrame.new(destination))
			end)
			for _ = 1, 9 do
				root.Position = spawn
				world:step(1)
			end
			root.Position = destination
			world:step(30)
			return root.Position
		end
		expect((arrive(Vector3.new(500, 3, 500)) - Vector3.new(500, 3, 500)).Magnitude).toBeLessThan(0.01)
		world.players.respawn(player)
		expect((arrive(Vector3.new(-500, 3, 500)) - Vector3.new(-500, 3, 500)).Magnitude).toBeLessThan(0.01)
		expect(validator:scoreOf(player)).toBe(0)
		validator:destroy()
	end)

	it("samples characters on Heartbeat and corrects, teleports and cleans up", function()
		local world = World.new({ project = "roblox" })
		local new = world.instances.new
		local floor = new("Part")
		floor.Anchored = true
		floor.Size = Vector3.new(2000, 1, 2000)
		floor.Position = Vector3.new(0, 0, 0)
		floor.Parent = world.workspace
		local MovementValidator = world:require("ServerScriptService.Server.MovementValidator")
		local baseline = world:liveConnections()
		local validator = world:call(function()
			local instance = MovementValidator.new()
			instance:start({ interval = 0.1 })
			return instance
		end)
		local player = world.players.add({ character = true })
		local root = player.Character.HumanoidRootPart
		world:step(12)
		for _ = 1, 120 do
			root.Position += Vector3.new(16 / 60, 0, 0)
			world:step(1)
		end
		expect(root.Position.X).toBeCloseTo(32, 1)

		root.Position = Vector3.new(400, 3, 0)
		world:step(12)
		expect(root.Position.X).toBeLessThan(40)
		expect(world:warningsMatching("MovementValidator")).toBe(0)

		world:call(function()
			validator:teleportCharacter(player, CFrame.new(-300, 3, 200))
		end)
		world:step(30)
		expect(root.Position.X).toBeCloseTo(-300, 1)

		local seat = new("Seat")
		seat.Parent = world.workspace
		player.Character:FindFirstChildOfClass("Humanoid").SeatPart = seat
		root.Position = Vector3.new(300, 3, 300)
		world:step(12)
		expect(root.Position.X).toBeCloseTo(300, 1)
		player.Character:FindFirstChildOfClass("Humanoid").SeatPart = nil

		world.spawnPosition = Vector3.new(-600, 3, -600)
		world.players.respawn(player)
		local newRoot = player.Character.HumanoidRootPart
		world:step(12)
		for _ = 1, 30 do
			newRoot.Position += Vector3.new(0, 0, 16 / 60)
			world:step(1)
		end
		expect(newRoot.Position.X).toBeCloseTo(-600, 1)
		expect(newRoot.Position.Z).toBeCloseTo(-592, 1)

		world.players.remove(player)
		expect(next(validator._tracks)).toBeNil()
		expect(next(validator._characters)).toBeNil()
		validator:destroy()
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
