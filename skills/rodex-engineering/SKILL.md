---
name: rodex-engineering
description: Use when organizing a Roblox Studio Explorer hierarchy, placing Workspace folders, shared ModuleScripts or server assets, or writing Luau for server/client architecture, RemoteEvent validation, DataStore saving and session locks, purchase receipts, inventory ownership and equipment, melee hitboxes and lag compensation, projectiles, server movement validation against speed, teleport and flight exploits, physics constraints and network ownership, round loops and matchmaking, NPC pathfinding, camera or input control scripts, or performance fixes such as instance streaming, replication cost, object pooling and adaptive quality.
---

# Rodex Engineering

Build small systems around explicit ownership and lifecycle contracts. Inspect
the project first; preserve its conventions unless a concrete risk requires change.

## References

Read only the topics the task needs, in dependency order.

| Task | Topic |
| --- | --- |
| Studio setup | [Workflow](references/workflow/guide.md) |
| Organize Explorer, place modules and assets, or reorganize an existing game | [Architecture](references/architecture/guide.md) |
| Integration ownership, rig/data migration, rollback | [Systems and ownership](references/production/systems-and-ownership.md) |
| Cross-cutting implementation | [Engineering](references/engineer/guide.md) and its selective reference index |
| Types, modules, controllers, refactoring | [Luau](references/luau-assistant/guide.md) |
| Remote contracts, authority, prediction | [Networking](references/networking/guide.md) |
| Timed actions, server hitboxes, latency policy, projectiles, hit-stop/cinematics | [Actions and game feel](references/production/actions-and-game-feel.md) |
| Hitscan or simulated projectiles, fire validation, client catch-up, projectile bandwidth | [Projectiles](references/projectiles.md) |
| Speed, teleport, flight and noclip checks; abilities that move characters | [Movement validation](references/movement-validation.md) |
| Loading, saving, migration, session safety | [Data stores](references/datastore/guide.md) |
| Item ownership, equip slots, loadouts across respawn | [Inventory and equipment](references/equipment.md) |
| Enemies, companions, perception, navigation | [NPC behavior](references/npc/guide.md) |
| Assemblies, constraints, network ownership, teleports and pivots | [Physics](references/physics.md) |
| Round state, matchmaking, teleports, seeded generation | [Rounds and generation](references/rounds-and-generation.md) |
| Frame budgets, streaming, replication cost, leaks, pooling, physics and rendering cost, native/parallel Luau, adaptive quality | [Performance engineering](references/performance.md) |
| Cross-server queues, matcher leases, reserved-server hand-off, arrival checks | [Matchmaking](references/matchmaking.md) |
| ECS, session wrappers and other community framework tradeoffs | [Community techniques](references/community-techniques.md) |
| Persistent world entities, offline/modifier clocks, stock epochs, recoverable transfers | [Workspace patterns](references/workspace-patterns.md) |
| Tested modules: validated remotes, session-locked saves, receipts, NPCs, object pools, adaptive quality, movement checks | [Reference implementations](references/reference-implementations.md) |

For changing API/status questions, load only the matching section of the
[current platform map](../rodex-research/references/current-platform.md).

Write new Luau scripts without explanatory comments. Keep type-checking and lint directives where needed.

## Workflow

1. Inspect scripts, containers, bootstrap, framework and existing tests. State
   inspected paths separately from proposed placement. For project setup and new features,
   follow the [Explorer layout and move checks](references/architecture/guide.md).
2. Define state owner, inputs, outputs, dependencies and cleanup owner. For
   world integration, specify IDs/classes/tags/typed attributes on both ends.
   For timed actions, define gameplay/presentation clocks and pause/resume policy.
3. Resolve remote validation before persistence or presentation. The server
   owns damage, inventory, rewards, purchases, permissions and saved data.
   Validate finite values, shape, ownership, context, range and request rate.
   Replication, prompts, touch events and client physics are not authorization.
4. For persistence, distinguish a successful missing-key read from a failed
   load. Failed-load defaults are never save-eligible or purchase-ready.
   Track session ownership and invalidation; bound retry and shutdown work.
5. Implement the smallest typed module/API that fits the project. Tie
   prediction replies and asynchronous work to request/owner/generation identity;
   stale denials must not cancel newer actions. Cancel transient work on
   interruption, replacement or teardown.
6. Verify version-sensitive APIs through `rodex-research`. Reproduce observed
   failures through `rodex-qa` before changing architecture. Profile before
   introducing ECS, parallel execution or a networking rewrite.
7. Run targeted static checks and actual server/client tests available in scope.
   Retest adversarial inputs, load failures, respawn, teardown and multiple clients.
   Separate source checks from runtime, device, audio and performance evidence;
   missing capabilities leave those checks unrun.

## Boundaries

World owns spatial geometry; UI owns client interfaces; art owns visual/audio
presentation. QA leads root-cause diagnosis, audits and measured performance.
This role implements the resulting fix. Monetization design belongs to design;
purchase fulfillment and durable grants remain engineering responsibilities.

## Output

Ownership and module placement → contract → implementation → tests actually run
→ remaining risks. Keep examples project-specific and label proposed paths.
