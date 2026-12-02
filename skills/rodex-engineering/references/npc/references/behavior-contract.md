# NPC Behavior Contract

Record NPC role, model/template, controller placement, activation conditions,
spawn/despawn owner, permitted targets, and integration with inspected systems.
Server-only templates commonly live in `ServerStorage`; authoritative
controllers commonly live in `ServerScriptService`. Treat these as proposed
defaults when the project has not been inspected.

## State Contract

Example for a hostile patroller; friendly companions can use idle/follow/return.
Choose timers and ranges from gameplay requirements and measurement.

| State | Entry/output | Exit condition |
| --- | --- | --- |
| Patrol | Follow owned route; bounded navigation | Valid target detected, round ends |
| Alert | Present warning; revalidate perception | Confirmation → chase; loss → patrol |
| Chase | Follow current target; distance/time-based repath | Valid attack window, loss, invalid target |
| Search | Inspect last known area with a timeout | Reacquire → chase; timeout → return |
| Attack | Server checks target, range/visibility rules, cooldown, active state | Attack ends, target invalid, cancellation |
| Return | Navigate to safe route/spawn anchor | Arrival → patrol; recovery exhausted → defined fallback |
| Inactive | Stop navigation, release target and callbacks | Authorized activation; cleanup on despawn |

Every transition owns cancellation, connections, timers, and animation handoffs.
Reset target references after player respawn instead of using a dead character.
If required rig/root parts are absent, disable that controller with a diagnostic
or follow the project's spawn policy; do not wait indefinitely or attack nil targets.

## Navigation Lifecycle

1. Snapshot owner, target character identity, start/goal, navigation revision,
   and generation. Allow bounded in-flight work; increment generation when
   work is superseded or cancelled. Relevant door/obstacle changes invalidate
   pending work through a navigation revision or equivalent freshness guard.
2. Compute through the documented `PathfindingService` interface. Handle
   exceptions and require `Enum.PathStatus.Success` before following waypoints.
3. When the result arrives, compare generation, owner life, target character,
   navigation revision, and goal relevance. Discard obsolete results even if
   computation succeeded; recheck route relevance before following it.
4. Follow waypoint actions using the controller's locomotion interface. Repath
   when `Path.Blocked` affects the current/forward route, progress stalls, or
   the goal moves materially. A blockage behind the NPC need not cancel progress.
5. Bound retries and time per destination. On exhaustion, use a declared
   search/return/idle fallback and log the reason. Teleportation is not an
   implicit repair for broken traversal.
6. Disconnect old path/arrival callbacks and cancel tasks when replacing paths,
   losing targets, changing rounds, dying, or despawning. Callbacks must check
   their generation before moving or damaging anything.

Inspect collision groups and assembly ownership. For gameplay-critical NPC
physics, evaluate server ownership using the supported API and its server
cost; do not blanket-change player assemblies. Client streaming can hide NPC
parts used by presentation; tolerate missing replicated anchors without
granting clients authority over the NPC.

## Regression Evidence

Cover a target behind a wall; changing door state; too-small opening;
unreachable goal; moving/replaced target; death/respawn; missing rig parts;
despawn while computation is pending; repeated repaths; and expected NPC load.
Record state, transition reason, path generation/status, target ID, position,
and measured compute frequency. Passing API-keyword checks is not a behavior test.

Check current [pathfinding documentation](https://create.roblox.com/docs/characters/pathfinding)
and [network ownership guidance](https://create.roblox.com/docs/physics/network-ownership)
before implementing version-sensitive API details.
