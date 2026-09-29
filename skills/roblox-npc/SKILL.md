---
name: roblox-npc
description: Use when designing or implementing Roblox NPC, enemy, or companion perception, patrol, chase, search, navigation, spawning, or behavior state machines.
---

# Roblox NPC Behavior

Separate decisions, perception, navigation, and presentation. Integrate with
the game's existing round, difficulty, spawn, and cleanup systems.

## Boundaries

Use `roblox-debugger` first for an observed failure needing reproduction,
`roblox-polish` for animation/rig deformation alone, and `roblox-performance`
for measured cost. This skill owns behavior implementation, including friendly
NPCs. Preserve existing rigs and controllers; do not assume R6 or rebuild models.

## Workflow

1. Inspect rig/controller conventions, map clearances, target rules, collision
   groups, physics ownership, round state, and difficulty configuration. For
   live work, use the [Studio capability contract](../roblox-dev-toolkit/references/studio-capabilities.md).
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
   current APIs using `roblox-docs`; no path/tool names are assumed available.
6. Guard asynchronous work with an owner/generation token so obsolete paths
   cannot resume movement or attacks. Cancel navigation and disconnect
   callbacks on state exit, target replacement, death, despawn, or round end.
7. Set configurable perception/repath intervals, active-NPC caps, and compute
   concurrency. Measure server cost and representative client frame time with
   expected NPC density; do not recompute every NPC's path every frame.

## Output and Verification

Return state/ownership contract, exact inspected or proposed module/model
placement, implementation, and tests for walls/doors, unreachable destinations,
target death/respawn, despawn during computation, multiple clients, and load.
Identify tests actually run and remaining runtime checks. Route end-to-end
encounter QA to `roblox-playtesting`.

## Common Mistakes

- Treating a computed path as current after its target or owner changed.
- Seeing through walls unintentionally or accepting client-chosen damage.
- Accumulating waypoint/blocked callbacks after every repath.
- Retrying unreachable goals forever or sizing the agent from a generic avatar.
