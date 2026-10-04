# Animation, VFX and cinematics

Make motion and spectacle explain the action. Start with contact, support, silhouette and timing; compose the camera, effects, sound and typography around that readable center. Inspect the assembled result in the intended game view before expanding the library.

This guide generalizes the observed fluid-push production archive. Source references below are relative to `projects/anime-bros/fluid-push/`. Reports are historical records, screenshots are static visual evidence, and implementation is not proof that every behavior was seen in play. The later handoff marks several runtime mirrors as superseded. Read [FLUID_PUSH_REVIEW.md](../../../../docs/research/anime-bros/FLUID_PUSH_REVIEW.md) for complete scope and chronology, and [ACTIONS_AND_GAME_FEEL.md](../../../rodexbot-engineering/references/production/actions-and-game-feel.md) for authoritative action contracts.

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
