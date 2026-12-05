# Assemblies, constraints and network ownership

Use this topic when a mechanic moves parts physically: doors, crates, vehicles, held tools, knockback, teleports and launched characters. Decide first whether the mechanic needs simulation at all. Then inspect its assembly, collision, control and ownership separately.

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

## Assemblies and anchoring

- An assembly is one rigid body. A force on any member acts on the whole assembly, and `ApplyImpulse` acts at its center of mass (Docs). A Model is only a container; it does not weld disconnected parts.
- Joints that build assemblies work only in Workspace or a WorldModel (Docs). An asset that looks right in storage can fall apart when inserted if its welds were never active.
- Anchoring one part implicitly anchors its whole assembly. Anchoring two parts splits the assembly, and a weld between the two anchored pieces deactivates (Docs). Inspect the assembly root and anchored state before raising forces on a mechanism that will not move.
- Setting assembly velocity directly can produce unrealistic motion. Prefer a `LinearVelocity` or `VectorForce` constraint, or `ApplyImpulse` for an instantaneous change (Docs).
- Match collision to gameplay contact, not render detail. A simple collision proxy reduces cost and snagging.

## Choose a mover

| Need | Mover | Note |
| --- | --- | --- |
| Hold a velocity, such as a dash or conveyor | `LinearVelocity` | Distinguish velocity held for a duration from an impulse added once. |
| Push with a force, such as thrust or wind | `VectorForce` | Account for assembly mass. |
| Move toward a goal position | `AlignPosition` | Responsiveness and max force set how hard it pulls. |
| Hold an orientation | `AlignOrientation` | Check attachment axes first. |
| Mechanical connection | Hinge, spring, rope and similar constraints | Joint limits can block a pose no torque will reach. |

A wrong attachment orientation looks like a tuning failure. Show constraint visualization and check attachment frames before changing gains.

Damping below 1 overshot in one project. Raising a held tool's damping from 3 to 6 cut its swing from 11.53° to 0.245° (Field note). These numbers depend on the rig; use them only as a starting point.

## Ownership is not permission

- Anchored parts are always server-owned and their ownership cannot be changed. Unanchored parts near a character are likely to be assigned to that client automatically, depending on proximity and the client's hardware (Docs).
- `SetNetworkOwner(nil)` gives an unanchored assembly to the server; anchored parts cannot take an owner, so check `CanSetNetworkOwnership` first (Docs).
- A client that owns an assembly controls its physics, and the server cannot verify those calculations (Docs). Validate damage, rewards, race completion and pickups with server rules, never with a single contact or `Touched` claim.
- A vehicle needs deliberate driver ownership. With default rules, a passenger who sits first owns the whole vehicle and the driver's input lags (Docs). Assign ownership to the driver on entry and restore automatic ownership on exit.
- Forcing everything to the server costs server time and makes interactions less responsive. Server ownership of an NPC root is usually right; for a player-carried object, test the jitter before choosing it.
- The client simulates its own character, so server hit windows for client-owned movement need the rules in [networking](networking/guide.md).

## Moving models and characters

- Move a welded assembly once, through its model's pivot. Moving each welded part applied the delta repeatedly: 1117 studs of error against 0.00016 for one `PivotTo` in an isolated repro (Field note).
- A model with a `PrimaryPart` pivots around that part (Docs). In a game whose characters used `Head` as `PrimaryPart`, teleports landed 1.5 studs low (Field note). Preserve the root offset:

```lua
character:PivotTo(destination * root.CFrame:ToObjectSpace(character:GetPivot()))
```

- Guard directions before building a CFrame from them. A zero-length joint direction produced NaN CFrames and all 13 parts vanished with no console error (Field note). Check the length and fall back to the parent rotation.
- A bone's inherited `WorldCFrame` returns the un-transformed position (Docs). Read `TransformedWorldCFrame` for the animated pose.
- Server-authorized teleports, knockback and launch pads are legitimate fast movement. Movement validation must allow them; see [actions and game feel](production/actions-and-game-feel.md#latency-policy).

## Test checklist

1. At rest, at maximum intended speed, and during entry and exit.
2. Competing interactions: two players grab, push or ride the same assembly.
3. Respawn, despawn and ownership change in the middle of motion.
4. Collision bounds and self-collision, with the debug view on.
5. Two clients under simulated latency, then representative hardware. Record jitter, penetration, unintended impulses, blocked recovery, and whether authoritative outcomes stay valid.

Sources: [Assemblies](https://create.roblox.com/docs/physics/assemblies), [Mover constraints](https://create.roblox.com/docs/physics/mover-constraints), [Network ownership](https://create.roblox.com/docs/physics/network-ownership), [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart), [Model](https://create.roblox.com/docs/reference/engine/classes/Model), [Bone](https://create.roblox.com/docs/reference/engine/classes/Bone), `memory_workspace/wiki/roblox/91-shared-references/reference/mechanics-physics.md`, `memory_workspace/wiki/roblox/91-shared-references/reference/weapon-systems.md`.
