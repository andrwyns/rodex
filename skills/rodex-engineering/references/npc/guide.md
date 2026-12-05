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
- Starting values for a chasing NPC: decide every 0.25 s with a random phase offset per NPC so decisions do not land on the same frame; repath only when the goal moves more than 6 studs, a waypoint is stuck for 2 s, or a forward block is reported; leave chase at 1.5 times sight range to avoid flip-flopping (Unverified). Tune them with the expected NPC count.
- Set the NPC root to server network ownership, route attacks through the shared [CombatHitbox](../../../../roblox/src/server/CombatHitbox.luau) move table, and release connections and tasks with one [Cleanup](../../../../roblox/src/shared/Cleanup.luau) on death or removal. [StateMachine](../../../../roblox/src/shared/StateMachine.luau) fits Patrol, Chase and Attack states.

Sources: [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [Path](https://create.roblox.com/docs/reference/engine/classes/Path), [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid), `memory_workspace/wiki/roblox/91-shared-references/reference/npc-pathfinding.md`.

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
