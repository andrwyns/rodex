# Animation, VFX and cinematics

Make motion and spectacle explain the action. Start with contact, support, silhouette and timing; compose the camera, effects, sound and typography around that readable center. Inspect the assembled result in the intended game view before expanding the library.

This guide generalizes the observed fluid-push production archive. Source references below are relative to `projects/anime-bros/fluid-push/`. Reports are historical records, screenshots are static visual evidence, and implementation is not proof that every behavior was seen in play. The later handoff marks several runtime mirrors as superseded. Read [FLUID_PUSH_REVIEW.md](../../../../docs/research/anime-bros/FLUID_PUSH_REVIEW.md) for complete scope and chronology, and [ACTIONS_AND_GAME_FEEL.md](../../../rodex-engineering/references/production/actions-and-game-feel.md) for authoritative action contracts.

## Inputs and production decisions

Collect the authoritative action sheet, current rig and tools, attachment and axis conventions, collision/ground rules, cameras and aspect ratios, UI/control reserves, asset provenance, existing animation/effect/audio APIs, accessibility settings and performance targets.

Decide which elements communicate each beat. For example, a charge may use a low supported pose and gathering shape; a release may use a brief extension and decisive silhouette; impact may add confirmed feedback; recovery should return control without lingering visual ambiguity. Choose a distinct shape and motion vocabulary for each actor or action family. Hue alone is weak individuality.

Resolve ownership before authoring:

| Concern | Required owner/contract |
| --- | --- |
| Root travel and gameplay hit | Existing authoritative movement and combat systems |
| Body articulation | Animation system with clear joint/layer competition rules |
| Attempt and contact effects | Separate timeline cues and server-confirmed outcome events |
| Cinematic virtual actor | Local presentation clone, never a gameplay substitute |
| Camera | Explicit override, update order and return to ordinary camera |
| Title and HUD suppression | Known GUI owner, saved prior state and restoration |
| Audio | Voice lifetime, segment start/end, mix level and interruption policy |
| Temporary assets | Creation, reuse, cancellation, cleanup and identity |

Preserve established APIs and data formats when they can express the requested work. A procedural pose library, published animations and an existing animation editor are different production choices. The archive's custom R15 motor-pose player was a prototype approach that avoided published Animation assets; it is not a universal Roblox requirement (`anim/AnimPlayer.luau:3`).

## Step 1: prove the pose and contact

Author a few representative actions before generating all variants. Sample anticipation, contact, maximum extension, recovery and loop seams. Use the actual rig's rest joints and dimensions. Define whether coordinates are root, limb, tool, world or screen space and document the conversion.

Build the visible mechanics from support outward: support foot and root balance, hips and torso counter-rotation, shoulders, arms/tool, then secondary follow-through. Preserve reach limits and avoid stretching an unmodified joint beyond what the rig can perform. For a fixed tool weld, phrase motion as presentation of the held tool; actual sheathing or finger articulation requires the rig and attachments to support it.

Align contacts to authoritative seconds. For repeated contacts, inspect every intended peak rather than scaling a single jab into a slower heavy action. Keep gameplay root travel separate from visual pose offsets.

**Anime Bros example:** `anim/Forge.luau:130` clamps two-bone reach; `:157` solves body/tool/foot poses from rig geometry. `Set_combat.luau:54` authors heavier actions separately and `:71` handles repeated contacts. `Set_shared.luau:1` assigns root translation to gameplay. These support a production method; they do not prove perfect anatomy in every archived clip.

When importing an animation, record the source, permissions and selected material. Retarget and retime deliberately. Preserve useful authored content while replacing conflicting support or torso work if needed. In the inspected toolbox adoption recipe, a source contact was retimed and arm motion blended with a newly authored planted lower body (`AdoptToolbox.luau:24`, `:33`).

## Step 2: bake and integrate a maintainable library

Choose sample rate and representation based on visual need, storage, evaluation cost and editing workflow. Preserve only useful tracks, stable action names, duration, loop flag, markers and provenance. Keep authoring tools outside the shipped runtime.

Integrate base locomotion, action layers, blending, facing and freeze with one clearly owned joint update path. Account for existing Animate/controller behavior. Restore original joints and connections on destroy. A missing variant should degrade safely; do not permanently cache a miss that prevents late replicated content from being recognized. Preserve event identity when resolving a variant.

Seeking must sample the current pose without replaying historical markers. Freeze should stop time and related fades consistently. Validate clip length, finite transforms, loop seams, marker ordering and action/contact mapping against the actual production data.

Evidence: `Forge.luau:258` bakes uniform tracks, `:278` compresses constant ones and `:309` builds anchored preview rigs. `AnimPlayer.luau:315` avoids caching missing content; `:759` bounds start time; `:771` skips old markers; `:1080` destroys idempotently. `MoveAnims.luau:1` identifies clips baked in seconds without a second legacy retime. The recorded 281 clips and 257,313 assertions are historical coverage for this project, not a future library quota or a current pass.

## Step 3: assemble effects as purposeful layers

Create a hierarchy of visual evidence: primary silhouette, contrast/rim, directional travel, contact accent, particles, light and optional screen grade. Each layer should have a purpose and a visible time interval. Use opacity, material value and negative space to keep the primary shape legible against the real scene. Check bloom and background brightness before adding more intensity.

Create a small reusable template vocabulary with bounded attributes for offset, start/end scale, delay, duration, transparency, travel, rotation, face anchoring, repeat, pulse and orbit. Keep special shapes as data or narrow builders rather than duplicating the runtime player.

Respect local axes and facing. A wing, coil, slash or ghost stack that looks correct in world coordinates may be edge-on in the game camera. Review both facing directions and the view plane. Keep text readable when graphics mirror.

For borrowed models, adopt only the required visual descendants; remove scripts, humanoids, joints, unsafe interactions and unselected audio as appropriate. Mark provenance and retain asset dependencies. A loaded asset is not evidence of permission, quality or correct assembly.

**Anime Bros examples:** `vfx/Builder.luau:39` maps source mesh axes before scaling; `:74` stores layer motion attributes. `Build_sukuna.luau:8` composes a thin bright cut, delayed dark gap and colored residue. `BuildRoster.luau` uses stretched shapes, ribbons, forks and summoned silhouettes for different actions. `cine/UltimateEffects.luau:483`, `:506` and `:758` correct large forms to the side-view plane. Adapt the method to the project's own visual language; do not reproduce these attacks as a universal checklist.

Keep the attempt timeline independent from confirmed contact. Derive cue times from action data when practical; use contact indices or groups for distinct hit accents. Projectile visuals follow authoritative projectile identity, origin and lifetime. During a cinematic handoff, end the staged orb or shape when the real projectile starts, so the viewer sees one flight.

The archive's overlay builder reads move contact/release data and serializes presentation separately (`vfx/BuildOverlay.luau:19`, `:31`). Its verification snapshot explicitly predates final contact refinements (`vfx/verification.json:123`); the final overlay is `MoveVfx.luau:2`.

## Step 4: bound reuse, sound and accessibility

Position pooled effects before parenting them into the world; clear old trails and particles so a reused clone does not smear across the map. Reset all per-play fields. Use generation identity for handles and delayed callbacks so an older stop cannot affect a newly reused voice or effect. Stop loops, release references and disconnect the shared update when idle.

Set budgets for concurrent effects, particles, lights, sounds and lifetime. Expose quality and reduced flashing/motion settings through the project's existing settings flow. Lower particle density while preserving directional silhouette and contact meaning. A cap is a mechanism to inspect, not proof of a suitable device budget.

**Anime Bros example:** `vfx/VFX.luau:38` declares pool/active/emission limits; `:269` explains unparented pooled clones; `:705` bounds scale; `:790` guards returned handles by generation; `:902` exposes freeze, quality and flash controls. `SFX.luau:213` prevents an old delayed segment stop from stopping a newer reused voice; `:284` clears one-shots separately from music. Historical caps and segment lengths must be retuned for the next project.

Listen to the actual mix. Check transitions, overlap, repeated contact, distance and stereo cues, clipping, fatigue and settings response. Preload callbacks show retrieval, not a good mix. The archive records sound loading but explicitly lacks an audible mix assessment.

## Step 5: stage a cinematic and return cleanly

Write a beat sheet linking anticipation, execution, release, aftermath and camera return to the action contract. For each shot, specify the readable body feature, effect silhouette, focus, framing, duration and transition. Distinct shot rhythms should follow action identity; use close frames only when they reveal useful pose or expression.

If a local clone is needed, sanitize it, attach a presentation pose controller and use the actual actor context. Stage from the actor's real height; determine whether relevant ground is available before adding floor-dependent art. Hide only intended original visuals/GUI state and save their prior values.

Use an absolute elapsed clock and explicit lifetime. Refuse duplicate or expired packets. Late arrival should sample the current pose, title, camera and effect state. Decide which one-shot bursts and audio to skip. Pure pose sampling does not automatically make particle history deterministic: inspect late arrival separately.

Take camera control after the base camera's ordinary update; constrain obstruction, floor penetration, aspect and scene bounds. During return, blend toward the live camera/actor. At handoff, restore the original actor and GUIs, retarget surviving effects to live attachments, then destroy the clone. Make cancellation and removal restore the same ownership.

Evidence: `cine/UltimateDirector.luau:254` performs handoff; `:292` restores on cancel; `:309` handles payload lifetime/identity; `:353` checks ground; `:428` orders the override after the core camera; `:435` hands off; `:455` blends return. `UltimateEffects.luau:102` supports rebinding, `:644` guards late audio, and `:800` owns cleanup. Some threshold-based particle bursts remain stateful; do not claim all late cosmetic cues were proven to seek perfectly.

**Anime Bros example:** The recorded projectile contract required an execution-relative release at 1.25 seconds, facing-relative origin and one authoritative flight (`HANDOFF.md:35`). Its exact dimensions/speed are a project example. The reusable instruction is to align cinematic release, live projectile creation, pose contact and camera return.

## Paired-rig strikes and ultimates

Use this section for two-character finishers, grabs and ultimates that stage live player rigs. Evidence labels: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed rule, prove it in Studio.

### Map the authored origin to the runtime anchor

Author both rigs together in one scene around a recorded origin `A`, with an agreed facing, scale and ground plane. Store each rig's root offset from `A`. At runtime pick `R`, the world transform that corresponds to `A` (a validated action anchor, not just the attacker's root if the attacker was offset from `A` when authored), then place each rig at:

```luau
local defenderWorld = R * A:ToObjectSpace(B)
```

where `B` is the authored defender root. Decide whether `R` is fixed at commit or follows a moving anchor. Transform exported camera frames through the same mapping. Test differing avatar heights so contact and floor clearance still hold (Unverified).

### Server-time presentation clock

The server validates the move, commits the participants and sends a sequence ID plus an accepted start time from `workspace:GetServerTimeNow()`, the client's estimate of server time (Docs). Each client computes elapsed time on receipt, seeks to the current pose, skips expired one-shots and never replays old contact markers. Two start messages do not give frame-perfect sync; measure start offsets in the real game. If the project uses the rollback server-authority model, follow its simulation-time rules for core logic and keep this clock for presentation only.

For animation replication, the `Animator` must be created on the server; see [Scripted avatar animation](../polish/guide.md#scripted-avatar-animation). A purely local presentation double does not need to replicate. Play each actor's clip from exactly one owner so two copies never compete.

### Live-rig pitfalls

A developer's two-player finisher drifted between server and client positions because of ownership, physics forces and the character controller (Field note). Their fix staged on the server and enforced position on each client. Before copying that approach:

- Do not destroy every force under a rig. Knockback, vehicles and accessibility aids may own them. Release only state this action created.
- Anchoring a lone assembly moves its ownership to the server; unanchoring returns it to automatic handling. Capture and restore the prior ownership policy instead of assigning it to a fixed player.
- Do not stop every playing track or overwrite collision groups without saving the prior state; an older cinematic must not undo a newer owner.
- `AnimationTrack.Stopped` fires when the track finishes, while its fade-out can still move the rig; `Ended` fires once it moves nothing (Docs). Treat complete, cancel and timeout as separate outcomes keyed by action ID, and make cleanup idempotent.
- A wait for a positional condition needs a deadline and a failure path, or death or a missing limb leaves the sequence pending.

### Interrupt at every stage

Run this matrix on two Studio clients plus the server, recording positions, track state and ownership before and after:

| Interrupt point | Expected server result | Expected presentation |
| --- | --- | --- |
| Before staging | No damage, no lock | Predicted windup removed |
| During attacker clip | Damage policy for the interrupted move | Both rigs released, tracks stopped |
| During defender clip | Same | Victim reaction or release, no frozen pose |
| At the nominal contact | Damage applied once or not, by policy | One contact cue or none |
| During release | Damage already final | Camera, controls and collision restored |

Repeat with either rig removed, another system changing collision or movement, a character carrying unrelated forces, and two cinematics overlapping (Unverified). A screenshot of aligned rigs does not prove resources were restored.

### Board an ultimate in four shots

1. **Establishing wide:** arena, both participants, screen direction.
2. **Contact or reaction close-up:** the pose that shows what happened to the target.
3. **Impact treatment:** a brief flash, graphic insert or tint, replaceable and optional.
4. **Exit wide:** the aftermath, restoring spatial orientation before control returns.

Keep silhouettes and screen direction readable across palette changes. Branch variants can share shots 1 and 2 and differ at 3; give each its own miss, block and interrupt behavior. Offer a reduced-flash version that still shows the result. An arena-looking final shot does not prove input or camera returned (Unverified).

### Camera lease and restore

- Save `CameraType`, `CameraSubject`, `FieldOfView` and any other property you change before taking the camera.
- In `Scriptable` mode, the default scripts no longer update `Focus`; set it every frame at `Enum.RenderPriority.Camera` alongside `CFrame` (Docs). `Focus` tells the engine where to prioritize detail such as lighting; it does not aim or move the camera (Docs).
- Restore only if this sequence still owns the camera.
- If the saved subject was destroyed by death or respawn, restore to the current character's humanoid instead.
- Handle a missing actor and an overlapping cinematic by aborting cleanly.

### Scope views per viewer

Send close participant shots only to the participants and a simpler world-space cue to relevant bystanders, so other fights stay playable. For area ultimates, define who qualifies, whether entering or leaving changes membership and what simultaneous casts do. A late joiner or a player who streams in gets the current state and remaining duration, not a replay of old one-shots (Unverified).

### Presentation regression checklist

Community update logs from battlegrounds games report these presentation bugs and settings (Unverified). Run each as a check:

- Screen shake duration or strength changes with frame rate.
- Footsteps or loops stack after rapid state changes, respawn or interrupted locomotion.
- Flash, impact-frame, cutscene and custom-camera toggles change mid-sequence without leaving the camera stuck.
- An essential cue (wake-up attack, counter readiness) is confused with optional spectacle; test it muted and with reduced effects.
- Ultimate music too quiet or too loud for nearby players; dialogue and spectator awareness masked.
- Volume sliders miss new sounds or reset on respawn; low-effects mode removes readability.
- A decorative afterimage confuses opponents; consider showing it to the attacker only.
- Visible telegraph disagrees with the hitbox window at high latency.
- Counter state shown by color alone, or its cue arrives late and never expires.
- Stale effect objects flash into a later action after an air-to-ground transition.
- Effects linger after a counter; the camera breaks when respawning mid-attack.

For each move record action ID, participant and bystander views, server outcome, presentation settings, audio scope, cancel owner and cleanup result.

Sources: [CFrame](https://create.roblox.com/docs/reference/engine/datatypes/CFrame), [Workspace:GetServerTimeNow](https://create.roblox.com/docs/reference/engine/classes/Workspace#GetServerTimeNow), [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator), [AnimationTrack.Stopped](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack#Stopped), [Camera](https://create.roblox.com/docs/reference/engine/classes/Camera), [network ownership](https://create.roblox.com/docs/physics/network-ownership), [Synchronized Two-Player Animations in Roblox](https://kareemdev.co/blog/two-player-rig-sync), [Ultimate Battlegrounds showcase](https://www.youtube.com/watch?v=Lkshv3m0naM&t=110s), [Ultimate Battlegrounds variants](https://www.youtube.com/watch?v=RzpTaRtm-WQ&t=14s), [Heroes Battlegrounds update log](https://heroes-battlegrounds.fandom.com/wiki/Update_Log); `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/paired-cinematic-production.md`, `ultimate-cinematic-study.md`, `ultimate-cinematic-variants.md`, `jujutsu-domain-study.md`, `historical-presentation-regressions.md`. For sound in these sequences, see [Combat audio](combat-audio.md).

## Step 6: fit titles around the performance

Treat titles as one part of composition. Decide which actor/effect region and controls must remain clear. Use measured safe areas rather than treating a fixed percentage as universal. Choose size, typography, texture, geometry and entry/exit rhythm that reinforce the action identity. Preserve reading direction when other graphics mirror.

Build title elements once and evaluate from external elapsed time. Size the longest visible text at the smallest intended viewport. Account for ancestor scale, rotation, actual text fit, clipping, screen insets, reserved controls and resize. Inspect entry and exit sweeps, not only a landed frame. Reduced motion should remove displacement/ghosting while preserving identification.

A fit test must inspect effective visibility, including text/stroke transparency and ancestor visibility. A hidden label collapsed for an entrance can report non-fitting text without presenting a player-visible fault. Filter hidden elements, then still test every visible phase and the landed name.

**Anime Bros example:** The final margin title report reserves a central actor region and bottom controls (`titles/REPORT.md:18`) and uses actual ImageLabels for preload checks (`:22`). A first two-client run reported a Sukuna title clip. The probe and report showed a fully transparent collapsed label at alpha 0.4386; the visible-name test was corrected and rerun (`REPORT.md:43`; `sukuna-hidden-fit-probe.json`). That chronology supports diagnosing the test before changing production geometry.

The large `titles-alt/UltimateTitles.cutscene-alt.luau` explores mirrored side columns, letter motion and portrait cut-ins. No accompanying record proves that alternate was installed or accepted. Preserve it as an explored design option; do not combine its larger coverage with the final margin-title evidence.

## Inspection, completion and handoff

Inspect in increasing cost order: static representative poses and silhouette; fixed-age effects in the real camera; moving assembled actions; multiplayer/late/cancel cases; supported physical devices and performance; audible mix. Use the smallest useful repeatable preview, clean its clones/helpers afterward, and record actual view, time, facing, viewport and settings.

Critique one visible failure at a time: actor swallowed by effect, shape edge-on, weak contrast, wrong timing, unclear motion direction, unsupported pose, title occlusion, duplicate projectile, or dirty return. Refine the responsible pose, axes, material, layer, cue or frame. Recapture under comparable conditions.

Completion requires readable contact and action rhythm, distinct intended identities, safe areas through the whole visible timeline, consistent facing/airborne behavior, bounded lifecycle, correct late/cancel behavior, restoration of camera/actor/UI, verified dependencies and evidence matched to its actual scope. A fixed-age mesh grid proves composition at sampled ages; it does not prove live particles, sound, responsiveness or low-end performance.

Handoff the rig/axis conventions, action timing links, clips/markers, effect templates and provenance, sound segments, shot/return ownership, safe-area assumptions, settings behavior, exact preview conditions, cleanup inventory and open limitations. The five inspected archive PNGs show static compositions only. The final historical frame p95 was roughly 68 ms for both shared Studio clients; it does not establish shipping performance or an improvement over the unequal first run (`HANDOFF.md:62`).
