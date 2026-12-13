# Terrain

Use this topic to sculpt, paint, generate or audit `Workspace.Terrain`. Terrain is a world asset: preserve existing voxels, back up the region before a scripted write and record what you changed. Global sky, atmosphere and lighting style live in the [environment baseline](../environment/guide.md); props placed on terrain live in [procedural placement](../procedural/guide.md).

Labels: (Docs) Creator Docs, verified 2026-12-13; (Unverified) technique or estimate not confirmed in Studio for this guide.

## Choose the method

| Need | Use | Why |
| --- | --- | --- |
| Hand-shaped hero area, cliffs, paths | Terrain Editor brushes: Draw, Sculpt, Smooth, Flatten, Paint | Fast visual iteration; inspect from the player camera as you go |
| Large believable base landscape once | Editor **Generate** or **Import** a heightmap and colormap | No code; then refine the playable area by hand |
| Repeatable or seeded landscape, per-round maps | Server script: noise height field → `WriteVoxelChannels` in chunks | Same seed rebuilds the same land; chunking avoids a server hitch |
| Simple solid shapes (pads, tunnels, berms, lakes) | `FillBlock`, `FillBall`, `FillCylinder`, `FillWedge`, `FillRegion` | One call per shape; existing terrain inside is overwritten |
| Recolor or swap one material across an area | `ReplaceMaterial` (default materials) or `SetMaterialColor` (place-wide) | No voxel arrays needed |
| One area with its own look (red cliff, dark grass) | Custom terrain material slot + `WriteVoxelChannels` with `SolidMaterialIndex` | Default colors and overrides change every use of a material |
| Read terrain for validation or placement | `ReadVoxels` / `ReadVoxelChannels`, or a downward raycast | Check surface height, material and water before placing props |

## Voxel API facts

- Terrain is a grid of 4×4×4-stud voxels; each holds a material and an occupancy from 0 to 1, and occupancy is what lets neighbouring voxels morph into smooth shapes. (Docs)
- For `FillRegion`, `ReplaceMaterial`, `ReadVoxels`, `WriteVoxels` and the channel methods, the `resolution` argument must be 4 and the region must be aligned to the voxel grid; call `Region3:ExpandToGrid(4)` first. (Docs)
- `ReadVoxels`, `WriteVoxels`, `ReadVoxelChannels` and `WriteVoxelChannels` reject a region larger than 4,194,304 voxels, and voxel arrays must match the region size exactly. Split large areas into columns. (Docs)
- `FillBlock`, `FillBall` and `FillRegion` write full occupancy, and existing terrain inside the volume is overwritten. Use voxel arrays when you need partial occupancy or want to keep what is there. (Docs)
- The editable terrain region spans -32000 to 32000 cells on each axis, about ±128,000 studs. Stay far inside it; parts lose precision long before that distance. (Docs)
- `TerrainRegion` copies made with `CopyRegion` do not replicate between server and client. Write terrain on the server when every client must see it. (Docs)

## Materials

| Goal | Tool | Scope and catch |
| --- | --- | --- |
| Tint a default material everywhere | `Terrain:SetMaterialColor(material, color)` | `Terrain.MaterialColors` cannot be edited by scripts; the setter can. Custom slots are not affected. (Docs) |
| Replace a material's textures everywhere, parts and terrain | `MaterialVariant` in `MaterialService` set as an override; scripts use `MaterialService:SetBaseMaterialOverride` | A `MaterialVariant` only works as a descendant of `MaterialService`. An override applies to every use of the base material in the place, terrain included. (Docs) |
| Several looks of one base material in one place | Custom terrain material slots (`SetMaterialSlot`, slots 23 to 63) | Write the slot through `SolidMaterialIndex`; `ReadVoxels` and the `SolidMaterial` channel report every custom material as Grass. (Docs) |
| Swap one material for another in a region | `ReplaceMaterial(region, 4, from, to)` | Replaces only default materials and leaves custom slots alone. (Docs) |
| Change the built-in material pack | `MaterialService.Use2022Materials` | Affects every built-in material in the place; review all areas after a change. (Docs) |

Custom slots: slot 0 is Air and slot 1 is Water and neither can change; slots 2 to 22 hold the default materials; writing a slot index that was never set throws an error; freeing a slot with `ResetMaterialSlot` turns terrain that still uses it bright purple. Calling `SetMaterialSlot` on slots 2 to 22 restyles that default material everywhere, so give one area its own look with a free slot instead. Scripts can use slots in any place; the Terrain Editor shows custom materials only after **Expanded Terrain** is enabled on `Workspace`. (Docs)

Expanded Terrain is off by default, is enabled per place and needs the place to reopen. Besides custom materials it reduces terrain's contribution to place file size and improves terrain streaming and load times. Enabling it is a place-wide change: record it and ask the owner first. (Docs)

## Water and grass

| Property | Range and default | Notes |
| --- | --- | --- |
| `WaterWaveSize` | Maximum wave height in studs, constrained to 0–1 | 0 for still pools and indoor water (Docs) |
| `WaterWaveSpeed` | Wave cycles per minute, constrained to 0–100 | (Docs) |
| `WaterTransparency` | 0 opaque to 1 clear; default 0.3 | Lower it where the water hides a hazard or a drop (Docs) |
| `WaterReflectance` | 0 to 1; default 1 | (Docs) |
| `WaterColor` | Tint; default dark teal | Some water properties show only while playtesting unless Editor Quality Level is at its highest. (Docs) |
| `Decoration` | Animated grass on the Grass material | Grass speed drops when a player turns on Reduce Motion (Docs) |
| `GrassLength` | 0.1 to 1 | Needs `Decoration` on (Docs) |

Wind direction and strength for grass and clouds come from global wind; treat it as part of the [environment baseline](../environment/guide.md).

## Generate terrain from noise

`math.noise` returns 0 when x, y and z are all integers, repeats every 256 units on each axis and usually stays between about -0.9 and 0.9, though it can leave -1 to 1. Multiply world coordinates by a fractional frequency, add a seeded fractional offset and clamp when the range matters. (Docs)

1. Fix the seed and record it with the map. One `Random.new(seed)` per purpose; see [seeded generation](../../../rodex-engineering/references/rounds-and-generation.md#seeded-generation).
2. Build a height function: a few octaves of `math.noise`, each at double the frequency and half the amplitude of the last, normalized and scaled to the height range. Add a low-frequency mask for continents or valleys if the map needs them. (Unverified)
3. Shape gameplay first: flatten spawn pads, arenas and building lots by blending the height toward a target inside a radius with a smooth falloff; carve route corridors the same way so slopes stay walkable. (Unverified)
4. Convert each 4-stud column to voxels: full occupancy below the surface, the fractional remainder in the surface voxel, air above. The fractional surface voxel is what makes the slope smooth instead of stepped. (Unverified)
5. Choose materials from height, depth below the surface and slope (sand near water, rock on steep or deep voxels, grass on top). Keep the palette small and readable from the player camera.
6. Write column by column on the server and yield between columns. Clear or back up the area first if you are replacing existing terrain.
7. Validate: sample spawn and route points, check slope against the character's `MaxSlopeAngle`, and run the [acceptance checks](../world-building/references/acceptance.md).

[`TerrainField`](../../../../roblox/src/shared/TerrainField.luau) does steps 4 and 6's bookkeeping as tested pure Luau: `align` snaps an area to the voxel grid, `chunks` splits it into columns below the documented voxel limit, and `fill` returns `materials`, `occupancy` and `liquid` arrays for one column from your height and material functions. Its specs cover alignment, exact coverage, the surface fraction and water placement; they do not prove how the engine meshes the result.

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TerrainField = require(ReplicatedStorage.Shared.TerrainField)

local SEED = 20261213
local AREA_MIN = Vector3.new(-512, -64, -512)
local AREA_MAX = Vector3.new(512, 128, 512)
local COLUMN_VOXELS = 32
local WATER_LEVEL = 4
local OCTAVES = 4
local BASE_FREQUENCY = 1 / 256
local AMPLITUDE = 72

local terrain = Workspace.Terrain
local rng = Random.new(SEED)
local offsetX = rng:NextNumber(0, 256)
local offsetZ = rng:NextNumber(0, 256)

local function heightAt(x: number, z: number): number
	local total, range, frequency, amplitude = 0, 0, BASE_FREQUENCY, 1
	for _ = 1, OCTAVES do
		total += math.noise(x * frequency + offsetX, z * frequency + offsetZ) * amplitude
		range += amplitude
		frequency *= 2
		amplitude *= 0.5
	end
	return math.clamp(total / range, -1, 1) * AMPLITUDE
end

local function materialAt(_x: number, y: number, _z: number, depth: number): Enum.Material
	if y < WATER_LEVEL + 3 then
		return Enum.Material.Sand
	elseif depth > 8 then
		return Enum.Material.Rock
	end
	return Enum.Material.Grass
end

for _, chunk in TerrainField.chunks(AREA_MIN, AREA_MAX, COLUMN_VOXELS) do
	local voxels = TerrainField.fill(chunk, heightAt, materialAt, WATER_LEVEL)
	terrain:WriteVoxelChannels(Region3.new(chunk.min, chunk.max), 4, {
		SolidMaterial = voxels.materials,
		SolidOccupancy = voxels.occupancy,
		LiquidOccupancy = voxels.liquid,
	})
	task.wait()
end
```

This generator was not run in Studio (Unverified). Before relying on it, check the shoreline where solid and liquid share a voxel, the seams between columns, and the server frame time during generation in the MicroProfiler. Tune `COLUMN_VOXELS` from that measurement, not from this value.

## Performance

- Yield between voxel writes and measure the server frame time during generation; a single huge write blocks the server for its whole duration. (Unverified)
- With streaming and a small streaming radius, thin terrain features under 16 voxels thick can disappear on the client. Thicken them. With Expanded Terrain, thinning terrain below 16 voxels saves little or no memory, so do not thin terrain as a memory optimization. (Docs)
- Occlusion culling also applies to terrain hidden behind other objects, so solid ridges and buildings can reduce what draws behind them. (Docs)
- Partly transparent objects placed near each other make the engine draw the same pixels several times (Docs). Terrain water adds such a layer, so avoid stacking water, glass and particles in one view (Unverified).
- Pathfinding can weight terrain materials with a `Costs` table, so material choice can steer NPC routes as well as looks. (Docs)

## Common mistakes

- Feeding integer coordinates to `math.noise` and getting flat land.
- Calling one giant `WriteVoxels` for the whole map instead of yielding columns.
- Using `SetMaterialColor` or an override to color one area, which recolors every use of that material.
- Painting custom slots, then reading them back with `ReadVoxels` and seeing only Grass.
- Leaving playable slopes steeper than the character's `MaxSlopeAngle`, or thin ledges that vanish under streaming.

Sources: [Terrain](https://create.roblox.com/docs/parts/terrain), [Terrain class](https://create.roblox.com/docs/reference/engine/classes/Terrain), [Custom terrain materials](https://create.roblox.com/docs/parts/custom-terrain-materials), [Materials](https://create.roblox.com/docs/parts/materials), [MaterialService](https://create.roblox.com/docs/reference/engine/classes/MaterialService), [MaterialVariant](https://create.roblox.com/docs/reference/engine/classes/MaterialVariant), [math library](https://create.roblox.com/docs/reference/engine/libraries/math), [Terrain Editor](https://create.roblox.com/docs/studio/terrain-editor), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Pathfinding](https://create.roblox.com/docs/characters/pathfinding).
