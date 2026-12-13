# Performance engineering

Use this topic to design or fix a system for frame time, memory, load time or server cost: streaming, replication, leaks, physics, rendering, Luau execution, asset loading and adaptive quality. Measurement belongs to QA: take a baseline with the [profiling procedure](../../rodex-qa/references/performance/guide.md), change one bottleneck, then rerun the same capture. A pattern on this page is a candidate fix, not proof that it helps your game.

Evidence labels: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` a reasoned starting value or practice, tune and measure it before relying on it. Budgets are project-set targets, never Roblox guarantees.

## Budgets per system

Divide the frame before building. Roblox documents 16.67 ms per frame at 60 FPS and 33.33 ms at 30 FPS (Docs); the [budget sheet](../../rodex-qa/references/performance/guide.md#budget-sheet-and-acceptance) sets the whole-frame and memory targets. Give each system a share and an owner, then reject features that exceed it on the baseline device.

| System | Starting budget on the baseline phone (Unverified) | Scale with |
| --- | --- | --- |
| Gameplay scripts per frame, client | 3 ms in Script Profiler | Event-driven updates, time-sliced batches |
| Active particles on screen | 500 | `QualityGovernor` tier |
| Shadow-casting dynamic lights | 2 | Tier; disable `Shadows` first |
| Server-to-client snapshots | 10–20 Hz per moving entity group | Distance and relevance |
| Pooled projectiles or VFX parts | 64 per pool | Pool `capacity` |

## Instance streaming

Streaming is the main lever for client memory and join time on large maps (Docs). This section owns client code under streaming; model structure, level of detail and world budgets live in world's [streaming-aware layout](../../rodex-world/references/streaming/guide.md). `StreamingEnabled` is on by default for new places and cannot be set from a script (Docs). The streaming properties are non-scriptable Workspace settings (Docs):

| Property | Recommendation (Docs) | Effect |
| --- | --- | --- |
| `StreamingMinRadius` | Keep the default of `64` | Highest-priority radius; raising it costs memory and server bandwidth |
| `StreamingTargetRadius` | Keep the default of `1024`, larger than the minimum | Maximum stream-in distance; the gap to the minimum is a buffer against network pauses |
| `StreamOutBehavior` | `Opportunistic` | Removes content beyond the target radius without waiting for memory pressure |
| `ModelStreamingBehavior` | `Improved` | A model with parts streams in only when one of its parts is eligible |
| `StreamingIntegrityMode` | `PauseOutsideLoadedArea` | Pauses a player who reaches content that has not streamed in |

Choose a model's streaming mode by what client code needs:

| Mode | Contract | Use for |
| --- | --- | --- |
| Nonatomic (default) | Parts stream in and out individually | Scenery, most props |
| Atomic | All initial descendants arrive together; wait only for the model. Atomicity guarantees apply only during initial replication (Docs) | Doors, machines and rigs that client code reads as a whole |
| Persistent | Sent after join, before `PersistentLoaded`, and never streamed out (Docs). Persistent models are not intended to circumvent streaming (Docs) | A few parts client scripts must always reach |
| PersistentPerPlayer | Persistent for players added with `AddPersistentPlayer`, Atomic for others (Docs) | A player's own plot or base |

Client code under streaming (each is a failure case to test):

- A part can be missing at join and can disappear later. Use `WaitForChild` with a timeout when progress needs the instance, and keep authority on the server.
- When an instance streams out, it is parented to `nil` rather than destroyed, and local-only property changes can be lost (Docs). Do not treat removal as death; re-apply client cosmetics on stream-in.
- `ChildAdded` and CollectionService signals also fire on stream in/out, indistinguishable from real spawns/removals (Docs). Track gameplay lifetime with a server-owned ID or attribute.
- After stream-out, property reads return the last replicated value which can be arbitrarily stale (Docs). Do distance checks on the server.
- `GetChildren`, `GetDescendants`, raycasts and bounds on the client cover only streamed-in content (Docs). Enumerate complete sets on the server.
- `Touched`, prompts, drag and click detectors do not operate for players whose client lacks the part, and a sound parented to a part stops when the part streams out (Docs).
- Instances created or cloned by client scripts are exempted from streaming out unless they are parented under a server-created instance (Docs). Parent client-made effects and pools to client-made containers.
- A loading screen that waits for a map part can hang forever: no character means no replication focus (Docs). Signal readiness from the character's surroundings instead.

Server-side tools:

- Before moving a player far, call `Player:RequestStreamAroundAsync(position, timeout)`. The effect of this call will be temporary and there are no guarantees of what will be streamed in (Docs). Pass a timeout so a slow client cannot hold the teleport forever.
- `AddReplicationFocus` keeps an area loaded until removed, but each extra focus adds server streaming work; nine moving foci can cost about as much as ten players (Docs). Use few and remove them.
- Physical assemblies stream in as complete units with their constraints and attachments, so a moving assembly with many instances can cause network and CPU spikes (Docs). Keep moving assemblies lean.

## Replication cost

Every replicated change costs server send time and client receive time (`ProcessPackets` in the MicroProfiler) (Docs).

- Replicate state when it changes, not every frame, and send only what changed: the purchased item, not the whole inventory (Docs).
- Do not tween replicated objects on the server. With server-side TweenService the tweened property is replicated to each client every frame (Docs). Publish the target and end time; clients tween locally.
- Let the server decide outcomes and let clients build effects locally from a small confirmed message (Docs). See [networking](networking/guide.md) for delivery, ordering, rate and payload limits.
- For many moving entities, send one batched snapshot per tick for a group instead of one remote per entity, at a fixed rate with client interpolation (Unverified). Use an unreliable remote only for replaceable snapshots that carry a sequence number.
- Buffers are encoded and compressed in transit, so local byte counts do not prove a payload fits a size limit (Docs). Measure in Studio's Output, which reports oversized unreliable payloads.
- Creating or destroying large instance trees at runtime is network-heavy; load maps in chunks and strip Animation Editor metadata from cloned rigs (Docs).
- Avoid property churn on replicated instances. A value that changes every frame on the server, such as a progress bar, belongs in an end timestamp or a client-side calculation (Unverified).

## Memory and leaks

Watch for `LuaHeap` or `InstanceCount` that keeps growing across repeated rounds (Docs); the [leak check](../../rodex-qa/references/performance/guide.md#leak-check) gives the procedure.

- The engine never collects a connected callback or anything it references until the connection ends (Docs). Own every connection with [Cleanup](../../../roblox/src/shared/Cleanup.luau) and release it on teardown, respawn and leave.
- Player and character objects are not destroyed automatically when a player leaves (Docs). Enable `Workspace.PlayerCharacterDestroyBehavior`, or defer `Destroy` on `CharacterRemoving` and `PlayerRemoving`.
- Clear every table keyed by `Player` or character in `PlayerRemoving`; a forgotten entry leaks and makes every loop over the table slower (Docs).
- Dispose with `Destroy`, which disconnects connections and locks `Parent` (Docs). Use `Parent = nil` only for an object you will reuse. `Debris` has a cap; see the [VFX performance budget](../../rodex-art/references/production/vfx-recipes.md#performance-budget).
- Pool objects that spawn and despawn often, such as projectiles, hit sparks and respawning NPCs; the docs recommend pooling NPC models with frequent respawning (Docs). Use [ObjectPool](../../../roblox/src/shared/ObjectPool.luau): it caps live instances, prewarms, resets on release and ignores a second release.

Pool parking choice:

| Park idle items | Cost | Use when |
| --- | --- | --- |
| In a container outside Workspace (`ObjectPool` default) | One parent change per use; idle items are not rendered, simulated, touched or queried | Client-side effects and projectiles |
| At a far `parkAt` CFrame inside a Workspace folder | No parent change; idle items stay in Workspace structures, and server-owned ones still replicate every move | Measured reparenting cost in a hot path. Anchor parked parts and turn off `CanCollide`, `CanTouch` and `CanQuery` (Unverified) |

Do not pool server-created instances by reparenting them to ServerStorage: each acquire then re-replicates the instance to every client (Unverified). Prefer client-side presentation so the server pools nothing visual.

## Physics

- Anchor parts that do not need simulation (Docs). A sleeping assembly is not simulated (Docs), so avoid jitter forces that keep resting assemblies awake (Unverified).
- For decoration, set `CanCollide`, `CanTouch` and `CanQuery` to false; `CanQuery` only takes effect when `CanCollide` is off (Docs).
- Mesh collision: `Box` has the lowest memory overhead and `PreciseConvexDecomposition` costs the most (Docs). Use Box for small or non-interactive props, Hull for simple shapes and invisible part proxies for large complex meshes.
- Keep adaptive timestepping. Physics steps at either 60 Hz, 120 Hz, or 240 Hz by mechanism complexity, while fixed mode steps everything at 240 Hz (Docs).
- Reduce constraints, joints and self-collision in mechanisms such as ragdolls (Docs).
- Humanoids are expensive: disable unused states, use `AnimationController` for static NPCs and play NPC animations on the client (Docs). Ownership trade-offs are in [physics](physics.md).

## Rendering

The client renders; the server does not (Docs). Reduce draw calls first, then triangles, shadows and overdraw.

- Identical meshes instance into one draw call when they share `MeshContent` and texture or `SurfaceAppearance` (Docs). Upload a mesh once and duplicate it; do not import whole scenes that duplicate mesh IDs.
- Prefer one uploaded MeshPart duplicated across a scene over many separately made unions (Unverified: the docs describe instancing for shared MeshParts and do not compare unions).
- Decals, textures and particles batch poorly; property changes on `ParticleEmitter` can hurt performance dramatically (Docs). Do not animate emitter properties every frame.
- `RenderFidelity` defaults to Automatic, which lowers mesh detail at 250 and 500 studs from the camera (Docs). Avoid `Precise` on many meshes.
- Shadows switch off entirely at graphics quality levels below 4 (Docs). Disable `Shadows` on lights that do not need them. `CastShadow` is not designed for performance and Roblox recommends leaving it on in most situations, because turning it off can leave shadow artifacts (Docs); turn it off on small, distant or moving parts only where a capture shows shadow cost, as in world's [lighting cost table](../../rodex-world/references/environment/guide.md#what-lighting-costs). Use fewer lights with limited range.
- Keep transparency at 0 or 1 where possible; layered partial transparency overdraws (Docs). Particle size costs fill-rate (Docs).
- Texture memory follows pixel count: a 1024×1024 texture uses four times a 512×512 one; most images need at most 512×512, minor ones under 256×256 (Docs).
- Particles: one emitter creates up to 400 particles per second, 100 on mobile (Docs). A steady stream holds about `Rate × average Lifetime` particles, so halve either to halve the count. Prefer `Emit` bursts with short lifetimes; scale them with `VFXKit.play(..., { density = tier })`.
- `Highlight` count and particle quality levels limit what effects can show; see the [VFX performance budget](../../rodex-art/references/production/vfx-recipes.md#performance-budget).
- For distant static models, `Model.LevelOfDetail` set to SLIM renders lightweight stand-ins under streaming (Docs).

## Luau execution

- Run per-frame code only where it must run every frame, and spread long work across frames with `task.wait()` (Docs). Code that takes 100 ms every frame caps the game at 10 FPS (Docs).
- One `Heartbeat` connection per plant, pickup or NPC does not scale. Use one scheduler that updates objects in time buckets at 2–10 Hz, or derive state from timestamps and touch models only at stage changes (Field note). Stagger AI decisions with a random phase offset per NPC ([starting values](npc/guide.md#navigation-limits-and-starting-values)).
- Do not allocate in hot paths: reuse tables, avoid closures and string building per frame, and keep per-entity state in arrays (Unverified). Size arrays with `table.create(count)`, which preallocates the array portion (Docs).
- Store compact binary data in a `buffer`. Sending one through an API delivers a copy, and one buffer cannot be shared across Actors (Docs).
- `--!native` compiles scripts to machine code only on servers and Android clients (Docs). It costs compile time and memory and has a total size limit, so mark only measured numeric hot paths, or single functions with `@native` (Docs). Annotate `Vector3` parameters (Docs). Confirm `<native>` in Script Profiler.
- Parallel Luau needs scripts under several `Actor` instances; scripts in one actor run sequentially (Docs). `require` is not allowed in a parallel phase, and most instance writes need `task.synchronize()` first (Docs). Split by logical unit, such as one actor per NPC group, and check each member's thread safety. See the [platform map](../../rodex-research/references/current-platform.md#npcs-streaming-and-performance).

## Asset loading

- Before play, the client receives ReplicatedFirst, ReplicatedStorage, the initial Workspace and preloaded assets (Docs). Keep ReplicatedFirst to the loading screen and move content clients do not need yet to ServerStorage.
- Only preload essential assets, not the entire Workspace (Docs): loading-screen images, important menu images and the starting area. Request them in the order the player sees them and let play start before the rest (Unverified).
- `PreloadAsync` yields until the listed assets finish and skips `SurfaceAppearance` (Docs). Do not build progress bars on `RequestQueueSize` (Docs). Offer a skip button for long loads (Docs).
- Reuse assets: a duplicate upload with a new ID loads the same content twice (Docs).

## Adaptive quality

Roblox already scales rendering to each device's graphics quality level, and the docs advise against changing effects from `UserGameSettings.SavedQualityLevel` (Docs). Scale only content your game owns: particle density, light count, effect caps, decorative animation and client update rates.

- Choose the tier from measured frame time, not from the platform. Touch input, a console or a desktop does not reveal headroom, and a desktop at a 60 FPS cap hides how close it is to the budget (Docs).
- [QualityGovernor](../../../roblox/src/shared/QualityGovernor.luau) turns frame-time samples into a tier. It downgrades after two consecutive bad windows, upgrades after ten clean windows at the target, doubles the wait after an upgrade that fails, ignores pauses longer than `maxSample`, and honours a player's settings ceiling.
- Treat a ceiling chosen in settings as final, and keep accessibility options such as reduced flash separate from performance tiers.

```lua
local governor = QualityGovernor.new({ tiers = 3, targetFrameTime = 1 / 60 })
governor:bind(RunService.Heartbeat)
VFXKit.play(recipe, cframe, effects, {
	density = governor:pick({ 0.3, 0.6, 1 }),
	lights = governor:tier() > 1,
})
```

Acceptance: on the baseline device the tier settles within 10 s of a heavy scene and does not change more than once per minute in a steady scene (Unverified).

Sources: [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Design for performance](https://create.roblox.com/docs/performance-optimization/design), [Instance streaming](https://create.roblox.com/docs/workspace/streaming), [Streaming techniques](https://create.roblox.com/docs/workspace/streaming/techniques), [Player:RequestStreamAroundAsync](https://create.roblox.com/docs/reference/engine/classes/Player#RequestStreamAroundAsync), [Collisions](https://create.roblox.com/docs/workspace/collisions), [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart), [MeshPart](https://create.roblox.com/docs/reference/engine/classes/MeshPart), [Particle emitters](https://create.roblox.com/docs/effects/particle-emitters), [Native code generation](https://create.roblox.com/docs/luau/native-code-gen), [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading), [table](https://create.roblox.com/docs/reference/engine/libraries/table), [buffer](https://create.roblox.com/docs/reference/engine/libraries/buffer), [ContentProvider](https://create.roblox.com/docs/reference/engine/classes/ContentProvider), [Instance:Destroy](https://create.roblox.com/docs/reference/engine/classes/Instance#Destroy), [Sleep system](https://create.roblox.com/docs/physics/sleep-system).
