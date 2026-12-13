---
name: rodex-art
description: Use when Roblox work concerns look, sound and feel, including scene composition review, lighting, VFX, particles, game audio including mixing, music, spatial sound, UI and ambience sounds and combat sound cues, animation including R6 combat techniques, a clip library and mocap retargeting, R15 rigs and animation playback, IK and procedural layers, rigs, cinematics, camera shake or framing, showcase captures and polish.
---

# Rodex Art

Choose review, implementation or showcase mode explicitly. Derive visual
identity from genre, player intent and the project's direction. Presentation
should make gameplay readable and satisfy the device budget.

## References

| Mode/topic | Read |
| --- | --- |
| Palette, focal hierarchy, scale, negative space, readability | [Art direction](references/art-direction/guide.md) |
| Read-only scene review and showcase capture | [Review/capture contract](references/art-direction/references/review-and-capture.md) |
| VFX, audio, animation, rig, camera and lighting implementation | [Polish](references/polish/guide.md) |
| Authored action identity, pose/contact, layered VFX, cinematic handoff, paired-rig strikes and ultimates | [Animation, VFX and cinematics](references/production/animation-vfx-and-cinematics.md) |
| Particle emitters, effect layering, flipbooks, texture pipeline (After Effects, Blender), emitter tricks, playback scripts, recipes and replicating VFX to other players | [VFX recipes and replication](references/production/vfx-recipes.md) |
| Rebuilding, studying or remixing existing effects as data: 83 captured pack templates with texture slots, a per-layer catalog, recurring emitter patterns, archetypes, capturing your own pack with `VFXSpec` | [VFX template library](references/production/vfx-template-library.md) |
| Game audio: Audio API versus legacy `Sound`, mix buses and ducking, player volume settings, spatial rolloff and occlusion, adaptive music and crossfades, UI, ambience and footsteps, voice budgets and cleanup, upload limits and asset privacy, accessibility, acceptance checks | [Game audio](references/production/game-audio.md) |
| Combat sound: cue sheet, six-phase cue table, audio graph and legacy Sound pitfalls, mixer-clock scheduling, punch layering, mix checks | [Combat audio](references/production/combat-audio.md) |
| R6 walk, run, idle, jump, punch, kick, weapon swing and knock-back, rigid limbs posed about their sockets, held and breathing idles, AUT-style stand poses, floating stand attacks (approved stand punch recipe: leg position, pull-back, reach), Studio or Blender keyframing, blocking key poses, spacing and easing, tucked limbs for implied knees and elbows | [R6 animation](references/production/r6-animation.md) |
| Video references and per-type lessons for R6 animation; study them before authoring a move and add new ones | [R6 reference library](references/production/r6-reference-library.md) |
| Approved R6 clips as editable key-pose data: idle, walks, guarded walk and sprint, run and run stop, jump, float, block, combat idle, four dashes, hit reactions, guard break, punches, uppercut, side kick, sword cut and spin slash with grip, a paired clash; starting a new clip from one, mirroring, retiming, extracting more from Blender | [R6 clip library](references/production/r6-clip-library.md) |
| R15 rig (joints, rig attachments, AnimationConstraint joints, body scale, Rthro, layered clothing), choosing R6 or R15, Animator playback, priorities, blending, markers, replication, default Animate script and avatar animation settings, IKControl and procedural offsets, upload permissions, animation cost and acceptance checks | [R15 and animation runtime](references/production/r15-and-animation-runtime.md) |
| Turning existing engine clips, motion capture, a single video or an AI-generated reference video into R6 or R15 animation: retarget rules, R6 implied elbows and knees, foot planting and cleanup, weapon clearance | [Mocap and retargeting](references/production/r6-mocap-and-retarget.md) |
| R6 technique digest: weapons, deaths and ragdoll, grabs and throws, locomotion, emotes, tooling, distilled from a 227-video library plus movement-system and pack-preview follow-ups, with public video links | [R6 technique digest](references/production/r6-technique-digest.md) |
| Camera shake (trauma, noise, per-axis caps), FOV kicks, hit-stop on local animation tracks, hit markers, directional damage indicators, reduced motion and intensity settings, render-step order and budgets | [Camera and hit feel](references/production/camera-and-hit-feel.md), tested [`CameraFeel`](../../roblox/src/shared/CameraFeel.luau) and [`HitFeedback`](../../roblox/src/shared/HitFeedback.luau) |
| Environmental layers, room coverage and motivated lighting | [Environment pass](references/polish/references/environment-pass.md) |
| Typed reference code for agents and scripts: R6 joint data and clip specs, VFX recipes, Blender-to-KeyframeSequence export, one-track-per-slot playback, audio gain and variation math | [`R6Rig`](../../roblox/src/shared/R6Rig.luau), [`R6Clip`](../../roblox/src/shared/R6Clip.luau), [`VFXKit`](../../roblox/src/shared/VFXKit.luau) and [`AnimationSlots`](../../roblox/src/shared/AnimationSlots.luau) types, [`AudioMix`](../../roblox/src/shared/AudioMix.luau) gain, crossfade, music-layer and variation helpers; usage in [R6 animation](references/production/r6-animation.md#authoring-keyframes-with-luau) and [VFX recipes](references/production/vfx-recipes.md#build-from-a-typed-recipe) |

For current animation, lighting, audio or permission facts, read the relevant
[platform-map section](../rodex-research/references/current-platform.md).

## Workflow

1. Inspect genre, intent, player cameras, assets, feedback triggers and scope.
   Read-only review reports findings without changing objects, scripts,
   lighting, camera or gameplay. Use existing views unless capture changes
   are authorized. Missing images leave view-dependent judgments unverified.
2. Connect each review finding to view/action, object path, intended purpose,
   player consequence, owning role and smallest correction. Prioritize
   readability and obstruction before taste; recheck actual player views.
3. For implementation, define trigger, owner, timing, cancellation and cleanup.
   Distinguish attempted action from confirmed outcome. Keep gameplay authority
   on the server; an animation marker never grants damage or rewards.
4. Author important actions with distinct silhouette, rhythm and contact.
   Resolve representative poses and effects in the real camera before expanding
   the library; check relevant facings, overlap and recovery. Hue alone is weak
   identity. Preserve rigs and existing APIs.
5. Inspect imported art before activation; retain selected sanitized content,
   provenance and dependencies. Adapt axes, scale and framing deliberately.
   Verify uncertain animation, lighting and audio APIs through research.
6. Compose purposeful layers around a readable subject, with intentional
   negative space, bounded bursts and one presentation owner per layer.
   For effects, check the eight layers in
   [VFX recipes](references/production/vfx-recipes.md#build-in-layers).
   Preserve required controls and align cinematic handoff to live gameplay.
7. For authorized capture/implementation, record and restore temporary camera,
   actor, GUI and shared settings on completion, failure or cancellation.
   Inspect actual outputs, then re-review affected views after fixes.
8. Check lifecycle and settings, supported inputs and measured device cost.
   Stills, numeric clip checks and preload success do not prove motion, input
   feel, audible mix or performance.

## Boundaries

UI owns menus/HUD layout and interface interactions; world owns geometry,
interiors and the environment baseline (lighting style, sky, clouds,
atmosphere distance) that art then tunes for mood; engineering owns NPC decisions and gameplay authority. QA diagnoses
runtime failures and establishes performance/gameplay evidence.
Showcase images establish visible framing, not gameplay completion or release readiness.

## Output

Mode → observations or changed paths → intended player feedback and identity →
evidence and restoration/device checks → remaining limitations.
