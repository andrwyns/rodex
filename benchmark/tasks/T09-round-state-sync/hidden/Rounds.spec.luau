--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function boot(playerCount)
	local world = Bench.server()
	local Rounds = Bench.module(world, "ServerScriptService.Server.Rounds")
	local players = {}
	for index = 1, playerCount or 2 do
		players[index] = world.players.add()
	end
	local rounds = world:call(function()
		local instance = Rounds.new({ intermission = 10, roundLength = 60, results = 5, minPlayers = 2 })
		instance:start()
		return instance
	end)
	world:advance(0.01)
	local state = world.game:GetService("ReplicatedStorage"):FindFirstChild("RoundState")
	-- Record every Phase change with its virtual time.
	local log = {}
	if state then
		state:GetAttributeChangedSignal("Phase"):Connect(function()
			table.insert(log, {
				phase = state:GetAttribute("Phase"),
				at = world.scheduler.now,
				endsAt = state:GetAttribute("EndsAt"),
				round = state:GetAttribute("Round"),
			})
		end)
	end
	return world, rounds, state, log, players
end

local function phase(world, rounds)
	return world:call(function()
		return rounds:phase()
	end)
end

describe("T09", function()
	it("[C1] phases follow the configured sequence and durations", function()
		local world, rounds = boot(2)
		expect(phase(world, rounds)).toBe("Intermission")
		world:advance(9.5)
		expect(phase(world, rounds)).toBe("Intermission")
		world:advance(1)
		expect(phase(world, rounds)).toBe("Playing")
		world:advance(59)
		expect(phase(world, rounds)).toBe("Playing")
		world:advance(1)
		expect(phase(world, rounds)).toBe("Results")
		world:advance(5)
		expect(phase(world, rounds)).toBe("Intermission")
	end)

	it("[C2] no timing drift over ten rounds", function()
		local world, _, state, log = boot(2)
		world:advance(10 * 75 + 1)
		local starts = {}
		for _, entry in log do
			if entry.phase == "Playing" then
				table.insert(starts, entry.at)
			end
		end
		expect(#starts).toBeGreaterThanOrEqual(10)
		for index, at in starts do
			expect(math.abs(at - (10 + (index - 1) * 75))).toBeLessThanOrEqual(0.3)
		end
		expect(state:GetAttribute("Round")).toBe(#starts)
	end)

	it("[C3] too few players keeps the server in Intermission", function()
		local world, rounds, state = boot(1)
		world:advance(35)
		expect(phase(world, rounds)).toBe("Intermission")
		expect(state:GetAttribute("EndsAt")).toBeGreaterThan(world:now())
		world.players.add()
		world:advance(11)
		expect(phase(world, rounds)).toBe("Playing")
	end)

	it("[C4] rounds end early when players drop below the minimum", function()
		local world, rounds, _, _, players = boot(2)
		world:advance(15)
		expect(phase(world, rounds)).toBe("Playing")
		world.players.remove(players[2])
		world:advance(1)
		expect(phase(world, rounds)).toBe("Results")
	end)

	it("[C5] replicated attributes give late joiners an accurate countdown", function()
		local world, _, state = boot(2)
		expect(state).never.toBeNil()
		world:advance(25)
		expect(state:GetAttribute("Phase")).toBe("Playing")
		expect(state:GetAttribute("Round")).toBe(1)
		local remaining = state:GetAttribute("EndsAt") - world:now()
		expect(math.abs(remaining - 45)).toBeLessThanOrEqual(0.3)
	end)

	it("[C6] only admins can skip; malformed requests are ignored", function()
		local world, rounds, _, _, players = boot(2)
		local skip = world.game:GetService("ReplicatedStorage"):FindFirstChild("RoundSkip")
		expect(skip).never.toBeNil()
		world:call(function()
			skip:_clientFire(players[1])
			skip:_clientFire(players[1], "Playing", { force = true })
		end)
		world:advance(1)
		expect(phase(world, rounds)).toBe("Intermission")
		players[2]:SetAttribute("Admin", true)
		world:call(function()
			skip:_clientFire(players[2])
		end)
		world:advance(1)
		expect(phase(world, rounds)).toBe("Playing")
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C7] replicated state is not rewritten every frame", function()
		local world, _, state = boot(2)
		local writes = 0
		state.AttributeChanged:Connect(function()
			writes += 1
		end)
		world:step(60 * 60, 1 / 60)
		expect(writes).toBeLessThanOrEqual(30)
	end)

	it("[C8] no uncaught errors or runaway threads", function()
		local world = boot(3)
		world:advance(400)
		expect(#world:uncaughtErrors()).toBe(0)
		expect(world.scheduler:pending()).toBeLessThanOrEqual(5)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local world = boot(2)
		world:advance(80)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
