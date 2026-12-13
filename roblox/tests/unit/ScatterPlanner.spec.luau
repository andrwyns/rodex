--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector3, Vector2 = roblox.Vector3, roblox.Vector2

local function setup()
	local world = World.new({ project = "roblox" })
	return world:require("ReplicatedStorage.Shared.ScatterPlanner"), world.env.Random
end

local function positions(plan)
	local list = {}
	for _, cframe in plan.cframes do
		table.insert(list, cframe.Position)
	end
	return list
end

local function base(Random, seed, overrides)
	local options = {
		rng = Random.new(seed),
		origin = Vector3.new(-50, 0, -50),
		size = Vector2.new(100, 100),
		count = 40,
		spacing = 8,
	}
	for key, value in overrides or {} do
		options[key] = value
	end
	return options
end

describe("ScatterPlanner", function()
	it("repeats the same layout for the same seed and changes it for another", function()
		local ScatterPlanner, Random = setup()
		local first = positions(ScatterPlanner.plan(base(Random, 7)))
		local again = positions(ScatterPlanner.plan(base(Random, 7)))
		local other = positions(ScatterPlanner.plan(base(Random, 8)))
		expect(#first).toBe(40)
		local same, differs = true, false
		for index, point in first do
			if (point - again[index]).Magnitude > 1e-9 then
				same = false
			end
			if other[index] == nil or (point - other[index]).Magnitude > 1e-6 then
				differs = true
			end
		end
		expect(same).toBe(true)
		expect(differs).toBe(true)
	end)

	it("keeps every point inside the area, apart by the spacing and out of exclusion zones", function()
		local ScatterPlanner, Random = setup()
		local exclusions =
			{ { center = Vector3.new(0, 0, 0), radius = 20 }, { center = Vector3.new(40, 0, 40), radius = 6 } }
		for seed = 1, 6 do
			local options = base(Random, seed, { count = 120, spacing = 6, exclusions = exclusions })
			local plan = ScatterPlanner.plan(options)
			local points = positions(plan)
			expect(#points > 40).toBe(true)
			expect(#ScatterPlanner.check(points, 6, options.origin, options.size, exclusions)).toBe(0)
			expect(plan.rejected.exclusion > 0).toBe(true)
			expect(plan.rejected.spacing > 0).toBe(true)
		end
	end)

	it("stops after count times attempts when the area cannot hold the request", function()
		local ScatterPlanner, Random = setup()
		local plan =
			ScatterPlanner.plan(base(Random, 3, { size = Vector2.new(10, 10), count = 50, spacing = 6, attempts = 5 }))
		expect(#plan.cframes < 50).toBe(true)
		expect(plan.tries).toBe(250)
		local roomy = ScatterPlanner.plan(base(Random, 3, { count = 10, attempts = 5 }))
		expect(#roomy.cframes).toBe(10)
		expect(roomy.tries < 50).toBe(true)
	end)

	it("keeps clear of props that already exist", function()
		local ScatterPlanner, Random = setup()
		local existing = {}
		for x = -48, 48, 6 do
			table.insert(existing, Vector3.new(x, 0, 0))
		end
		local plan = ScatterPlanner.plan(base(Random, 11, { count = 60, spacing = 5, existing = existing }))
		for _, point in positions(plan) do
			for _, other in existing do
				expect(Vector2.new(point.X - other.X, point.Z - other.Z).Magnitude >= 5).toBe(true)
			end
		end
	end)

	it("keeps clear of an existing prop at negative zero", function()
		local ScatterPlanner, Random = setup()
		for seed = 1, 20 do
			local plan = ScatterPlanner.plan(base(Random, seed, {
				origin = Vector3.new(0, 0, 0),
				size = Vector2.new(4, 4),
				count = 3,
				spacing = 8,
				existing = { Vector3.new(-0, 0, -0) },
			}))
			expect(#plan.cframes).toBe(0)
		end
	end)

	it("snaps to the ground probe and rejects misses and steep slopes", function()
		local ScatterPlanner, Random = setup()
		local steep = Vector3.new(1, 1, 0).Unit
		local gentle = Vector3.new(0.2, 1, 0).Unit
		local function ground(x, z)
			if x < -25 then
				return nil, nil
			end
			local normal = if x > 25 then steep else gentle
			return Vector3.new(x, 3 + z * 0.1, z), normal
		end
		local plan = ScatterPlanner.plan(base(Random, 5, { count = 30, ground = ground, maxSlope = 30 }))
		expect(plan.rejected.ground > 0).toBe(true)
		expect(plan.rejected.slope > 0).toBe(true)
		for _, point in positions(plan) do
			expect(point.X >= -25 and point.X <= 25).toBe(true)
			expect(math.abs(point.Y - (3 + point.Z * 0.1)) < 1e-6).toBe(true)
		end
		local loose = ScatterPlanner.plan(base(Random, 5, { count = 30, ground = ground, maxSlope = 60 }))
		local steepAccepted = false
		for _, point in positions(loose) do
			if point.X > 25 then
				steepAccepted = true
			end
		end
		expect(steepAccepted).toBe(true)
	end)

	it("rejects zero and NaN ground normals under a slope limit", function()
		local ScatterPlanner, Random = setup()
		local function ground(x, z)
			local normal = if x < 0 then Vector3.zero else Vector3.new(0 / 0, 1, 0)
			return Vector3.new(x, 0, z), normal
		end
		local plan = ScatterPlanner.plan(base(Random, 5, { count = 10, ground = ground, maxSlope = 30 }))
		expect(#plan.cframes).toBe(0)
		expect(plan.rejected.slope).toBe(plan.tries)
	end)

	it("only turns props when randomYaw is set", function()
		local ScatterPlanner, Random = setup()
		for _, cframe in ScatterPlanner.plan(base(Random, 9, { count = 10 })).cframes do
			expect((cframe.LookVector - Vector3.new(0, 0, -1)).Magnitude < 1e-6).toBe(true)
		end
		local turned = 0
		for _, cframe in ScatterPlanner.plan(base(Random, 9, { count = 10, randomYaw = true })).cframes do
			expect(math.abs(cframe.LookVector.Y) < 1e-6).toBe(true)
			if (cframe.LookVector - Vector3.new(0, 0, -1)).Magnitude > 1e-3 then
				turned += 1
			end
		end
		expect(turned >= 8).toBe(true)
	end)

	it("reports crowded, outside and excluded points", function()
		local ScatterPlanner = setup()
		local points = { Vector3.new(0, 0, 0), Vector3.new(3, 0, 0), Vector3.new(200, 0, 0), Vector3.new(30, 0, 30) }
		local problems = ScatterPlanner.check(
			points,
			5,
			Vector3.new(-50, 0, -50),
			Vector2.new(100, 100),
			{ { center = Vector3.new(30, 0, 30), radius = 4 } }
		)
		local text = table.concat(problems, " | ")
		expect(#problems).toBe(3)
		expect(text:find("points 1 and 2", 1, true) ~= nil).toBe(true)
		expect(text:find("point 3 is outside", 1, true) ~= nil).toBe(true)
		expect(text:find("point 4 is inside an exclusion", 1, true) ~= nil).toBe(true)
	end)

	it("rejects invalid options", function()
		local ScatterPlanner, Random = setup()
		expect(pcall(ScatterPlanner.plan, base(Random, 1, { spacing = 0 }))).toBe(false)
		expect(pcall(ScatterPlanner.plan, base(Random, 1, { count = 2.5 }))).toBe(false)
		expect(pcall(ScatterPlanner.plan, base(Random, 1, { size = Vector2.new(0, 10) }))).toBe(false)
	end)
end)
