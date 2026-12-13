--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector3, Enum = roblox.Vector3, roblox.Enum

local function setup()
	local world = World.new({ project = "roblox" })
	return world:require("ReplicatedStorage.Shared.TerrainField")
end

local function grass()
	return Enum.Material.Grass
end

describe("TerrainField", function()
	it("snaps an area outward to the 4-stud voxel grid in either corner order", function()
		local TerrainField = setup()
		local area = TerrainField.align(Vector3.new(9, -3, 2), Vector3.new(-5, 13, 30))
		expect(area.min).toBe(Vector3.new(-8, -4, 0))
		expect(area.max).toBe(Vector3.new(12, 16, 32))
		expect(TerrainField.voxelCount(area)).toBe(5 * 5 * 8)
	end)

	it("splits an area into aligned columns that cover it exactly once", function()
		local TerrainField = setup()
		local chunks = TerrainField.chunks(Vector3.new(-30, 0, -10), Vector3.new(70, 64, 50), 8)
		local area = TerrainField.align(Vector3.new(-30, 0, -10), Vector3.new(70, 64, 50))
		local total = 0
		for index, chunk in chunks do
			total += TerrainField.voxelCount(chunk)
			for _, value in { chunk.min.X, chunk.min.Y, chunk.min.Z, chunk.max.X, chunk.max.Y, chunk.max.Z } do
				expect(value % 4).toBe(0)
			end
			expect(chunk.max.X - chunk.min.X <= 32).toBe(true)
			expect(chunk.max.Z - chunk.min.Z <= 32).toBe(true)
			expect(chunk.min.Y).toBe(area.min.Y)
			expect(chunk.max.Y).toBe(area.max.Y)
			for other = index + 1, #chunks do
				local b = chunks[other]
				local overlaps = chunk.min.X < b.max.X
					and b.min.X < chunk.max.X
					and chunk.min.Z < b.max.Z
					and b.min.Z < chunk.max.Z
				expect(overlaps).toBe(false)
			end
		end
		expect(total).toBe(TerrainField.voxelCount(area))
		expect(#chunks).toBe(4 * 2)
	end)

	it("refuses chunks over the documented voxel limit", function()
		local TerrainField = setup()
		expect(pcall(TerrainField.chunks, Vector3.new(0, 0, 0), Vector3.new(1024, 1024, 1024), 256)).toBe(false)
		expect(pcall(TerrainField.chunks, Vector3.new(0, 0, 0), Vector3.new(1024, 1024, 1024), 64)).toBe(true)
		local huge = { min = Vector3.new(0, 0, 0), max = Vector3.new(1024, 1024, 1024) }
		expect(pcall(TerrainField.fill, huge, function()
			return 0
		end, grass)).toBe(false)
	end)

	it("fills solid below the surface, a fraction in the surface voxel and air above", function()
		local TerrainField = setup()
		local chunk = { min = Vector3.new(0, 0, 0), max = Vector3.new(8, 16, 4) }
		local depths = {}
		local voxels = TerrainField.fill(chunk, function()
			return 10
		end, function(_, y, _, depth)
			depths[y] = depth
			return if depth > 4 then Enum.Material.Rock else Enum.Material.Grass
		end)
		expect(voxels.size).toBe(Vector3.new(2, 4, 1))
		expect(#voxels.materials).toBe(2)
		expect(#voxels.occupancy[1]).toBe(4)
		expect(#voxels.occupancy[1][1]).toBe(1)
		local column = { 1, 1, 0.5, 0 }
		for iy, expected in column do
			expect(math.abs(voxels.occupancy[2][iy][1] - expected) < 1e-9).toBe(true)
		end
		expect(voxels.materials[1][1][1]).toBe(Enum.Material.Rock)
		expect(voxels.materials[1][2][1]).toBe(Enum.Material.Grass)
		expect(voxels.materials[1][3][1]).toBe(Enum.Material.Grass)
		expect(voxels.materials[1][4][1]).toBe(Enum.Material.Air)
		expect(depths[2]).toBe(8)
		expect(depths[10]).toBe(0)
	end)

	it("samples height at the centre of each voxel column", function()
		local TerrainField = setup()
		local sampled = {}
		TerrainField.fill({ min = Vector3.new(-8, 0, 4), max = Vector3.new(0, 4, 12) }, function(x, z)
			table.insert(sampled, string.format("%g,%g", x, z))
			return 0
		end, grass)
		table.sort(sampled)
		expect(table.concat(sampled, " ")).toBe("-2,10 -2,6 -6,10 -6,6")
	end)

	it("adds water only where the voxel is not already solid", function()
		local TerrainField = setup()
		local chunk = { min = Vector3.new(0, 0, 0), max = Vector3.new(4, 20, 4) }
		local voxels = TerrainField.fill(chunk, function()
			return 6
		end, grass, 14)
		local expected = { 0, 1, 1, 0.5, 0 }
		for iy, value in expected do
			expect(math.abs(voxels.liquid[1][iy][1] - value) < 1e-9).toBe(true)
		end
		local dry = TerrainField.fill(chunk, function()
			return 6
		end, grass)
		for iy = 1, 5 do
			expect(dry.liquid[1][iy][1]).toBe(0)
		end
	end)
end)
