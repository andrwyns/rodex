# Tested reference implementations

Use these when a task needs one of the tested building blocks in the table
below. Each module is complete Luau with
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
| Player-to-player trades | [TradeService](../../../roblox/src/server/TradeService.luau) over Inventory and saved player profiles | One open trade per player; offers are validated for type, whole counts, a line cap, a tradeable filter and ownership. Any offer change bumps the revision and clears both acceptances, and `accept` must name the current revision. `confirm` waits for a confirm delay after both accept, then re-checks both inventories, computes both results and writes both profiles with no yield in between, recording the trade id in a bounded `TradeHistory` on each side. A failure changes neither profile. Leaving or a released profile cancels the trade. | Durable two-key atomicity: the profiles still save separately, so a crash between the two saves can leave half a trade. The shared trade id lets an audit find it. Cross-server trades, escrow, trade remotes and UI. |
| Melee hit detection | [CombatHitbox](../../../roblox/src/server/CombatHitbox.luau) | Moves as data; `GetPartBoundsInBox` in front of the root; each living model is hit once per swing; attacker excluded; `canDamage` hook; per-attacker cooldowns shared by players and NPCs; `begin`/`sample` for long active windows. | Blocking and parry, knockback. For projectiles, see [ProjectileService](../../../roblox/src/server/ProjectileService.luau). |
| Bounded lag compensation | [PositionHistory](../../../roblox/src/shared/PositionHistory.luau) with `CombatHitbox:tryClaim` | Keeps a bounded server-time history per character. A client-reported hit is checked against attacker and target positions at the same past time, inside `maxRewind` (default 0.25 s), plus a line-of-sight raycast. Future, stale, NaN, out-of-range and obstructed claims are rejected. | Rewinding live characters, client hit authority |
| Game audio math | [AudioMix](../../../roblox/src/shared/AudioMix.luau) | Decibel and linear gain conversion, semitones to playback speed, equal-power crossfade gains (clamped, power sums to 1), music layer gains from one intensity value, and a seeded variation picker that never repeats within its avoid window (clamped so a choice always exists). | Audio graph construction, asset loading, voice stealing. See [Game audio](../../rodex-art/references/production/game-audio.md). |
| Placement | [Studio layout](architecture/guide.md), [bootstrap](../../../roblox/src/server/Main.server.luau) | Server code in ServerScriptService, shared modules in ReplicatedStorage, client code in StarterPlayerScripts. `check_place.luau` enforces this. | Your game's folder conventions |
| Projectiles | [Projectile](../../../roblox/src/shared/Projectile.luau), [ProjectileService](../../../roblox/src/server/ProjectileService.luau) | Closed-form position with gravity; each step raycasts the whole chord, so thin walls stop fast shots; `maxDistance` clips the last chord; pierce limit with each model damaged once and allies passed; lifetime expiry; a late copy fast-forwards to the same impact. Fire requests go through RemoteGuard, then unit direction, origin near the root and unobstructed, server-clock cooldown, ammo hook last and `fireTime` clamped to `maxRewind`. No parts on the server. | Rewinding targets for projectiles, client visuals and pooling, bouncing or homing shots. See [projectiles](projectiles.md). |
| Animation playback slots | [AnimationSlots](../../../roblox/src/shared/AnimationSlots.luau) | One track per slot: `LoadAnimation` once per slot and animation ID, the slot's previous track fades out, a clip already playing is adjusted rather than restarted unless `restart` is set, priority and looping are applied, marker handlers are released when the slot changes clip or stops, a stale or restart `Stopped` does not clear the slot, invalid fades, weights and speeds are rejected. Usage in [R15 and animation runtime](../../rodex-art/references/production/r15-and-animation-runtime.md#runtime-playback). | Engine blending, replication and real `Stopped` timing (fakes only; check in Studio). Animation graphs, IK. |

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
| TradeService | Save both profiles right after `onCommitted` and confirm both writes in a test universe; kill the server between the two saves and check that `TradeHistory` exposes the half-applied trade. Drive `request`, `setOffer`, `accept` and `confirm` through RemoteGuard with rate limits. |
| PlayerDataStore | Nested reconcile on records saved by an older release, with live DataStores in a test universe. |
| Projectile, ProjectileService | Raycast against rotated, round and mesh parts and terrain (the harness tests axis-aligned boxes); client catch-up and impact agreement with two clients under Network Simulator latency and streaming; `originTolerance` and `maxRewind` against legitimate shots at high latency. |

The engine spec (`roblox/tests/engine/Engine.spec.luau`) covers Cleanup with real
connections and threads, the `GetPartBoundsInBox` front-and-behind case and
`CFrame:Lerp` interpolation. It has not been run yet.

