# Procedural environments

Use this topic to scatter props, dress generated terrain or assemble seeded areas, and to validate the result before players see it. Seeded randomness, authored room tiles and round map rotation are engineering's [rounds and generation](../../../rodex-engineering/references/rounds-and-generation.md); this guide covers where things go in the world and how to prove the placement is sound.

Labels: (Docs) Creator Docs, verified 2026-12-13; (Unverified) technique or estimate not confirmed in Studio for this guide.

## Choose the approach

| Need | Approach |
| --- | --- |
| A handful of hero props, landmarks, story clusters | Place by hand. Procedural placement is for volume, not for focal points |
| Hundreds of trees, rocks, grass clumps, debris | Seeded scatter with spacing and exclusion zones ([`ScatterPlanner`](../../../../roblox/src/shared/ScatterPlanner.luau)) |
| Natural clumping (groves, rock fields) | Scatter cluster centres first, then scatter props around each centre with smaller spacing (Unverified) |
| Repeatable levels from rooms or tiles | Engineering's seeded tile assembly, then dress with scatter |
| Landscape | [Terrain](../terrain/guide.md) noise generation, then scatter on the result |
| Per-round variation | Server generates from a seed recorded with the round; clients may rebuild cosmetic detail from the same seed |

## Pipeline

1. **Seed.** Choose and record the seed. Use a separate `Random` object for each purpose so changing tree placement does not move loot or terrain; see [seeded generation](../../../rodex-engineering/references/rounds-and-generation.md#seeded-generation).
2. **Reserve space.** List exclusion zones before placing anything: the critical path corridor, spawns, doors, interaction prompts, landmark views and building lots. These are design data, recorded in the blueprint.
3. **Sample.** Throw random points in the area and reject any that are too close to an accepted point or inside an exclusion; stop after a fixed attempt budget so an over-full area ends instead of looping. A grid hash keeps the spacing test cheap. (Unverified)
4. **Snap and filter.** Raycast down to the ground at each point; reject misses, water and slopes steeper than the prop allows; use the hit position as the base.
5. **Vary safely.** Vary yaw and, within a small range, scale. Keep the same mesh asset across copies so the engine can instance them into one draw call. (Docs, instancing)
6. **Commit in batches on the server.** Clone templates whose pivot sits at the base, `PivotTo` the planned `CFrame`, parent under a world folder and yield every batch.
7. **Validate** with the checks below, then record the seed, counts, rejected counts and validation results.

`ScatterPlanner.plan` implements steps 3 and 4 as tested pure Luau and returns `CFrame`s plus per-reason rejection counts; `ScatterPlanner.check` re-validates any list of points (for example after hand edits) for bounds, spacing and exclusion zones. Its specs cover determinism per seed, spacing, exclusions, the attempt budget, existing props, ground misses and slope rejection. The specs use a simulated `Random`, so the same seed gives different positions in the engine than in the tests.

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ScatterPlanner = require(ReplicatedStorage.Shared.ScatterPlanner)

local SEED = 20261213
local BATCH = 50
local PROBE_HEIGHT = 500

local template = ServerStorage:WaitForChild("Props"):WaitForChild("Pine") :: Model

local probe = RaycastParams.new()
probe.FilterType = Enum.RaycastFilterType.Include
probe.FilterDescendantsInstances = { Workspace.Terrain }

local function ground(x: number, z: number): (Vector3?, Vector3?)
	local result = Workspace:Raycast(Vector3.new(x, PROBE_HEIGHT, z), Vector3.new(0, -2 * PROBE_HEIGHT, 0), probe)
	if result == nil or result.Material == Enum.Material.Water then
		return nil, nil
	end
	return result.Position, result.Normal
end

local plan = ScatterPlanner.plan({
	rng = Random.new(SEED),
	origin = Vector3.new(-400, 0, -400),
	size = Vector2.new(800, 800),
	count = 600,
	spacing = 14,
	exclusions = {
		{ center = Vector3.new(0, 0, 0), radius = 60 },
		{ center = Vector3.new(180, 0, -40), radius = 30 },
	},
	ground = ground,
	maxSlope = 35,
	randomYaw = true,
})

local folder = Instance.new("Folder")
folder.Name = "Scatter_Pines"
folder.Parent = Workspace

for index, cframe in plan.cframes do
	local prop = template:Clone()
	prop:PivotTo(cframe)
	prop.Parent = folder
	if index % BATCH == 0 then
		task.wait()
	end
end
```

This script was not run in Studio (Unverified). Each pine stays its own model, so streaming can load and unload it by distance; grouping randomly ordered batches into one model would defeat that. Give the template Box or Hull collision fidelity and turn off `CanTouch`, and `CanCollide` and `CanQuery` too if players should walk through it ([collision by role](../layout/guide.md#collision-by-role)).

## Validate before players arrive

| Check | Method | Pass |
| --- | --- | --- |
| No floating props | Raycast down from just above each prop's base against the ground | Every prop's base is within a small tolerance of the ground (for example 0.5 studs) |
| No buried props | Compare the base height with the ground hit and the prop's intended sink depth | No prop is sunk deeper than intended |
| Routes clear | `GetPartBoundsInBox` along the critical path corridor with an `OverlapParams` that includes the scatter folder; it tests bounding boxes, so treat hits as candidates and confirm | No colliding prop inside the corridor |
| Spawns and prompts clear | `ScatterPlanner.check` against the exclusion zones, plus an overlap query at each spawn | Zero violations |
| Reachability | Grid breadth-first search over walkable cells for every generated layout; a `PathfindingService` path as the final check from spawn to each goal | Every goal reachable; `Path.Status` is `Success` |
| Determinism | Generate twice with the same seed and compare a hash of positions | Identical |
| Server hitch | MicroProfiler or server frame time during generation | Within the project's frame budget on the server |
| Cost | Count props, unique meshes and collision fidelity per area; measure the heaviest view on the low-end device | Within the area's share of the [world budget](../streaming/guide.md#budgets-and-what-to-measure) |

Spatial queries skip parts with `CanQuery` false, so a scatter folder that turned it off will not show up in overlap checks; validate the plan's positions instead, or validate before switching queries off. (Docs) For path agent sizes and failure handling, use engineering's [NPC guide](../../../rodex-engineering/references/npc/guide.md); `PathfindingService` computes for an agent radius of 2 and height of 5 by default. (Docs)

## Common mistakes

- Scattering before reserving routes, then deleting props by hand and losing determinism.
- Using a different mesh upload per copy, which defeats instancing.
- Parenting hundreds of props in one frame on the server.
- Accepting a layout without a reachability check because the last ten seeds were fine.
- Raycasting against everything, so props stack on each other or land on roofs.

Sources: [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [WorldRoot](https://create.roblox.com/docs/reference/engine/classes/WorldRoot), [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart), [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [Instance streaming](https://create.roblox.com/docs/workspace/streaming).
