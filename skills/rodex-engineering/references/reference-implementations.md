# Tested reference implementations

Use these when a task needs validated remotes, player persistence, developer
product fulfillment, NPC lifecycle, service startup, cleanup, state machines,
rounds, inventories or melee hit detection. Each module is complete Luau with
specs under `roblox/tests/unit/`. The specs run in a simulated DataModel
(`lune run roblox/tests/run`), and `scripts/mutation_check.py` confirms they
catch seeded defects. The simulation is not the engine. Studio or Open Cloud
runs are still required before you claim runtime behavior.

| Need | Module | Guarantees under test | Not provided |
| --- | --- | --- | --- |
| Client request validation | [Validate](../../../roblox/src/shared/Validate.luau), [RemoteGuard](../../../roblox/src/server/RemoteGuard.luau) | Finite numbers, UTF-8 strings, exact argument counts, per-player token buckets, contextual `allow` checks. Invoke errors never reach the client. Limiter state is freed on leave. | Game-specific authorization rules. Kick policy. |
| Rate limiting | [RateLimiter](../../../roblox/src/shared/RateLimiter.luau) | Monotonic token buckets per key | Distributed limits across servers |
| Player data | [PlayerDataStore](../../../roblox/src/server/PlayerDataStore.luau) | Missing template fields are filled on load, including fields inside nested record tables; arrays and stored values are never merged. Keep collections such as inventories empty in the template, or the defaults return after a player removes them. Every access goes through `UpdateAsync` with a session lock that expires. A failed load never becomes save-eligible. Retries are bounded with backoff. One idempotent release is shared by `PlayerRemoving` and `BindToClose`. The harness counts autosaves against a standard-store workload. Check the live request budget and experience limits for your game. A stale server cannot overwrite after a takeover. | Cross-key transactions, global updates, version rollback, forced lock stealing. Use ProfileStore when you need these. |
| Developer products | [PurchaseService](../../../roblox/src/server/PurchaseService.luau) | Grant and PurchaseId record are applied in one update. `PurchaseGranted` is returned only after a durable save. Repeated, overlapping and post-crash deliveries grant once. Unknown products and failing grants stay unresolved. | `BindReceiptHandler` variant. Game passes. |
| Cosmetic equipment | [PackSlot](../../../roblox/src/server/PackSlot.luau) | Exact owned copy selection, stale-character guard and public appearance reconciliation after respawn or removal | See [equipment integration](equipment.md) for profile loading, save, request and renderer responsibilities. |
| NPCs | [NpcService](../../../roblox/src/server/NpcService.luau) | Spawn cap, server network ownership, generation-guarded walks, bounded path failures, blocked-route recompute, cleanup on death or removal | Combat AI, crowd avoidance, streaming-aware spawning |
| Lifetime ownership | [Cleanup](../../../roblox/src/shared/Cleanup.luau) | Releases functions, connections, instances, threads and objects with `Disconnect`/`Destroy`/`destroy` in reverse order. Cleaning twice is safe; items added after `destroy` are released at once; one failing item does not stop the rest. Cancelling a thread from inside itself does not crash. | Weak references, promise cancellation |
| Finite states | [StateMachine](../../../roblox/src/shared/StateMachine.luau) | Exit runs before enter, `elapsed` resets, `update` may return the next state, a transition requested inside a hook is queued until the current one finishes. | Hierarchical or history states |
| Startup order | [ServiceLoader](../../../roblox/src/shared/ServiceLoader.luau) | `Init` in `Priority` order (ties by name), then `Start` in its own thread. A failed require or `Init` stops startup and names the module; no `Start` runs after a failed `Init`. | Dependency graphs, hot reload |
| Round loop | [RoundService](../../../roblox/src/server/RoundService.luau) | Waiting, Intermission, Playing, Results. Participants are fixed at round start; late joiners, ineligible (unloaded) and leaving players are excluded. Ends on last standing, empty round or timeout with an explicit timeout reward policy. Publishes `RoundId`, `RoundEndsAt` (server time) and `RoundState` as attributes so clients count down locally. Callback errors are logged and do not stall the loop. | Map loading, teleports, matchmaking across servers |
| Stackable items and soft-currency shop | [Inventory](../../../roblox/src/server/Inventory.luau) | Per-item `maxStack`, distinct-slot cap, rejects unknown items and NaN, fractional, negative or oversized amounts. `buy` reads the price from the server catalog and checks stock, stack and balance, then commits with no yield in between; a failed purchase changes nothing. | Per-instance items (durability, rolled stats), Robux receipts (use PurchaseService) |
| Melee hit detection | [CombatHitbox](../../../roblox/src/server/CombatHitbox.luau) | Moves as data; `GetPartBoundsInBox` in front of the root; each living model is hit once per swing; attacker excluded; `canDamage` hook; per-attacker cooldowns shared by players and NPCs; `begin`/`sample` for long active windows. | Projectiles, blocking and parry, knockback |
| Bounded lag compensation | [PositionHistory](../../../roblox/src/shared/PositionHistory.luau) with `CombatHitbox:tryClaim` | Keeps a bounded server-time history per character. A client-reported hit is checked against attacker and target positions at the same past time, inside `maxRewind` (default 0.25 s), plus a line-of-sight raycast. Future, stale, NaN, out-of-range and obstructed claims are rejected. | Rewinding live characters, client hit authority |
| Seeded prop scattering | [ScatterPlanner](../../../roblox/src/shared/ScatterPlanner.luau) | Same `Random` seed gives the same `CFrame`s. Points stay inside the area, at least `spacing` apart horizontally (including from `existing` props) and outside exclusion discs. Stops after `count × attempts` tries in an over-full area. A `ground` probe snaps the height; misses and slopes over `maxSlope` are rejected and counted by reason. `check` re-validates any point list. | Raycasting, cloning or parenting; clustering; engine `Random` sequences (the specs use a simulated one). See [procedural environments](../../rodex-world/references/procedural/guide.md). |
| Terrain voxel columns | [TerrainField](../../../roblox/src/shared/TerrainField.luau) | Snaps areas outward to the 4-stud grid; splits them into columns that cover the area exactly once and stay under the 4,194,304-voxel limit; fills `materials`, `occupancy` and `liquid` arrays from a height function, with full voxels below the surface, the fraction in the surface voxel and water only where a voxel is not already solid. | The `WriteVoxelChannels` call, yielding and engine meshing. See [terrain](../../rodex-world/references/terrain/guide.md#generate-terrain-from-noise). |
| Placement | [Studio layout](architecture/guide.md), [bootstrap](../../../roblox/src/server/Main.server.luau) | Server code in ServerScriptService, shared modules in ReplicatedStorage, client code in StarterPlayerScripts. `check_place.luau` enforces this. | Your game's folder conventions |

## Adapting a module

1. Copy the module and its dependencies. Keep the spec file and point it at your paths.
2. Change options before you change logic. Check the option types and the values used in the bootstrap script.
3. Run `python3 scripts/qa.py test`. Add a spec for every new rule before you rely on it.
4. Verify any limit or API the module relies on against [docs/claims/claims.json](../../../docs/claims/claims.json).
   If a claim is stale, re-check it through `rodex-research`.

Do not present an adapted copy as tested unless its specs actually ran.

## Studio validation still required

Lune specs prove the modules' logic against a simulated DataModel. They do not
prove engine behavior. Before you ship an adapted module, check these in Studio
or with the engine specs (`python3 scripts/qa.py cloud`, which needs Open Cloud credentials):

| Module | Check in a real server or client |
| --- | --- |
| CombatHitbox | `GetPartBoundsInBox` uses bounding boxes, so it over-reaches on rotated, round and mesh parts. Compare hits with a visible debug box at several angles. `LookVector` is −Z, so check the sign of each move's `offset`. |
| CombatHitbox, PositionHistory | Hit feel under latency: two clients with the Network Simulator at a zero baseline, then with added delay. Tune `maxRewind` and `tolerance` from measured misses, not from these defaults. |
| RoundService | Attribute replication order and client countdown against `GetServerTimeNow` under latency; respawn and map cleanup between rounds. |
| Cleanup | `task.cancel` on threads parked in engine yields (`WaitForChild`, `Async` calls). |
| ServiceLoader | Real `require` caching and error text from a failing ModuleScript. |
| PlayerDataStore | Nested reconcile on records saved by an older release, with live DataStores in a test universe. |
| ScatterPlanner | Raycast ground probe against real terrain and water; prop pivots at the base; batch size against server frame time. |
| TerrainField | `WriteVoxelChannels` with the returned arrays: seams between columns, shoreline voxels that hold both solid and liquid, server frame time per column. |

The engine spec (`roblox/tests/engine/Engine.spec.luau`) covers Cleanup with real
connections and threads, the `GetPartBoundsInBox` front-and-behind case and
`CFrame:Lerp` interpolation. It has not been run yet.

