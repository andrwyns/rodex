# Module guarantees under test

Full guarantees for the longer rows of [reference implementations](reference-implementations.md). Read the section for the module you are about to use; the index there is enough to choose one.

## Player data

Modules: [PlayerDataStore](../../../roblox/src/server/PlayerDataStore.luau). Missing template fields are filled on load, including fields inside nested record tables; arrays and stored values are never merged. Keep collections such as inventories empty in the template, or the defaults return after a player removes them. Every access goes through `UpdateAsync` with a session lock that expires. A failed load never becomes save-eligible. Retries are bounded with backoff. One idempotent release is shared by `PlayerRemoving` and `BindToClose`. The harness counts autosaves against a standard-store workload. Check the live request budget and experience limits for your game. A stale server cannot overwrite after a takeover.

Not provided: Cross-key transactions, global updates, version rollback, forced lock stealing. Use ProfileStore when you need these.

## Player-to-player trades

Modules: [TradeService](../../../roblox/src/server/TradeService.luau) over Inventory and saved player profiles. A request is a pending invitation that binds only the requester until the recipient calls `acceptRequest`; it expires after `requestTimeout` and then no longer shows in `get` or `activeTrade`, a requester who cancels, is turned down with `cancel` or times out waits `requestCooldown` before asking the same player again, and each player holds at most `maxIncoming` pending requests, so request spam cannot lock anyone into a trade. Accepting one request declines the others. One open trade per player; offers are validated for type, whole counts, a line cap, a tradeable filter and ownership. Any offer change bumps the revision and clears both acceptances, and `accept` must name the current revision. `confirm` waits for a confirm delay after both accept, then re-checks both inventories, computes both results, closes the trade so a confirm arriving while a profile `update` yields fails, and writes both profiles, recording the trade id in a bounded `TradeHistory` on each side. A failure changes neither profile. Leaving or a released profile cancels the trade.

Not provided: Durable two-key atomicity: the profiles still save separately, so a crash between the two saves can leave half a trade. The shared trade id lets an audit find it. Cross-server trades, escrow, trade remotes and UI.

## Analytics events

Modules: [Telemetry](../../../roblox/src/server/Telemetry.luau), `onGranted` on PurchaseService. Economy, onboarding, recurring funnel and custom events with the documented argument order. Rejects non-positive or non-finite amounts, negative ending balances, transaction types on the wrong flow, steps outside 1 to 100, bad field keys and values. Per-server caps on currencies, transaction types, funnels, event names (dropped), SKUs and field combinations (stripped). Request budget of 120 + 20 per player each minute. Repeated steps skipped, at most 10 sessions remembered per funnel. Values naming the player dropped. Each engine call runs in its own thread under `pcall`; counters for every drop and failure. `commit` logs the committed balance after a profile update; `purchases` logs an IAP source only after PurchaseService's durable grant, once.

Not provided: Ingestion: the specs use a fake service. Caps across servers. Journey and progression events. See [instrumentation](../../rodex-design/references/analytics/instrumentation.md).

## Camera and hit feel (client)

Modules: [CameraFeel](../../../roblox/src/shared/CameraFeel.luau), [HitFeedback](../../../roblox/src/shared/HitFeedback.luau). Trauma shake (trauma² × intensity, linear decay, frame-rate independent, hitch-clamped step) with separate per-axis positional and rotational caps. Two render-step bindings: restore at `Camera.Value - 1` and apply at `Camera.Value + 1`, so the camera returns exactly to its base and a camera script reading `Camera.CFrame` never drifts. A camera moved by another script is left alone. Capped FOV kick with a critically damped return, clamped to 1–120. Reduced motion and intensity 0 discard trauma and kicks, also mid-shake. Hit-stop goes through an `onTimeScale` hook and is capped per chain; `trackScaler` restores each track's own speed. `destroy` unbinds and restores. Damage indicator angle, hit marker pop and fade, damage-to-trauma mapping.

Not provided: Engine time scaling, server-side effects, measured device cost, real default-camera interaction. See [Camera and hit feel](../../rodex-art/references/production/camera-and-hit-feel.md).

## Object pooling

Modules: [ObjectPool](../../../roblox/src/shared/ObjectPool.luau). Prewarm and lazy creation up to a `capacity` cap; `acquire` returns `nil` at the cap, otherwise the item and a lease number. Idle items park in a container outside Workspace by default, or at a `parkAt` CFrame in a given container without reparenting. The `reset` hook runs on release; a failing reset destroys the item. A second release is ignored, and `release(item, lease)` ignores a stale lease once the item was handed out again (a release without a lease cannot tell). A foreign instance errors. An item destroyed while in use or idle frees its slot when its `Destroying` handler runs, or at once if it is released or reached by `acquire` first. `destroy` removes idle items and items released later.

Not provided: Per-frame budgets, warm-up spread across frames, server replication strategy (see [performance](performance.md#memory-and-leaks))

## Adaptive quality

Modules: [QualityGovernor](../../../roblox/src/shared/QualityGovernor.luau), `density` and `lights` options of [VFXKit](../../../roblox/src/shared/VFXKit.luau). Frame-time windows become a tier: two bad windows (average above 1.2× target or more than 10% of frames above 1.5×) downgrade, ten clean windows at or below 1.05× target upgrade, a failed upgrade doubles the next wait up to a cap, pauses longer than `maxSample` and invalid samples are ignored, a settings ceiling caps the tier. `bind` samples `Heartbeat`. VFXKit scales bursts and stream rates by `density` and can drop lights.

Not provided: Device detection, server-side scaling, GPU-only measurement

## Seeded prop scattering

Modules: [ScatterPlanner](../../../roblox/src/shared/ScatterPlanner.luau). Same `Random` seed gives the same `CFrame`s. Points stay inside the area, at least `spacing` apart horizontally (including from `existing` props) and outside exclusion discs. Stops after `count × attempts` tries in an over-full area. A `ground` probe snaps the height; misses, slopes over `maxSlope` and zero or NaN normals are rejected and counted by reason. `check` re-validates any point list.

Not provided: Raycasting, cloning or parenting; clustering; engine `Random` sequences (the specs use a simulated one). See [procedural environments](../../rodex-world/references/procedural/guide.md).

## Terrain voxel columns

Modules: [TerrainField](../../../roblox/src/shared/TerrainField.luau). Snaps areas outward to the 4-stud grid; splits them into columns that cover the area exactly once and stay under the 4,194,304-voxel limit; fills `materials`, `occupancy` and `liquid` arrays from a height function, with full voxels below the surface, the fraction in the surface voxel and water only where a voxel is not already solid.

Not provided: The `WriteVoxelChannels` call, yielding and engine meshing. See [terrain](../../rodex-world/references/terrain/guide.md#generate-terrain-from-noise).

## Movement checks

Modules: [MovementValidator](../../../roblox/src/server/MovementValidator.luau). Ground-plane speed against a banked distance credit, so delayed bursts pass. Jump-arc, hover and fall limits from a server ground ray. Optional noclip raycast against static anchored geometry. Overflow is scored in studs, capped per sample and decayed. Decisions are `ok`, `correct` (last accepted position) or `flag` (once per crossing); one sample never flags. `teleported`, `grant`, `reset`, seats and `exempt` rebase instead of reporting. NaN and out-of-order samples are handled; NaN, infinite or negative `maxSpeed`, `carrySpeed` and grant speeds count as 0, and `carrySpeed` is capped at `maxCarrySpeed` (default 4 × `walkSpeed`) because a client can own the part it stands on. The Heartbeat hookup resets on character change and forgets players who leave.

Not provided: Kick or ban policy, vehicle physics checks, client-side Humanoid state, Server Authority. See [movement validation](movement-validation.md).

## Projectiles

Modules: [Projectile](../../../roblox/src/shared/Projectile.luau), [ProjectileService](../../../roblox/src/server/ProjectileService.luau), [ProjectileVisuals](../../../roblox/src/client/ProjectileVisuals.luau). Closed-form position with gravity; each step raycasts the whole chord, so thin walls stop fast shots; `maxDistance` clips the last chord; pierce limit with each model damaged once and allies passed; a hit resolves to the nearest ancestor Model with a Humanoid, so armour and accessories in sub-models count; a throwing `canDamage` or `onHit` stops only that shot and is passed to `onError` (default `warn`); lifetime expiry; a late copy fast-forwards to the same impact. Fire requests go through RemoteGuard, then unit direction, origin near the root and unobstructed, server-clock cooldown, ammo hook last and `fireTime` clamped to `maxRewind`. No parts on the server. Client visuals: the tracer head matches the server simulation at any frame rate; late copies fast-forward by the replicated fire time and a landed copy shows only a recent impact; tracers and impacts come from ObjectPools, return when they end and never exceed `maxVisuals` and `maxImpacts`, with nothing left after hundreds of shots; a per-frame impact budget; replicated density and impact budget scale with the QualityGovernor tier while local shots keep the full cap; one `PreRender` connection and one `BulkMoveTo` per frame; a server-confirmed hit ends the tracer and replaces the predicted impact; `destroy` releases every part, both pools, the container and the connection.

Not provided: Rewinding targets for projectiles, bouncing or homing shots, Beam or particle tracers, skipping the shooter's own replicated copy (the caller filters it). See [projectiles](projectiles.md#client-visuals).

## Animation playback slots

Modules: [AnimationSlots](../../../roblox/src/shared/AnimationSlots.luau). One track per slot: `LoadAnimation` once per slot and animation ID, the slot's previous track fades out, a clip already playing is adjusted rather than restarted unless `restart` is set, priority and looping are applied on play and adjust, new marker handlers replace the current ones on adjust, marker handlers are released when the slot changes clip or stops, a stale or restart `Stopped` does not clear the slot, invalid fades, weights and speeds are rejected. Usage in [R15 and animation runtime](../../rodex-art/references/production/r15-and-animation-runtime.md#runtime-playback).

Not provided: Engine blending, replication and real `Stopped` timing (fakes only; check in Studio). Animation graphs, IK.

## NPC decisions and crowds

Modules: [NpcBrain](../../../roblox/src/server/NpcBrain.luau), [NpcCrowd](../../../roblox/src/server/NpcCrowd.luau). Sight range, view cone and a line-of-sight callback checked last. Last-seen memory expires. Threat decays out of sight, is weighted by distance and switches targets only past a ratio. Patrol, Chase, Attack with cooldown, Wait, Search with timeout, Return past the leash and Flee. Per-NPC tick phase without catch-up bursts. Attack slots per target with leases, ring holding, separation offsets, a neighbor grid and wake/sleep radii. `bind` drives an NpcService NPC and attacks through CombatHitbox on the server. Group alerts: a brain reports each fresh visual sighting once (`takeSightings`, or the `alert` bind option), `NpcCrowd.broadcast` hands it to brains within a radius through the grid, and `alert` gives receivers a search lead without overriding what they can see; alerted knowledge is never re-broadcast, so alerts cannot cascade across a map.

Not provided: Animation, formations, flanking, ranged attacks, measured server cost

## Cross-server matchmaking and teleports

Modules: [Matchmaker](../../../roblox/src/server/Matchmaker.luau), [design](matchmaking.md). Tickets live in one memory store sorted map per mode, oldest first, and expire unless the owning lobby refreshes them. Matches take whole parties within a skill window and region that widen with wait time. One lease holder per mode matches; each ticket is claimed atomically, so a stalled matcher cannot match it twice. The match record is written before any claim and confirmed after all claims, or the claims are released. Lobbies teleport their own players with `TeleportOptions.ReservedServerId` and a non-secret hint, retry errors and `TeleportInitFailed`, re-send players who never leave, and requeue at the original place in line. The destination admits only record members found by `game.PrivateServerId`, ignores teleport data, and starts on full arrival or at a timeout with `minPlayers`. Running servers advertise open slots that expire unless refreshed; the matcher fills them with whole parties inside the skill and region windows before forming new matches, with a slot reservation, the record-first fill and atomic claims, and the destination admits only confirmed fill members. Tickets can be sharded over several maps per mode; each tick pages a bounded head and a rotating sweep of every shard, merges them oldest first and reports request-unit counters.

Not provided: Region detection; fills sent to a reserved server whose instance already shut down

## Studio validation still required

What each module still needs checked in Studio, on devices or against live services before you claim runtime behaviour.

| Module | Check in a real server or client |
| --- | --- |
| CombatHitbox | `GetPartBoundsInBox` uses bounding boxes, so it over-reaches on rotated, round and mesh parts. Compare hits with a visible debug box at several angles. `LookVector` is −Z, so check the sign of each move's `offset`. |
| CombatHitbox, PositionHistory | Hit feel under latency: two clients with the Network Simulator at a zero baseline, then with added delay. Tune `maxRewind` and `tolerance` from measured misses, not from these defaults. |
| RoundService | Attribute replication order and client countdown against `GetServerTimeNow` under latency; respawn and map cleanup between rounds. |
| Cleanup | `task.cancel` on threads parked in engine yields (`WaitForChild`, `Async` calls). |
| CameraFeel, HitFeedback | Shake with the default `PlayerModule` camera in third and first person and against `Scriptable` cutscenes; offset pushing into walls after occlusion; VR head rotation; whether hit-stop `AdjustSpeed` on the local character shows on other clients; `GuiObject.Rotation` direction for the indicator; frame cost on a low-end phone. |
| ServiceLoader | Real `require` caching and error text from a failing ModuleScript. |
| TradeService | Save both profiles right after `onCommitted` and confirm both writes in a test universe; kill the server between the two saves and check that `TradeHistory` exposes the half-applied trade. Drive `request`, `setOffer`, `accept` and `confirm` through RemoteGuard with rate limits. |
| MovementValidator | Zero corrections across legitimate routes (jumps, stairs, ramps, ledges, ladders, water, seats, conveyors, every teleport and knockback, respawn) on two clients, at a zero baseline and with Network Simulator latency and jitter; tune `burstSeconds`, `airSlack` and the score thresholds from those runs. Confirm the server sees `Humanoid.SeatPart` for seats the client entered, how soon a server `PivotTo` reaches the owning client (sets `teleportGrace`), the ground ray on R6 and scaled R15 rigs, and the carry speed reported by tweened platforms. |
| PlayerDataStore | Nested reconcile on records saved by an older release, with live DataStores in a test universe. |
| Projectile, ProjectileService | Raycast against rotated, round and mesh parts and terrain (the harness tests axis-aligned boxes); client catch-up and impact agreement with two clients under Network Simulator latency and streaming; `originTolerance` and `maxRewind` against legitimate shots at high latency. |
| ProjectileVisuals | `PreRender` cost with `maxVisuals` tracers live on the baseline phone, and `BulkMoveTo` against plain `CFrame` sets in the MicroProfiler. Tracer orientation and length at high speed and under gravity. That the container's parts never stream out with streaming on and are not hit by raycasts (the harness ignores `CanQuery`). Tracer ends and impacts against the server's on two clients under Network Simulator latency, including the shooter's own copy matched through `matchWindow`. |
| ObjectPool | MicroProfiler cost of reparenting against `parkAt` for your item type; that parked parts stay hidden and inert; that pooled client effects never sit under a server-created instance, which could stream them out. |
| QualityGovernor | `Heartbeat` delta against MicroProfiler frame time on the baseline phone, console and desktop; tier stability in a steady heavy scene; the thresholds and window counts for your target frame rate. |
| VFXKit density | The visual read of each tier at the lowest and highest Editor Quality Level, and particle counts on a mobile client. |
| ScatterPlanner | Raycast ground probe against real terrain and water; prop pivots at the base; batch size against server frame time. |
| TerrainField | `WriteVoxelChannels` with the returned arrays: seams between columns, shoreline voxels that hold both solid and liquid, server frame time per column. |
| NpcBrain, NpcCrowd | Server frame time and path request rate with the expected awake NPC and player counts, in the MicroProfiler. Turning, collisions and attack reach while NPCs crowd a player, since the simulation teleports roots and does not collide. NPC models streaming out and back in on a client during combat. |
| Telemetry | Events in the View Events tool of a published test experience for each call; that a Studio session sends nothing; dashboard charts after 24 hours; how a rejected argument behaves in the engine, since the specs only use a fake; whether the request budget counts per server or per experience. |
| Matchmaker | Lease takeover, ticket expiration and claim conflicts against live memory stores in a published test experience, since Studio memory stores are separate from production. Two lobbies sending one match to one reserved server in Team Test, passing `serverId` explicitly there. `TeleportInitFailed` arguments and the request-unit chart on the observability dashboard. Backfill into a running reserved server (slot expiry after a server stops, the teleport result when it is full) and `stats().rangeUnits` against the dashboard with more than 200 waiting tickets across shards. |

The engine spec (`roblox/tests/engine/Engine.spec.luau`) covers Cleanup with real
connections and threads, the `GetPartBoundsInBox` front-and-behind case and
`CFrame:Lerp` interpolation. It has not been run yet.
