# Environment acceptance criteria

Write these into the blueprint before building, with the project's own numbers, and report each as measured, estimated or not run. A built hierarchy, an instance count or a free-camera screenshot does not pass any row on its own. QA owns the final gameplay verdict; see [validation and handoff](../../../../rodex-qa/references/production/validation-and-handoff.md).

## Per environment

| Area | Criterion | Evidence |
| --- | --- | --- |
| Reachability | Every objective, exit and checkpoint is reached from every spawn with the real character and controls, in both directions where the route allows | Walked route log; for generated layouts, a breadth-first search or path result per seed |
| Recovery | Every fall or failure area returns the player to the route, a checkpoint or a respawn | Deliberate falls at each gap |
| Clearance | Doors, corridors, ceilings and vents pass the largest avatar the experience allows, and NPC paths pass the path agent size | Walk-through with that avatar; path result |
| Jumps | Required jumps sit inside the measured jump with margin; walls meant to block cannot be jumped | Measured apex and gap per device class ([layout](../../layout/guide.md#measure-the-controller-first)) |
| Slopes | Walkable slopes are below `MaxSlopeAngle`; slopes meant to block are above it or walled | Walk test on each slope type |
| Spawn safety | Spawns are on flat collidable ground, clear overhead, out of hazards and enemy sightlines, with more than one exit for team spawns | Repeated spawns at each point (for example 20); note any fall, overlap or immediate damage |
| Collision | Decoration does not snag; blockers block; proxies match the visible shape at the probe points | Probe and walk results ([room blueprint](room-blueprint.md#collision-proxies-and-sloping-lots)) |
| Readability | From each junction the player can identify the next goal or a landmark; hazards, edges and interactables read with post-processing off and at low graphics quality | Player-camera captures at each junction on low quality |
| Orientation | A new tester can say where they are and point to spawn after a minute of free movement | Short tester session notes |
| Composition | One primary focus per key view; routes are not hidden by props or lighting | Art review of the captured views |
| Streaming | No pause or missing floor on the critical path; required objects are present when scripts use them; thin terrain is not lost | Streaming debug panel walk on a low-memory client |
| Performance | The heaviest view stays inside the frame-time budget on the lowest target device; memory stays inside the device budget; server generation stays inside the server frame budget | Render Stats, Developer Console memory, MicroProfiler captures with device and quality recorded |
| Budget distribution | Each area is inside its share of parts, unique meshes, lights and emitters | Per-area counts compared with the blueprint |
| Determinism | Generated areas rebuild identically from the recorded seed | Two generations hashed |
| Restoration | Temporary helpers, capture cameras and debug parts are removed; shared global settings match the recorded baseline | Diff of instance paths and settings before and after |

## Reporting

Return each row as pass, fail or not run, with the device, quality level, client count and build used. Keep estimates and plans separate from measurements, and list rows that need a device, a tester or Studio access you did not have.
