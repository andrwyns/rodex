--!strict

export type Chunk = { min: Vector3, max: Vector3 }

export type HeightAt = (x: number, z: number) -> number

export type MaterialAt = (x: number, y: number, z: number, depth: number) -> EnumItem

export type Voxels = {
	size: Vector3,
	materials: { { { EnumItem } } },
	occupancy: { { { number } } },
	liquid: { { { number } } },
}

local TerrainField = {}

TerrainField.VOXEL = 4
TerrainField.MAX_VOXELS = 4194304

local VOXEL = TerrainField.VOXEL

local function snapDown(value: number): number
	return math.floor(value / VOXEL) * VOXEL
end

local function snapUp(value: number): number
	return math.ceil(value / VOXEL) * VOXEL
end

function TerrainField.align(min: Vector3, max: Vector3): Chunk
	return {
		min = Vector3.new(
			snapDown(math.min(min.X, max.X)),
			snapDown(math.min(min.Y, max.Y)),
			snapDown(math.min(min.Z, max.Z))
		),
		max = Vector3.new(
			snapUp(math.max(min.X, max.X)),
			snapUp(math.max(min.Y, max.Y)),
			snapUp(math.max(min.Z, max.Z))
		),
	}
end

function TerrainField.voxelCount(chunk: Chunk): number
	local size = (chunk.max - chunk.min) / VOXEL
	return math.round(size.X) * math.round(size.Y) * math.round(size.Z)
end

function TerrainField.chunks(min: Vector3, max: Vector3, columnVoxels: number): { Chunk }
	assert(columnVoxels >= 1 and columnVoxels % 1 == 0, "columnVoxels must be a whole number of voxels")
	local area = TerrainField.align(min, max)
	local height = math.round((area.max.Y - area.min.Y) / VOXEL)
	assert(columnVoxels * columnVoxels * height <= TerrainField.MAX_VOXELS, "chunk would exceed the voxel limit")
	local step = columnVoxels * VOXEL
	local list = {}
	local x = area.min.X
	while x < area.max.X do
		local z = area.min.Z
		local nextX = math.min(x + step, area.max.X)
		while z < area.max.Z do
			local nextZ = math.min(z + step, area.max.Z)
			table.insert(list, {
				min = Vector3.new(x, area.min.Y, z),
				max = Vector3.new(nextX, area.max.Y, nextZ),
			})
			z = nextZ
		end
		x = nextX
	end
	return list
end

function TerrainField.fill(chunk: Chunk, heightAt: HeightAt, materialAt: MaterialAt, waterLevel: number?): Voxels
	assert(TerrainField.voxelCount(chunk) <= TerrainField.MAX_VOXELS, "chunk exceeds the voxel limit")
	local size = (chunk.max - chunk.min) / VOXEL
	local sx, sy, sz = math.round(size.X), math.round(size.Y), math.round(size.Z)
	local air = Enum.Material.Air
	local materials, occupancy, liquid = {}, {}, {}
	for ix = 1, sx do
		local mx, ox, lx = {}, {}, {}
		materials[ix], occupancy[ix], liquid[ix] = mx, ox, lx
		local x = chunk.min.X + (ix - 0.5) * VOXEL
		for iy = 1, sy do
			mx[iy], ox[iy], lx[iy] = {}, {}, {}
		end
		for iz = 1, sz do
			local z = chunk.min.Z + (iz - 0.5) * VOXEL
			local surface = heightAt(x, z)
			for iy = 1, sy do
				local bottom = chunk.min.Y + (iy - 1) * VOXEL
				local solid = math.clamp((surface - bottom) / VOXEL, 0, 1)
				local center = bottom + VOXEL / 2
				ox[iy][iz] = solid
				mx[iy][iz] = if solid > 0 then materialAt(x, center, z, surface - center) else air
				local water = if waterLevel then math.clamp((waterLevel - bottom) / VOXEL, 0, 1) else 0
				lx[iy][iz] = if solid < 1 then water else 0
			end
		end
	end
	return { size = Vector3.new(sx, sy, sz), materials = materials, occupancy = occupancy, liquid = liquid }
end

return TerrainField
