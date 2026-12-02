# Tested reference implementations

Use these when a task needs validated remotes, player persistence, developer
product fulfillment or NPC lifecycle code. Each module is complete Luau with
specs under `roblox/tests/unit/`. The specs run in a simulated DataModel
(`lune run roblox/tests/run`), and `scripts/mutation_check.py` confirms they
catch seeded defects. The simulation is not the engine. Studio or Open Cloud
runs are still required before you claim runtime behavior.

| Need | Module | Guarantees under test | Not provided |
| --- | --- | --- | --- |
| Client request validation | [Validate](../../../roblox/src/shared/Validate.luau), [RemoteGuard](../../../roblox/src/server/RemoteGuard.luau) | Finite numbers, UTF-8 strings, exact argument counts, per-player token buckets, contextual `allow` checks. Invoke errors never reach the client. Limiter state is freed on leave. | Game-specific authorization rules. Kick policy. |
| Rate limiting | [RateLimiter](../../../roblox/src/shared/RateLimiter.luau) | Monotonic token buckets per key | Distributed limits across servers |
| Player data | [PlayerDataStore](../../../roblox/src/server/PlayerDataStore.luau) | Every access goes through `UpdateAsync` with a session lock that expires. A failed load never becomes save-eligible. Retries are bounded with backoff. One idempotent release is shared by `PlayerRemoving` and `BindToClose`. The harness counts autosaves against a standard-store workload. Check the live request budget and experience limits for your game. A stale server cannot overwrite after a takeover. | Cross-key transactions, global updates, version rollback, forced lock stealing. Use ProfileStore when you need these. |
| Developer products | [PurchaseService](../../../roblox/src/server/PurchaseService.luau) | Grant and PurchaseId record are applied in one update. `PurchaseGranted` is returned only after a durable save. Repeated, overlapping and post-crash deliveries grant once. Unknown products and failing grants stay unresolved. | `BindReceiptHandler` variant. Game passes. |
| Cosmetic equipment | [PackSlot](../../../roblox/src/server/PackSlot.luau) | Exact owned copy selection, stale-character guard and public appearance reconciliation after respawn or removal | See [equipment integration](equipment.md) for profile loading, save, request and renderer responsibilities. |
| NPCs | [NpcService](../../../roblox/src/server/NpcService.luau) | Spawn cap, server network ownership, generation-guarded walks, bounded path failures, blocked-route recompute, cleanup on death or removal | Combat AI, crowd avoidance, streaming-aware spawning |
| Placement | [Studio layout](architecture/guide.md), [bootstrap](../../../roblox/src/server/Main.server.luau) | Server code in ServerScriptService, shared modules in ReplicatedStorage, client code in StarterPlayerScripts. `check_place.luau` enforces this. | Your game's folder conventions |

## Adapting a module

1. Copy the module and its dependencies. Keep the spec file and point it at your paths.
2. Change options before you change logic. Check the option types and the values used in the bootstrap script.
3. Run `python3 scripts/qa.py test`. Add a spec for every new rule before you rely on it.
4. Verify any limit or API the module relies on against [docs/claims/claims.json](../../../docs/claims/claims.json).
   If a claim is stale, re-check it through `rodex-research`.

Do not present an adapted copy as tested unless its specs actually ran.
