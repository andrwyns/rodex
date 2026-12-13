--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local TARGET = 1 / 64
local SLOW = 1 / 32

local function setup(options)
	local world = World.new({ project = "roblox", isClient = true })
	local QualityGovernor = world:require("ReplicatedStorage.Shared.QualityGovernor")
	local changes = {}
	local merged = { tiers = 3, targetFrameTime = TARGET }
	for key, value in options or {} do
		merged[key] = value
	end
	merged.onChanged = function(tier, previous)
		table.insert(changes, { tier = tier, previous = previous })
	end
	return QualityGovernor.new(merged), changes, world, QualityGovernor
end

local function feed(governor, frameTime, seconds)
	local frames = math.round(seconds / frameTime)
	for _ = 1, frames do
		governor:sample(frameTime)
	end
	return governor:tier()
end

describe("QualityGovernor", function()
	it("downgrades after two slow windows, not one", function()
		local governor, changes = setup()
		expect(governor:tier()).toBe(3)
		expect(feed(governor, SLOW, 0.5)).toBe(3)
		expect(feed(governor, SLOW, 0.5)).toBe(2)
		expect(#changes).toBe(1)
		expect(changes[1].tier).toBe(2)
		expect(changes[1].previous).toBe(3)
		expect(feed(governor, SLOW, 1)).toBe(1)
		expect(feed(governor, SLOW, 5)).toBe(1)
		expect(#changes).toBe(2)
	end)

	it("upgrades only after ten good windows in a row", function()
		local governor = setup({ initialTier = 1 })
		expect(feed(governor, TARGET, 4.9)).toBe(1)
		expect(feed(governor, TARGET, 0.1)).toBe(2)
		expect(feed(governor, SLOW, 0.5)).toBe(2)
		expect(feed(governor, TARGET, 4.5)).toBe(2)
	end)

	it("holds its tier inside the hysteresis band", function()
		local governor, changes = setup({ initialTier = 2 })
		expect(feed(governor, 0.0185, 30)).toBe(2)
		expect(#changes).toBe(0)
	end)

	it("downgrades when too many frames miss the budget even if the average is fine", function()
		local governor = setup()
		for _ = 1, 8 do
			for _ = 1, 8 do
				governor:sample(0.010)
			end
			governor:sample(0.030)
			governor:sample(0.030)
		end
		expect(governor:tier()).toBe(2)
	end)

	it("survives one hitch and ignores pauses longer than maxSample", function()
		local governor, changes = setup()
		governor:sample(0.4)
		feed(governor, TARGET, 0.1)
		feed(governor, TARGET, 1)
		governor:sample(3)
		governor:sample(3)
		governor:sample(5)
		feed(governor, TARGET, 1)
		expect(governor:tier()).toBe(3)
		expect(#changes).toBe(0)
	end)

	it("ignores invalid samples", function()
		local governor = setup()
		for _ = 1, 100 do
			governor:sample(0 / 0)
			governor:sample(-1)
			governor:sample(0)
			governor:sample(math.huge)
		end
		expect(governor:tier()).toBe(3)
		expect(feed(governor, SLOW, 1)).toBe(2)
	end)

	it("doubles the wait after an upgrade that fails, then relaxes once a tier holds", function()
		local governor, changes = setup({ initialTier = 2 })
		expect(feed(governor, TARGET, 5)).toBe(3)
		expect(feed(governor, SLOW, 1)).toBe(2)
		expect(feed(governor, TARGET, 5)).toBe(2)
		expect(feed(governor, TARGET, 5)).toBe(3)
		expect(#changes).toBe(3)
		expect(feed(governor, TARGET, 11)).toBe(3)
		feed(governor, SLOW, 1)
		expect(governor:tier()).toBe(2)
		expect(feed(governor, TARGET, 5)).toBe(3)
	end)

	it("caps the backoff at maxUpgradeAfter", function()
		local governor = setup({ initialTier = 2, maxUpgradeAfter = 15 })
		expect(feed(governor, TARGET, 5)).toBe(3)
		expect(feed(governor, SLOW, 1)).toBe(2)
		expect(feed(governor, TARGET, 7.5)).toBe(3)
	end)

	it("respects a player ceiling immediately and when upgrading", function()
		local governor, changes = setup()
		governor:setCeiling(2)
		expect(governor:tier()).toBe(2)
		expect(changes[1].previous).toBe(3)
		expect(feed(governor, TARGET, 20)).toBe(2)
		governor:setCeiling(3)
		expect(feed(governor, TARGET, 5)).toBe(3)
		governor:setTier(1)
		expect(governor:tier()).toBe(1)
		governor:setCeiling(1)
		governor:setTier(3)
		expect(governor:tier()).toBe(1)
	end)

	it("picks the value for the current tier", function()
		local governor = setup({ initialTier = 2 })
		expect(governor:pick({ 0.25, 0.6, 1 })).toBe(0.6)
		expect(function()
			governor:pick({ 1, 2 })
		end).toThrow()
	end)

	it("reset discards a partial window", function()
		local governor = setup()
		feed(governor, SLOW, 0.75)
		governor:reset()
		expect(feed(governor, TARGET, 0.25)).toBe(3)
		expect(feed(governor, SLOW, 0.5)).toBe(3)
	end)

	it("samples Heartbeat when bound", function()
		local governor, _, world = setup()
		local connection = world:call(function()
			return governor:bind(world.game:GetService("RunService").Heartbeat)
		end)
		world:step(90, 1 / 30)
		expect(governor:tier()).toBe(1)
		connection:Disconnect()
	end)

	it("validates its options", function()
		local _, _, _, QualityGovernor = setup()
		local function bad(options)
			local merged = { tiers = 3, targetFrameTime = TARGET }
			for key, value in options do
				merged[key] = value
			end
			return not pcall(QualityGovernor.new, merged)
		end
		expect(bad({ tiers = 1 })).toBe(true)
		expect(bad({ targetFrameTime = 0 })).toBe(true)
		expect(bad({ targetFrameTime = 0 / 0 })).toBe(true)
		expect(bad({ initialTier = 4 })).toBe(true)
		expect(bad({ upgradeRatio = 1.3 })).toBe(true)
		expect(bad({ upgradeAfter = 2 })).toBe(true)
		expect(bad({ maxSlowShare = 1 })).toBe(true)
		expect(bad({})).toBe(false)
	end)
end)
