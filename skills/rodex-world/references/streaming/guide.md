# Streaming-aware layout and world budgets

Use this topic to structure a world so instance streaming, level of detail and instancing work for it, and to set and measure part, mesh and collision budgets. Script patterns that tolerate streamed-out instances belong to engineering's [instance streaming](../../../rodex-engineering/references/performance.md#instance-streaming) section; profiling verdicts belong to QA's [performance guide](../../../rodex-qa/references/performance/guide.md).

Labels: (Docs) Creator Docs, verified 2026-12-13; (Unverified) technique or estimate not confirmed in Studio for this guide.

## Decide the structure

| Content | Streaming setup | Why |
| --- | --- | --- |
| Static scenery: buildings, rocks, trees, rails | Default Nonatomic models, grouped by physical closeness; `LevelOfDetail = SLIM` on static ones | Streams in and out with distance; SLIM keeps distant models visible |
| A group a client script reads as a whole (door with its frame and prompt, a puzzle) | `ModelStreamingMode = Atomic` | Initial descendants arrive together, so the script waits for the model only |
| Something every client script must always reach (very rare) | `Persistent` | Never streams out and always uses memory; Roblox reserves it for very rare cases |
| Per-player always-present content (a player's plot) | `PersistentPerPlayer` with `Model:AddPersistentPlayer()` | Persistent for those players, Atomic for everyone else |
| Moving platforms, vehicles, physics props | Few parts per assembly | Assemblies stream in as complete units; big moving ones spike network and CPU |
| Regions players travel between often (home and hub), distant scoped targets | An extra replication focus, sparingly | Each focus adds server streaming work |
| Container model holding many unrelated props or NPCs | Decompose it | Container models reduce streaming efficiency and suit level of detail poorly |

## Engine facts

- Streaming applies only to descendants of `Workspace`; an atomic model under `ReplicatedStorage` gets no atomic guarantee. (Docs)
- `Workspace.StreamingEnabled` is enabled by default for new places and cannot be set in a script. The streaming properties are non-scriptable and set on `Workspace` in Studio. (Docs)
- Roblox recommends `StreamingMinRadius` at its default of 64, `StreamingTargetRadius` at its default of 1024, `ModelStreamingBehavior = Improved`, `StreamOutBehavior = Opportunistic` and `StreamingIntegrityMode = PauseOutsideLoadedArea`. Keep the target radius larger than the minimum radius so a buffer exists. (Docs)
- Regions inside `StreamingMinRadius` never stream out; the engine may keep content beyond the target radius while memory allows. (Docs)
- With `ModelStreamingBehavior = Improved`, a model with parts streams in when one of its parts is eligible and streams out with its last part; a model with no parts replicates soon after join and never streams out unless it is under a part. (Docs)
- An anchored assembly streams in only its parts inside the radius; an unanchored one streams in whole, with its constraints and attachments. (Docs)
- Set `ModelStreamingMode` in Studio or in server `Script`s, never in `LocalScript`s, which can cause undefined behavior. (Docs)
- Atomic guarantees apply only to initial replication; instances added later to an atomic model stream normally. Nesting a persistent model inside an atomic one makes the atomic one behave as persistent. (Docs)
- Client physics, including server-authority prediction, runs only in streamed areas, even for persistent instances. (Docs)
- Predictive streaming (`PredictiveStreamingMode = Enabled`) pre-fetches likely respawn points and areas a player just teleported away from. (Docs)
- With a small streaming radius, terrain thinner than 16 voxels can disappear on the client. (Docs)

## Level of detail

- `Model.LevelOfDetail = SLIM` renders a composite of the model's parts at lower resolutions with distance; `StreamingMesh` renders a coarse, untextured imposter. Neither supports physics, collision or raycasting. (Docs)
- Use SLIM on models of static meshes and parts; models changed at runtime or animated are not supported. Group spatially and logically related parts, and keep each model's extent under about 64 cubic studs so the whole model tends to stream in together; split very large models. (Docs)
- `Workspace.EnableSLIMAvatars` renders R15 avatars outside the streamed area as animated stand-ins; R6 avatars, NPCs and custom proportions are excluded. (Docs)
- Gameplay that must work at range (sniping, distant targets) cannot rely on LOD geometry for hits; add a replication focus or design the range around the radius. (Unverified)

## Draw calls, meshes and collision

| Lever | Rule | Action |
| --- | --- | --- |
| Instancing | Meshes with the same `MeshContent` draw in one call when their `SurfaceAppearance`, or else `TextureContent`, matches, and materials match when neither exists. Importing a whole scene at once can give identical meshes separate IDs. (Docs) | Upload each mesh once and duplicate it in Studio; reuse packages for kits. Audit repeated names with different `MeshId`s. (Docs) |
| Object density | Dense clusters cost more draw calls; decals, textures and particles batch poorly. (Docs) | Spread detail by focal hierarchy, not evenly. Watch frame time while looking at the busiest view. |
| `MeshPart.RenderFidelity` | Default `Automatic`: highest under 250 studs, medium at 250–500, lowest beyond 500. `Precise` on too many meshes is a common problem. (Docs) | Keep Automatic or Performance on scenery. |
| `CollisionFidelity` | Box < Hull < Default < PreciseConvexDecomposition in cost; Default and Precise use far more memory. (Docs) | Box for small or non-interactive, Hull for convex shapes, invisible proxy parts for large complex meshes. Filter Explorer by `CollisionFidelity=PreciseConvexDecomposition` to find the expensive ones. (Docs) |
| Transparency | Overlapping partly transparent objects overdraw. (Docs) | Avoid layered glass, foliage cards and particles in one view. |
| Model size | Too many parts in one `Model` can force more rebuilds. (Docs) | Split large models into modules that match streaming groups. |

## Budgets and what to measure

Roblox publishes no universal part or triangle budget for a whole map; set one per project from the lowest target device. (Unverified)

1. Pick the low-end device and quality level the game must support, and a representative heavy view (spawn, hub, busiest combat area).
2. Build one finished representative area. Measure it: client frame time and draw calls in Render Stats (Shift+F2 in the client), memory by category in the Developer Console (F9, including `PhysicsParts`), and the MicroProfiler render scopes. (Docs)
3. Turn on the Network Stats overlay (Shift+F3 in a live game, Shift+Ctrl+F3 or Shift+⌘+F3 in Studio playtests) and press Shift+1 until the Streaming panel shows loaded regions. Walk the critical path and note pauses and pop-in. (Docs)
4. Divide the measured headroom across areas. Record per-area estimates of parts, unique meshes, lights and emitters in the blueprint, and compare each area with its share; totals hide one overloaded room.
5. Re-measure after each large dressing pass. Counts are a planning tool, not proof of cost.

Sources: [Instance streaming](https://create.roblox.com/docs/workspace/streaming), [Streaming techniques](https://create.roblox.com/docs/workspace/streaming/techniques), [SLIM](https://create.roblox.com/docs/workspace/streaming/slim), [Model](https://create.roblox.com/docs/reference/engine/classes/Model), [Workspace](https://create.roblox.com/docs/reference/engine/classes/Workspace), [MeshPart](https://create.roblox.com/docs/reference/engine/classes/MeshPart), [Collisions](https://create.roblox.com/docs/workspace/collisions), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Custom terrain materials](https://create.roblox.com/docs/parts/custom-terrain-materials).
