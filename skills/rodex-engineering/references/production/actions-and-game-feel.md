# Actions and game feel

Build game feel around a readable, authoritative action contract. Responsiveness comes from clear intent, bounded prediction, coherent movement, contact timing, recovery, and feedback working together. A dramatic effect cannot repair an action that moves twice, hits at the wrong moment, ignores a denied request, or leaves the player unable to read the next decision.

This guide extracts adaptable production methods from the inspected Anime Bros fluid-push archive. It describes observed code and recorded historical checks, then turns them into instructions for a future project. It does not establish the current live game's behavior. The archive's later handoff identifies several runtime mirrors as superseded by v4. See [the complete fluid-push review](../../../../docs/research/anime-bros/FLUID_PUSH_REVIEW.md) for chronology, file coverage, and limits.

## Inputs and decisions before implementation

Read the target project's instructions, architecture, action data, input adapters, movement controller, server request handler, camera, and feedback owners. Establish which systems already provide the following information:

| Input | Decision it enables |
| --- | --- |
| Player task and intended action | What should feel immediate, deliberate, risky, precise, heavy, or evasive? |
| Rig, locomotion, collision and camera conventions | Which axes, body dimensions, attachment positions, and views must presentation respect? |
| Action eligibility and resource rules | Who may start an action, from which states, and at what cost? |
| Startup, contact, release, recovery and cancel windows | What opponents can read and when players regain control |
| Network time, sequence identity and generation identity | How prediction, confirmation, denial, late arrival and replacement stay coherent |
| Supported input devices and safe areas | Which contextual controls, prompts, touch reserves and focus behaviors are needed? |
| Performance and accessibility requirements | How much camera movement, flash, particles and audio can accompany a meaningful action? |

Write a short action sheet before producing poses or effects. Include state requirements; cost; authoritative start time; anticipation; active windows; projectile release; movement impulses and their modes; contact identity; hit response; recovery; permitted transitions; interruption; presentation cues; and cleanup owner. Use the project's existing schema. A cinematic hold and an action's execution clock may be separate phases, but their relationship must be explicit.

**Anime Bros example:** `gameplay/Combat.luau:340` validates action state before starting it, `:382` establishes the cooldown deadline, and `:409` broadcasts cinematic start/execute/release information. Those are a concrete historical contract, not universal durations or a requirement to adopt this game's schema.

## Build the smallest complete action

1. **Define authority and rejection first.** Server checks should cover payload type, finite and bounded values, accepted action names, ownership, alive/state eligibility, resource costs, cooldowns, monotonic sequences, and request rate. Client input is intent. Server-owned outcomes include damage, inventory, meter, cooldowns, progression and saved values. Keep debug conveniences limited to their intended development environment.
2. **Establish one timeline.** Use the accepted server start and any explicit delay to place active windows, movement, animation contact and cues. A late client samples elapsed action time; it should not begin the move from frame zero. Keep any speed conversion in one place so a baked clip is not retimed twice.
3. **Implement the physical outcome.** Specify acceleration, momentum, drift, gravity, jump preparation, ground/air transitions, ledge transitions and collision. Distinguish an impulse added once from velocity held or set over a duration. Test the difference when another impulse or launch happens during the action.
4. **Add bounded prediction.** Predict only what makes input responsive within the established architecture. Match confirmation and denial to the relevant sequence/generation. Undo the denied prediction without cancelling a newer accepted action. Presentation failure should degrade feedback without becoming gameplay authority.
5. **Align the visible action.** Author anticipation, body counterweight, contact, hold and return against the action timeline. The visible limb or tool should reach the intended contact region at the active moment. Preserve planted support and plausible reach. Add feedback only after this relationship is readable.
6. **Separate attempt cues from confirmed outcomes.** Swings, movement streaks and charge belong to attempted execution. Contact bursts, hit sounds, shake, meter and damage response require the authoritative result. A multi-contact move needs explicit victim/contact grouping so persistent overlap does not repeatedly award damage by accident.
7. **Complete interruption and lifecycle behavior.** Handle landing, hitlag, stun, knockout, despawn, phase change, respawn, denial and cancellation. Release motion locks, temporary visuals, sounds, camera and input state. Timers paused by a cinematic must resume consistently.
8. **Inspect the whole decision loop.** Check input to anticipation to contact to recovery to the next action. Repeat at game speed and from an opponent's view. Adjust the narrow responsible layer and recheck the affected action and transition.

Evidence anchors: `Main.luau:27` and `:43` for validation/sequences; `Combat.luau:170` and `:302` for contact grouping; `Motor.luau:575` for motion modes; `SmashClient.luau:295` for late presentation and `:865` for matching denial.

## Server hit detection

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

- **Query space, not `Touched`.** At the server's chosen moment, query a box in front of the attacker's root with `workspace:GetPartBoundsInBox(cframe, size, params)`. It tests bounding boxes, so cylinders, spheres, unions and MeshParts over-reach; use `GetPartsInPart` with a hitbox part, or filter further, when shape matters (Docs). In new code, set `OverlapParams.ExcludeInstances` or `IncludeInstances`; `FilterDescendantsInstances` is documented as superseded (Docs). Area abilities use `GetPartBoundsInRadius` the same way and recheck membership at a bounded cadence.
- **An overlap is a candidate list.** Map parts to character models, then filter: alive, not self, team or safe zone, and facing or obstruction where the design needs them. Apply one hit per model per swing unless the move is authored as multi-hit.
- **Moves are data.** Give each move `{ damage, cooldown, size, offset, window }`; a new move adds no code. Enforce cooldowns per attacker and move on the server, separately from the remote rate limit. NPCs call the same entry point, so player and NPC damage rules stay identical. [CombatHitbox](../../../../roblox/src/server/CombatHitbox.luau) implements this pattern.
- **Long active windows:** query each Heartbeat only while the window is open, keep the per-swing hit set, and key the action with a generation so a late step from an interrupted move cannot apply.
- `CFrame.LookVector` points along −Z (Docs). One reference builder used +Z as forward. Check the offset sign with a visible debug box on an identity-facing and a rotated rig before tuning sizes.
- Start hit-stop at the animation's contact time, not at the server's first overlap (Unverified).
- Damage dummies need a Humanoid, a HumanoidRootPart and finite health, or damage tests pass vacuously (Field note).

Sources: [WorldRoot](https://create.roblox.com/docs/reference/engine/classes/WorldRoot), [OverlapParams](https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams), [CFrame](https://create.roblox.com/docs/reference/engine/datatypes/CFrame), [JJS builder hitbox tutorial](https://www.youtube.com/watch?v=TLIk9DnBjZI&t=1606) (a translucent debug volume placed relative to the torso), `memory_workspace/wiki/roblox/91-shared-references/reference/combat-hit-detection.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/jujutsu-builder-hitbox-branches.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/jujutsu-domain-study.md`.

## Worked timeline: one heavy strike

These values come from a design exercise. Nothing was implemented, balanced or measured (Unverified). `t = 0` is the accepted server start; a rejected request never starts the server action.

| Phase | Time (s) | Server rule |
| --- | --- | --- |
| Start | 0 | Grounded, alive, not stunned, no conflicting action, cooldown ready. The client sends only the action name and a bounded sequence; the server binds its own player and character generation. |
| Travel | 0.08–0.28 | Up to 3 studs forward along the starting facing, applied once by the collision-aware movement owner. A wall may shorten it; root motion and client endpoints add nothing. |
| Active | [0.35, 0.45) | A 4 × 5 × 3 stud box centered 2.5 studs forward. At the first sample with a legal contact, pick one target by forward projection, then a stable server tie-break, then resolve guard. Later candidates cannot replace a committed outcome. |
| Resolve | τ | `miss`, `block`, `hit` (25 damage) or `interrupted`. Interruption before contact yields `interrupted`; after a commit it only ends presentation. |
| Recover | 0.90, or `max(0.90, τ + 0.65)` after a lethal hit | Target death does not wait for the finisher presentation. |

If a server hitch spans the whole window, evaluate it through the bounded-history policy, or fizzle and log. Never fabricate a target position or grant contact silently. Define the order of an interrupt and a contact on the same step before coding.

| Acceptance case | Expected observation |
| --- | --- |
| Rejected or duplicate request | No server movement, damage or contact cue. Replayed results do not repeat damage or feedback. |
| Miss or obstructed target | No damage; normal recovery; the swing stays distinct from confirmed contact. |
| Frontal block | Block feedback, no damage, no lethal treatment. Test boundary angles and turning. |
| One nonlethal target | At most one damage application and one hit cue; recovery ends at 0.90. |
| Lethal target | Damage commits at τ. Disabling the finisher presentation does not change the result. |
| Several candidates or fast movement | The earliest eligible sample wins with stable selection; swept coverage follows the declared policy. |
| Death, respawn, disconnect, competing camera | No stale action stops a newer one, leaves a loop playing, or restores camera or input it no longer owns. |
| Latency, loss, late asset, low effects | Gameplay stays correct, expired one-shots are skipped, and a missing message triggers bounded reconciliation. |

## Event ordering and revisions

These rules are proposals from the same research (Unverified).

- Match acceptance, denial, result and cancellation by server action ID, request sequence and character generation.
- Give every server event for an action a monotonic revision. A result that arrives before acceptance establishes the action once, and a later acceptance cannot restart it. A cancellation that arrives first ends presentation, and a later acceptance cannot restart it either. A delayed committed result may update the outcome record without restarting cancelled presentation.
- Ignore duplicates and obsolete character generations. Reconcile ambiguous order against an authoritative snapshot.
- When an acknowledgment or result is missing, a bounded timeout stops only the matching provisional presentation and requests an idempotent state snapshot. A timeout never creates an outcome.
- Own trails, impacts, sounds, camera leases and visual doubles per action ID and generation, for example with one [Cleanup](../../../../roblox/src/shared/Cleanup.luau) per action. Release them idempotently on completion, interruption, denial and attacker death, respawn or removal. Expected target death after a committed lethal result does not cancel the finish by itself.

## Latency policy

Every option keeps outcomes on the server. Pick one deliberately and record it in the action sheet.

| Policy | Benefit | Cost |
| --- | --- | --- |
| Server resolves against its current simulation; the client predicts the attempt | Fewest rules; responsive input | A moving target can appear elsewhere on the attacker's screen. Measure misses and disagreement. |
| Client reports a candidate; the server validates it against bounded server-recorded history | Accounts for a recently visible position | Needs bounded history and a documented fairness limit. Client target and time are claims. A distance-only check accepts hits through walls. |
| Configured Server Authority with shared predicted simulation | Engine prediction, rollback and resimulation (Docs) | Requires `Workspace.AuthorityMode` set to `Server` and the documented setup. Functions bound with `RunService:BindToSimulation` re-run during resimulation (Docs), so effects, sounds and damage must be replay-safe. Hit and defense rules are still yours. |

Start with server-current resolution. Add history only when multi-client tests under simulated latency show misses that players notice (Unverified). For history:

- Record at a bounded cadence with explicit retention and a per-character generation. Use samples that passed movement validation: a client-owned transform recorded on the server is still client-influenced. [PositionHistory](../../../../roblox/src/shared/PositionHistory.luau) keeps bounded samples with interpolated lookup.
- Evaluate attacker, target, hit shape and obstruction at the same selected time. Never pair an old attacker position with a current target.
- Cap rewind, bound any client-proposed time against the server's action record, and reject when history is stale, discontinuous or implausible. Half the round trip is an assumption, not a one-way measurement. Evaluate past geometry separately instead of moving live characters backward.

Measure with QA's [latency baseline](../../../rodex-qa/references/debugger/guide.md#latency-baseline). Log one shared action ID on attacker, defender and server; record build, device, frame rate, ownership, chosen policy and whether the defender is a dummy or a person. Keep per-trial outcomes and rejection reasons, not only averages. Include legitimate launches and high latency to catch false rejections, then set the rewind cap and fairness limit from those trials.

Sources: [Server authority](https://create.roblox.com/docs/projects/server-authority), [Network Simulator](https://create.roblox.com/docs/studio/network-simulator), [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary), `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/heavy-strike-blueprint.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/combat-networking-study.md`.

## Weapons, projectiles and props

- Kinematic projectiles: move an anchored projectile from a formula each Heartbeat and send clients the server start time so they draw their own copy. In one project, unanchored gravity-cancelled projectiles landed about 18 studs off after 2.5 s; the kinematic version matched ground impacts within 0.3 studs (Field note). Thrown items that should tumble stay physical.
- Blasts: share one radius value across server damage, client VFX and debug volumes, and age them from server time. One project measured a diameter mismatch of at most 0.003 studs this way (Field note).
- Muzzles: a physical muzzle can sit inside a floor or lag on the server. Push an obstructed origin out along the surface normal, validate the client aim point from that origin, and reject non-finite or distant points without spending ammo (Field note). Attach muzzle effects to weapon attachments; keep impacts world-anchored.
- Camera shake: remove the previous offset before applying the next one, so offsets do not accumulate (Field note).
- Reset per-leg state when a projectile turns. A boomerang shared one range counter for both legs, so the return leg ended at once and never hit (Field note).
- Recheck attacker incapacitation on every melee sweep and before a delayed throw release (Field note).
- Props: use `Available → Reserved → Resolving → Broken/Spent → ResetPending → Available`, with release or abort paths from `Reserved` and `Resolving`. Reserve atomically on the server with the action ID and prop generation; only the matching generation completes or resets it. Decide what a losing concurrent attacker gets. Save a trusted intact state before breaking, and restore at most once per generation after a timeout or round reset (Unverified).
- `Debris` has a hardcoded 1,000-item cap, and past it the oldest items are destroyed at once (Docs). Use it only for expendable visuals, never for a lock or restoration deadline, and bound fragment counts.

Sources: [Debris](https://create.roblox.com/docs/reference/engine/classes/Debris), [Heroes environment showcase](https://www.youtube.com/watch?v=gAKIN4k9VPA&t=10s) (prop attacks: watch prop state and aftermath between labeled attacks), `memory_workspace/wiki/roblox/91-shared-references/reference/weapon-systems.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/heroes-environment-study.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/battlegrounds-combat.md` (field notes).

## Make individuality mechanical and visible

Choose a small set of identity dimensions for each actor or tool, then express those dimensions across data and presentation. Useful dimensions include mobility, weight, reach, startup, recovery, aerial control, disjointed reach, precision regions, delayed contacts, sustained area, commitment, and resource pressure. Preserve a common interaction grammar where that helps players learn; vary meaningful consequences and body language.

Compare silhouettes and timing at equal camera scale. If two variants only change hue or damage, consider changing stance, support foot, hand path, reach, strike direction, recoil, release rhythm or recovery posture. Do not copy a fixed roster or add arbitrary variants to fill a count.

**Anime Bros examples:** The inspected fighter files vary short fast contacts, longer narrow reach, slower heavier sword movement, floating mobility, and summoned disjointed shapes. `yuji.luau` separates a first contact from a delayed echo; `luffy.luau` uses extended narrow regions; `zenitsu.luau` uses an anticipation before rapid travel. Their names and abilities are project-specific; the reusable decision is to make rhythm, geometry and commitment agree with the intended identity.

Keep individual variants behind stable event names and APIs. In the archive, animation resolution can select an actor-specific clip while retaining the requested action event (`anim/AnimPlayer.luau:51`). This lets gameplay, UI and effects refer to a stable action without forcing every actor to share a pose.

## Contextual movement and defensive actions

Treat movement skills as decisions with explicit eligibility and outcomes. Separate relocation from invulnerability; a dash should only evade damage if the rules explicitly grant that property. Specify cancel windows, air-use limits, momentum after exit and what a rejected request restores.

For ledges, define geometry, occupancy, grab eligibility, regrab limits, invulnerability changes, climb/roll/jump/attack/drop options, and the timing of horizontal carry. For recovery or surface tech, use server-observed eligibility and bounded input windows. For directional launch influence, bound its contribution and expire it with the relevant launch generation. These are optional patterns for games that need them, not a mandatory Roblox feature list.

**Anime Bros example:** `Config.luau:59` separates dash from invulnerability; `Combat.luau:506` records server tech presses; `Combat.luau:540` checks ledge occupancy. A ledge jump was refined to rise before adding neutral horizontal carry (`Motor.luau:331`; `HANDOFF.md:39`). The practical lesson is to inspect the transition trajectory, not just the final destination.

A movement plausibility guard can reject non-finite positions, off-plane movement or travel beyond an allowance. Describe exactly what it detects and what ownership model it assumes. The archived `MovementGuard.luau:1` explicitly describes a plausibility check, not a full anti-cheat simulation.

## Input, prompts and action availability

Normalize devices into logical held/pressed/released intent, then choose the contextual action using the same state rules the server applies. Clear stale input on focus loss and global release. Make controls usable without relying on hover. Observe held guard, repeat presses, touch release outside a button, and gamepad focus.

Display availability from an authoritative deadline plus a clearly reconciled prediction. Use contextual labels and disabled reasons where they help the player. Keep prompts close to the decision and reserve space for active controls on small screens. Do not let a title, callout or cooldown strip obscure touch targets.

Evidence: `CoreInput.luau:78` clears focus state and `:189` handles release; `Controls.luau:49` changes the contextual defensive action; `Hotbar.luau:85` combines deadline and contextual lock; `Kit.luau:199` measures fit through actual scaling. Archive counts and its phone dimensions are examples, not universal UI targets.

## Critique, completion and handoff

Use a compact matrix covering successful action, rejected action, late confirmation, cancellation, actor removal, both facing directions, ground/air transition, supported devices, reduced motion/flashing, missing optional feedback, and concurrent actions. For mechanics such as multi-hit or projectile travel, include persistent overlap, multiple victims, one-victim deduplication and exit at lifetime. For cinema, include paused timers and return to ordinary input/camera ownership.

Judge each case on observable criteria:

- The input communicates a useful decision and responds within the project's target.
- The visible contact matches the authoritative contact, including delayed and repeated contacts.
- Movement applies once according to its declared mode; support, trajectory and return remain coherent.
- Prediction converges on acceptance or rejection without corrupting a newer action.
- Feedback distinguishes attempts, confirmed outcomes, defensive success and denial.
- Cooldowns, locks, resources and timers remain correct after interruption.
- Relevant devices can perform the action and read availability without occlusion.
- Cleanup removes owned transient state and restores ordinary control.

Handoff the action sheet, changed data/code locations, rig and axis assumptions, event names, exact timing anchors, prediction/rejection behavior, required clips/effects/audio, capture conditions, measured results and unresolved cases. Record historic checks as historic. A source assertion, screenshot, successful load, numerical harness and live playtest prove different things.

The inspected archive records broad numeric and two-client checks, but also leaves audible mix, physical touch/controller trials, low-end performance, continuous motion judgment, latency/ledge contests and competitive balance unresolved (`HANDOFF.md:79`). Do not promote any of those to completed proof.

## Failure traps

| Trap | Corrective production move |
| --- | --- |
| Tuning spectacle before a contact contract exists | Establish authority, timeline and reach, then layer presentation |
| Local animation markers cause gameplay damage | Use markers for cosmetics; confirm outcomes through the existing server system |
| Replaying expired cues after a delayed confirmation | Seek the timeline, discard expired one-shots, evaluate remaining duration and handle denial identity |
| Root motion and gameplay motion both translate the actor | Assign translation to one owner; use visual pose offsets deliberately |
| Every actor uses a recolored generic swing | Vary readable mechanics, support, silhouette and rhythm together |
| Freeze changes only the visible actor | Account for server timers, projectiles, cooldowns, action clocks and restoration |
| Bots bypass player rules | Route bots through the same validated action/movement contract where practical |
| A phone preview proves physical input works | Record viewport fitting separately from device playtesting |
| Numeric pass becomes a balance claim | Review player decisions, counterplay and long-term outcomes separately |
