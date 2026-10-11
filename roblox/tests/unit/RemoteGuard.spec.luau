--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function setup(spec)
	local world = World.new({ project = "roblox" })
	local Validate = world:require("ReplicatedStorage.Shared.Validate")
	local RemoteGuard = world:require("ServerScriptService.Server.RemoteGuard")
	local event = world:makeRemote("RemoteEvent", "Act")
	local fn = world:makeRemote("RemoteFunction", "Ask")
	local calls = {}
	local violations = {}
	local guard = world:call(function()
		local g = RemoteGuard.new({
			onViolation = function(player, name, reason)
				table.insert(violations, { player = player, name = name, reason = reason })
			end,
		})
		g:onEvent(event, spec and spec(Validate) or {
			args = {
				Validate.string({ maxLength = 16, pattern = "^[%w_]+$" }),
				Validate.integer({ min = 1, max = 10 }),
			},
			rate = { capacity = 3, refillPerSecond = 1 },
		}, function(player, ...)
			table.insert(calls, { player = player, args = { ... } })
		end)
		g:onInvoke(fn, { args = { Validate.integer({ min = 0, max = 5 }) } }, function(_player, n)
			if n == 5 then
				error("internal detail: secret table at 0x1234")
			end
			return n * 2
		end)
		return g
	end)
	return world, guard, event, fn, calls, violations
end

describe("Validate", function()
	local world = World.new({ project = "roblox" })
	local Validate = world:require("ReplicatedStorage.Shared.Validate")

	it("rejects NaN, infinities, fractions and out-of-range numbers", function()
		local integer = Validate.integer({ min = 1, max = 10 })
		expect(integer(5)).toBe(true)
		expect((integer(0 / 0))).toBe(false)
		expect((integer(math.huge))).toBe(false)
		expect((integer(2.5))).toBe(false)
		expect((integer(11))).toBe(false)
		expect((integer("5"))).toBe(false)
	end)

	it("rejects invalid UTF-8, oversized and badly formatted strings", function()
		local name = Validate.string({ maxLength = 8, pattern = "^[%w_]+$" })
		expect(name("sword_1")).toBe(true)
		expect((name("\255\254"))).toBe(false)
		expect((name(string.rep("a", 9)))).toBe(false)
		expect((name("a b"))).toBe(false)
	end)

	it("rejects non-finite vectors and unexpected struct fields", function()
		local vector = Validate.vector3({ maxMagnitude = 100 })
		expect(vector(roblox.Vector3.new(1, 2, 3))).toBe(true)
		expect((vector(roblox.Vector3.new(0 / 0, 0, 0)))).toBe(false)
		expect((vector(roblox.Vector3.new(500, 0, 0)))).toBe(false)
		local struct =
			Validate.struct({ id = Validate.string(), count = Validate.optional(Validate.integer({ min = 1 })) })
		expect(struct({ id = "a" })).toBe(true)
		expect((struct({ id = "a", admin = true }))).toBe(false)
		expect((struct({ id = "a", count = -1 }))).toBe(false)
	end)

	it("rejects sparse or oversized arrays", function()
		local list = Validate.array(Validate.integer(), { maxLength = 3 })
		expect(list({ 1, 2, 3 })).toBe(true)
		expect((list({ 1, 2, 3, 4 }))).toBe(false)
		expect((list({ [1] = 1, [3] = 3 }))).toBe(false)
		-- selene: allow(mixed_table) -- deliberately malformed client input
		expect((list({ 1, x = 2 }))).toBe(false)
	end)

	it("rejects extra arguments", function()
		local check = Validate.args({ Validate.integer() })
		expect(check(1)).toBe(true)
		expect((check(1, 2))).toBe(false)
	end)
end)

describe("RateLimiter", function()
	it("allows a burst up to capacity, then refills over time", function()
		local world = World.new({ project = "roblox" })
		local RateLimiter = world:require("ReplicatedStorage.Shared.RateLimiter")
		local limiter = RateLimiter.new({ capacity = 2, refillPerSecond = 1, clock = world.env.os.clock })
		expect(limiter:consume("k")).toBe(true)
		expect(limiter:consume("k")).toBe(true)
		expect(limiter:consume("k")).toBe(false)
		world:advance(1.01)
		expect(limiter:consume("k")).toBe(true)
		limiter:remove("k")
		expect(limiter:size()).toBe(0)
	end)
end)

describe("RemoteGuard", function()
	it("passes valid requests to the handler", function()
		local world, _, event, _, calls = setup()
		local player = world.players.add()
		world:call(function()
			event:_clientFire(player, "sword", 3)
		end)
		expect(#calls).toBe(1)
		expect(calls[1].args[2]).toBe(3)
	end)

	it("drops malformed arguments before the handler runs", function()
		local world, _, event, _, calls, violations = setup()
		local player = world.players.add()
		for _, args in
			{ { 5, 3 }, { "sword", 0 / 0 }, { "sword", 99 }, { "sword", 2, "extra" }, { "a b", 1 }, { { "table" }, 1 } }
		do
			world:call(function()
				event:_clientFire(player, table.unpack(args))
			end)
			world:advance(2)
		end
		expect(#calls).toBe(0)
		expect(#violations).toBe(6)
	end)

	it("rate limits each player separately", function()
		local world, _, event, _, calls = setup()
		local spammer = world.players.add()
		local other = world.players.add()
		world:call(function()
			for _ = 1, 10 do
				event:_clientFire(spammer, "sword", 1)
			end
			event:_clientFire(other, "sword", 1)
		end)
		local spammerCalls = 0
		for _, call in calls do
			if call.player == spammer then
				spammerCalls += 1
			end
		end
		expect(spammerCalls).toBe(3)
		expect(#calls).toBe(4)
	end)

	it("applies the contextual allow check", function()
		local world, _, event, _, calls = setup(function(Validate)
			return {
				args = { Validate.string() },
				allow = function(_player, itemId)
					return itemId == "owned", "not owned"
				end,
			}
		end)
		local player = world.players.add()
		world:call(function()
			event:_clientFire(player, "stolen")
			event:_clientFire(player, "owned")
		end)
		expect(#calls).toBe(1)
		expect(calls[1].args[1]).toBe("owned")
	end)

	it("never returns server error details to the client", function()
		local world, _, _, fn = setup()
		local player = world.players.add()
		local ok, accepted, value = world:call(function()
			return fn:_clientInvoke(player, 2)
		end)
		expect(ok).toBe(true)
		expect(accepted).toBe(true)
		expect(value).toBe(4)
		local _, accepted2, message = world:call(function()
			return fn:_clientInvoke(player, 5)
		end)
		expect(accepted2).toBe(false)
		expect(message).toBe("error")
		local _, accepted3, message3 = world:call(function()
			return fn:_clientInvoke(player, "5")
		end)
		expect(accepted3).toBe(false)
		expect(message3).toBe("rejected")
	end)

	it("forgets players who leave and disconnects on destroy", function()
		local world, guard, event = setup()
		local player = world.players.add()
		world:call(function()
			event:_clientFire(player, "sword", 1)
		end)
		world.players.remove(player)
		for _, limiter in guard._limiters do
			expect(limiter:size()).toBe(0)
		end
		world:call(function()
			guard:destroy()
		end)
		expect(world:signalOf(event, "OnServerEvent"):connectionCount()).toBe(0)
		expect(world:signalOf(world.game:GetService("Players"), "PlayerRemoving"):connectionCount()).toBe(0)
	end)
end)
