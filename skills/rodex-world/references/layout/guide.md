# Layout, scale and collision

Use this topic to size and compose a playable space: character metrics, door, corridor and jump dimensions, landmarks and sightlines, spawn safety and collision settings by role. Record the chosen values in the [room blueprint](../world-building/references/room-blueprint.md) and prove them with the [acceptance checks](../world-building/references/acceptance.md).

Labels: (Docs) Creator Docs, verified 2026-12-13; (Unverified) starting value, technique or derivation not measured in Studio for this guide.

## Measure the controller first

Read the place's real values before sizing anything; games often change them. These are the engine defaults.

| Value | Default | Notes |
| --- | --- | --- |
| Walk speed | `StarterPlayer.CharacterWalkSpeed` 16 studs per second | Thumbsticks can move slower than this (Docs) |
| Jump mode | `CharacterUseJumpPower` true, so `CharacterJumpPower` 50 (0 to 1000) applies | Jumps also depend on `Workspace.Gravity` (Docs) |
| Jump height | `CharacterJumpHeight` 7.2 studs, used only when `CharacterUseJumpPower` is false | (Docs) |
| Gravity | `Workspace.Gravity` 196.2 studs/s² | (Docs) |
| Climbable slope | `CharacterMaxSlopeAngle` 89° | By default humanoids climb almost any slope; lower it if slopes should block or slide (Docs) |
| NPC path agent | `AgentRadius` 2, `AgentHeight` 5, `AgentCanJump` true | Spaces lower than `AgentHeight` are non-traversable (Docs) |
| Avatar body size | Roblox body validation allows a total of 1–8 studs wide, 4–10 long and 0.5–4 deep | Applies to Normal, Slender and Classic scales; the experience's avatar settings decide what actually spawns (Docs) |
| R15 height | `(0.5 * RootPart.Size.Y) + HipHeight` | (Docs) |
| R6 height | `LeftLeg.Size.Y + (0.5 * RootPart.Size.Y) + HipHeight` | Avatar Settings puts classic-style avatars at around 5 studs tall and humanoid proportions at 6 to 6.5 (Docs); the R6 rig's 4-stud arm span is Unverified, so measure your StarterCharacter |

Derived jump estimate: if `JumpPower` acts as the initial upward speed, 50 under 196.2 gravity rises about 6.4 studs and stays airborne about 0.51 s, covering about 8 studs flat at walk speed (Unverified). Roblox's greybox tutorial instead calls the default jump height 5 studs, and `JumpHeight` defaults to 7.2. Treat all three as hypotheses: measure apex height and longest flat gap with the real character, camera and input on each target device, then design from the measurement.

## Starting dimensions

| Feature | Starting value | Basis |
| --- | --- | --- |
| Doorway and hallway, two players passing | 10 studs wide | Roblox's greybox tutorial keeps every doorway and hallway at least 10 studs wide so two users can pass at once (Docs) |
| Wall that must not be jumped | 10 studs tall, and above your measured apex plus a margin | The same tutorial keeps walls at least 10 studs tall (Docs) |
| Single-file door, default-scale avatars | At least 2 × `AgentRadius` clear (4 studs), better 6; height above the tallest allowed avatar plus headroom | Pathfinding defaults and body limits above (Unverified) |
| Ceiling and crawl spaces | Above `AgentHeight` where NPCs path; above the tallest allowed avatar where players go | (Unverified) |
| Required jump | At most about 75% of measured maximum height and distance | Leaves room for latency, touch input and imprecise takeoff (Unverified) |
| Optional or skill jump | Up to about 90% of measured maximum | Never on the critical path (Unverified) |
| Third-person camera space | Keep corridors and ceilings wide enough that the default camera does not clip walls during turns | The tutorial sizes spaces partly so the camera can maneuver safely (Docs); measure in play (Unverified) |
| Grid | Snap blockout to a consistent increment (the tutorial uses 5 studs and 90°) | Keeps joins clean and sizes comparable (Docs) |

If the experience allows large avatar scales, either test doors and vents with the largest allowed avatar or constrain avatar scale in the experience settings. Record which you chose.

## Composition

| Tool | Do | Check |
| --- | --- | --- |
| Landmarks | Give each region one tall, unique silhouette visible from spawn and key junctions | From each junction a player can name where they are and point to a landmark |
| Sightlines | Control them with elevation changes and occluders; break long lanes in combat areas, open them toward objectives elsewhere | Roblox's greybox tutorial uses peaks and valleys to decide where players can see each other (Docs) |
| Orientation colors | Give key areas distinct placeholder colors or materials during greybox | The tutorial applies placeholder colors so a player can deduce their location from any visible color (Docs) |
| Focal hierarchy | One primary focus per view, secondary discoveries, intentional empty space | See [world composition](../production/world-composition-and-assets.md) |
| Affordances | One consistent language for walkable, climbable, breakable, hazard and interactable surfaces | A new player predicts which surfaces they can use |
| Rhythm | Alternate tension and quiet; place rests before and after hard sections | Pacing matches the brief on a playthrough |
| Scale cues | Doors, rails, stairs and props sized to the measured character | A reference character stands in every capture |

Genre emphasis (Unverified starting points):

| Genre | Prioritize |
| --- | --- |
| Obby or platformer | Jump metrics from measurement, readable edges and safe checkpoints, no ambiguous surfaces |
| Shooter | Lanes, cross lanes and combat pockets, cover spacing, broken long sightlines, fair spawns (the greybox tutorial's three-lane layout) |
| Simulator or tycoon | Short routes between loop stations, readable zones, room to grow, low part count per plot |
| Horror or exploration | Controlled sightlines, landmarks for orientation in the dark, routes that never depend on shadow alone |
| Open world or vehicles | Long sightlines kept clear, landmarks at distance, roads wider than vehicles, streaming-friendly regions |

## Routes and spawns

- Draw the critical path first, then loops and shortcuts. Every dead end should reward or explain itself.
- Spawn on flat, collidable ground with clear headroom, away from hazards, kill planes and moving parts.
- Give team spawns cover from enemy lanes and more than one exit; the greybox tutorial gives each spawn zone two exits (Docs).
- Keep respawn points inside the area that streams in first, or rely on predictive streaming's spawn pre-fetching; see [streaming-aware layout](../streaming/guide.md).
- Place a recovery route from every fall area back to the path, or a checkpoint before it.
- Mark exclusion zones (routes, spawns, doors, prompts) before scattering props; see [procedural placement](../procedural/guide.md).

## Collision by role

| Role | `CanCollide` | `CanTouch` | `CanQuery` | Notes |
| --- | --- | --- | --- | --- |
| Floor, wall, structure | true | false unless a script uses `Touched` | true | Turn `CanTouch` off where no handler consumes it (Docs, performance) |
| Collision proxy for a detailed mesh | true on the invisible proxy | false | true if raycasts or prompts should hit it | Render mesh: `CanCollide` false, Box fidelity; probe it as in the [room blueprint](../world-building/references/room-blueprint.md#collision-proxies-and-sloping-lots) |
| Decoration and scatter | false | false | false | Spatial queries never include parts with `CanQuery` false (Docs) |
| Touch trigger volume | false | true | false unless queried | `Touched` still fires with `CanCollide` off (Docs) |
| Invisible blocker | true | false | true (forced) | `CanQuery` takes effect only when `CanCollide` is false, so a blocking part is always queryable; exclude it with `RaycastParams` or collision groups (Docs) |
| Moving door or platform | true | as the handler needs | true | Keep the assembly small; see streaming |

- Parts with both `CanTouch` and `CanCollide` off skip part-to-part collision work but can still be hit by raycasts and overlap queries. (Docs)
- An unanchored part with `CanCollide` off can fall out of the world and be removed at `Workspace.FallenPartsDestroyHeight`. Anchor static scenery. (Docs)
- `CollisionFidelity` from cheapest to most expensive: Box, Hull, Default, PreciseConvexDecomposition. A non-colliding mesh still keeps collision geometry in memory, so give it Box or Hull. Small anchored parts are generally safe at Box. (Docs)
- Collision groups make parts pass through each other entirely; with `Workspace.TouchesUseCollisionGroups`, non-colliding groups also ignore touch events. (Docs)

Sources: [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid), [StarterPlayer](https://create.roblox.com/docs/reference/engine/classes/StarterPlayer), [Workspace](https://create.roblox.com/docs/reference/engine/classes/Workspace), [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [Character body specifications](https://create.roblox.com/docs/avatar/character-bodies/specifications), [Greybox your environment](https://create.roblox.com/docs/tutorials/curriculums/environmental-art/greybox-your-environment), [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart), [Collisions](https://create.roblox.com/docs/workspace/collisions), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve).
