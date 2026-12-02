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
