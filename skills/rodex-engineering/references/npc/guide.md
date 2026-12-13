# Roblox NPC Behavior

Separate decisions, perception, navigation, and presentation. Integrate with
the game's existing round, difficulty, spawn, and cleanup systems.

## Topic scope

Use QA's debugger topic first for an observed failure needing reproduction,
art's polish topic for animation/rig deformation alone, and QA's performance
topic for measured cost. This topic owns behavior implementation, including friendly
NPCs. Preserve existing rigs and controllers; do not assume R6 or rebuild models.

## Workflow

1. Inspect rig/controller conventions, map clearances, target rules, collision
   groups, physics ownership, round state, and difficulty configuration. For
   live work, use the [Studio capability contract](../../../rodex/references/studio-capabilities.md).
2. Define a [behavior contract](references/behavior-contract.md): purpose,
   valid targets, perception, transitions, navigation policy, authority,
   lifecycle, budgets, and observable acceptance cases. Include only states
   needed by the requested behavior.
3. Keep meaningful target selection, attacks, damage, rewards, and spawn state
   server-authoritative. The client may present animation/sound and prediction;
   a client hit report or animation marker is not proof of a hit.
4. Use range and raycast line of sight where the design requires visible
   detection. Revalidate target health, character, range, and game state before
   applying an outcome. Record why a target was acquired or lost.
5. Fit pathfinding parameters to the actual rig, door openings, and jump/climb
   rules. Handle computation failure, blocked forward waypoints, progress
   timeout, moving goals, and removed targets with bounded recovery. Verify
   current APIs using `rodex-research`; no path/tool names are assumed available.
6. Guard asynchronous work with an owner/generation token so obsolete paths
   cannot resume movement or attacks. Cancel navigation and disconnect
   callbacks on state exit, target replacement, death, despawn, or round end.
7. Set configurable perception/repath intervals, active-NPC caps, and compute
   concurrency. Measure server cost and representative client frame time with
   expected NPC density; do not recompute every NPC's path every frame.

## Navigation limits and starting values

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

- Path agent defaults are `AgentRadius` 2, `AgentHeight` 5, `AgentCanJump` true, `AgentCanClimb` false and `WaypointSpacing` 4 (Docs). Size them from the actual rig and check the navigation mesh at doors and under stairs.
- Every material costs 1 by default, and a cost of `math.huge` makes a material or modifier label impassable (Docs). Use a high finite cost for a last-resort route.
- A path request fails when the straight-line distance exceeds 3,000 studs, and a computation can exhaust its 20,000-node budget well before that (Docs). Split long journeys into route segments.
- `Path.Blocked` passes the 1-based index of the blocked waypoint (Docs). Recompute only when that index is at or ahead of the current waypoint.
- `Humanoid:MoveTo` times out after 8 seconds if the goal is not reached, and calling it again resets the timer (Docs). Read the `reached` argument of `MoveToFinished` instead of assuming arrival.
- Starting values for a chasing NPC: decide every 0.2–0.25 s (`NpcBrain` defaults to 5 Hz) with a random phase offset per NPC so decisions do not land on the same frame; repath only when the goal moves more than 6 studs, a waypoint is stuck for 2 s, or a forward block is reported; leave chase at 1.5 times sight range to avoid flip-flopping (Unverified). Tune them with the expected NPC count.
- Set the NPC root to server network ownership, route attacks through the shared [CombatHitbox](../../../../roblox/src/server/CombatHitbox.luau) move table, and release connections and tasks with one [Cleanup](../../../../roblox/src/shared/Cleanup.luau) on death or removal. [StateMachine](../../../../roblox/src/shared/StateMachine.luau) fits Patrol, Chase and Attack states.

Sources: [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [Path](https://create.roblox.com/docs/reference/engine/classes/Path), [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid).

## Server decision layer

[NpcBrain](../../../../roblox/src/server/NpcBrain.luau) adds perception, target selection and combat states on top of [NpcService](../../../../roblox/src/server/NpcService.luau). [NpcCrowd](../../../../roblox/src/server/NpcCrowd.luau) adds attack slots, steering and activation. Lune specs cover both; Studio runs do not yet.

- Architecture: the server owns perception, threat, state, slots and damage. `brain:tick(now, body, candidates)` is pure and returns a decision with state, target, `moveTo`, `attack` and reason. `NpcBrain.bind` applies it to an NpcService NPC: `walkTo` for routes, a direct `Humanoid:MoveTo` inside `directRange` while chasing a visible target (reissued when the goal moves or after 4 s, inside the 8 s timeout), `stop` and a server-side turn before an attack, then `CombatHitbox:tryAttack` or an `attack` callback. Clients only animate and play effects. A Humanoid has a significant computation cost; with many NPCs, play their animations from a client-side Animator (Docs).
- Perception checks range and view cone before the optional `lineOfSight` callback, so raycasts go only to plausible targets. An engaged target stays tracked all around out to `loseRange` (default 1.5 × sight range). `hear` and `addThreat` create memory without sight. Memory of the last seen position expires after `memory`; Search ends at that point or after `searchTime`.
- Targets score `threat / (1 + distanceWeight × distance)`. A rival replaces the current target only when it scores above `switchRatio` (default 1.3) times the current score. Unseen threat halves every `threatHalfLife`. Key candidates by character model, so a respawn is a new target.
- Leash: past `leashRange` from home the NPC enters Return, clears its threat and ignores targets until it is within `homeRadius`.
- Crowd: share one `NpcCrowd.slots(n)` across brains. Only `n` NPCs engage a target; the rest hold a ring at `waitRadius` and circle it. A slot lapses when its holder stops renewing it. Feed `body.neighbors` from `NpcCrowd.grid` for separation offsets instead of scanning every NPC.
- Alerts: pass `alert = function(npc, sightings, now) NpcCrowd.broadcast(grid, brains, npc, npc.Root.Position, 40, sightings, now) end` to `bind`. Only fresh visual sightings are shared, and a receiver that already sees the target ignores the alert, so one spotted player draws nearby guards to search without chaining across the map. The 40-stud radius is a starting value, not a measured one.
- Tick budget: the server heartbeat is capped at 60 FPS (Docs), so N brains at R Hz average N × R / 60 ticks per frame. A random phase per brain spreads them; the spec allows at most 15 of 60 brains at 5 Hz in any frame (average 5). A late tick does not burst to catch up. Each tick loops over candidates, calls `lineOfSight` at most once per candidate in range and cone, and requests a path only when the goal moves more than `repathDistance` (6 studs), no sooner than `repathInterval` (0.5 s).
- Streaming: server scripts see every instance regardless of client streaming, while client-side pathfinding sees only streamed-in geometry (Docs), so keep perception, raycasts and pathfinding on the server. `StreamingEnabled` is a place setting that scripts cannot change, and a streamed-out NPC model is parented to nil on that client (Docs); client animation code must rebuild on stream-in.
- Activation: spawn and tick NPCs only near players (Docs). `NpcCrowd.awake` wakes an NPC inside `wakeRadius` of a player and sleeps it beyond the larger `sleepRadius`, so it does not toggle at the edge. Skip sleeping brains, or create the service with `reuseModels = true` and call `npc:despawn()` on sleep so the next `spawn` reuses the model (health and velocities reset) instead of cloning. Only NPCs despawned alive are reused: a dead NPC's model is destroyed, because a Humanoid's joints break in the Dead state by default (Docs).
- Ownership: NpcService calls `SetNetworkOwner(nil)` so the server simulates the NPC; unanchored parts near a character otherwise tend to become player-owned (Docs). Server ownership moves that physics cost to the server.
- Failure cases covered by specs: target behind a wall, target outside the cone, target removed from candidates, memory expiry, search timeout, leash while kiting, slot exhaustion, NPC death during a walk. The binding retries an identical unreachable goal no sooner than 2 s after the last request.

Acceptance targets to measure in Studio, not guarantees (Unverified): 100 awake NPCs at 5 Hz with 8 players keep the server heartbeat at 60 FPS, and brain plus binding work stays under 2 ms per frame in the MicroProfiler; a chasing NPC averages at most 2 path requests per second; no more than `n` NPCs damage one player within any slot lease; an NPC kited past `leashRange` reaches home and resumes patrol in every trial.

Sources: [Instance streaming](https://create.roblox.com/docs/workspace/streaming), [Streaming techniques](https://create.roblox.com/docs/workspace/streaming/techniques), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Identify performance issues](https://create.roblox.com/docs/performance-optimization/identify), [Network ownership](https://create.roblox.com/docs/physics/network-ownership).

## Output and Verification

Return state/ownership contract, exact inspected or proposed module/model
placement, implementation, and tests for walls/doors, unreachable destinations,
target death/respawn, despawn during computation, multiple clients, and load.
Identify tests actually run and remaining runtime checks. Route end-to-end
encounter QA to `rodex-qa`.

## Common Mistakes

- Treating a computed path as current after its target or owner changed.
- Seeing through walls unintentionally or accepting client-chosen damage.
- Accumulating waypoint/blocked callbacks after every repath.
- Retrying unreachable goals forever or sizing the agent from a generic avatar.
