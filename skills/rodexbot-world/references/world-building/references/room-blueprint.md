# Room Blueprint and Build Contract

Use one blueprint per meaningful area, sized to the request. This is a
project artifact, not a requirement to create a new folder hierarchy.

## Blueprint

| Field | Record |
| --- | --- |
| Identity | Room/area ID, inspected instance path, gameplay purpose, genre |
| Spatial frame | World bounds, floor level, pivot/orientation, sizes in studs |
| Connections | Entry/exit IDs, adjacent area, opening dimensions and alignment |
| Traversal | Spawn → objective → exit; avatar clearance; NPC access if applicable |
| Gameplay contract | Object ID/path, expected class, tags, typed attributes, consuming script, initial state, interaction range |
| Story | Occupant/use, last event, condition, optional narrative beat |
| Composition | Entry sightline, primary focus, secondary discovery, intentional empty space |
| Objects | Cluster ID, purpose, position, dimensions, condition, cost estimate |
| Infrastructure | Door frames, pipes, vents, cables; continuity with adjacent rooms |
| Presentation handoff | Palette/materials, motivated lights, audio sources, optional VFX anchors |
| Budget | Area/total part and effect estimates; representative device and measurement plan |
| Acceptance | Required routes, interaction outcomes, failure cases, expected evidence |

Derive gameplay names and values from inspected scripts/configuration. If
these do not exist, propose a contract for implementation and label it as
proposed. State any assumed coordinates, scale, ranges, or paths explicitly.

## Example: Key Room

Assume a new escape-room prototype with proposed IDs `Key_Lab` and `Door_Lab`.
The key contract names its expected class, key ID attribute and type,
collection handler, and server-owned collected state. The door contract
names the required key ID, door handler, and locked/open collision states.
The same IDs must occur in configuration and placed objects.

Reserve a doorway in the wall before adding the door. Place a workstation
cluster at the secondary focus, keep the key in reachable open space, and
keep clutter outside the avatar path and prompt range. Add narrative clues
only if they serve the requested experience. A client clue can present text;
unlocking the door remains a server-validated gameplay action.

## Collision and Ownership

Record collision intent by role: structural floors/walls, moving doors,
interactables, decoration, invisible triggers, and NPCs. Choose `CanCollide`,
`CanTouch`, `CanQuery`, anchoring, and collision groups according to consumers;
disabling queries on a raycast target can break interactions. Do not make all
parts non-colliding or anchor an animated/physical assembly indiscriminately.
Use the existing model pivot convention for placement and inspect nested
models rather than assuming every object is a `BasePart`.

## Batch Verification

After each area, inspect changes and traverse its connections. Re-running a
batch should reconcile the same owned IDs, not duplicate rooms or erase the
map. Report partial edits before retrying. On extension work, preserve global
lighting and infrastructure shared by existing areas.

Check routes with the actual avatar/controller, door states, and NPC sizes.
Test falling gaps, unreachable objects, reset/respawn, streaming where enabled,
and conflicting nearby prompts. Distinguish predicted clearance from a route
actually walked in Studio.
