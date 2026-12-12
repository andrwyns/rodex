# R6 clip library

Twenty-nine approved R6 clips stored as [`R6Clip`](../../../../roblox/src/shared/R6Clip.luau) key-pose specs: idle, walks, a guarded walk, run, a guarded sprint, a run-to-stop, jump, float, block, combat idle, four dashes, three hit reactions, a guard break, five punches, a side kick, two sword attacks and a paired clash. Read them to learn what a working clip's numbers look like, start a new clip from the closest one, or build them in Studio as they are. Per-clip movement notes and rendered sheets: [`r6-clips/catalog.md`](r6-clips/catalog.md).

## Contents

| File | Use |
| --- | --- |
| [`r6-clips/catalog.md`](r6-clips/catalog.md) | Start here. Priority, length and fit error of each clip, then its phases with frame numbers, angles and offsets, and what to reuse. |
| `r6-clips/<Name>.luau` | One spec per clip. A Luau module that returns an `R6Clip.Spec`; pass it to `R6Clip.build`. |
| `r6-clips/sheets/<Name>.jpg` | Eight frames of the clip rebuilt from its spec in Blender. |
| [`r6_bake.py`](../../scripts/r6_bake.py) | `export_spec` writes these files from a Blender action. `bake_spec` keys a spec back onto a Blender rig. |

The clips came from the user's `r6_movement_set.blend` (60 fps) on 2026-12-12; ten were added later that day. Each spec keeps the Blender action's own key frames as keys (named `f<frame>`). It picks Linear, CubicV2 In, Out or InOut per part and segment, whichever follows the Blender curve best, and adds a breakdown key wherever a part strays more than 3° or 0.05 studs (2° and 0.035 for ClashA, ClashB and the sword clips, whose world error was otherwise larger). Measured joint by joint against the source on every frame, the largest error is 2.9° (mean 0.03–0.47° per clip). Rebuilt on a fresh rig in Blender, where torso and limb errors add up, every part stays within 3.3° and 0.074 studs of the source.

## Read a spec

```luau
-- HeavyPunch.luau, the first key after the strike
{ time = 0.8667, name = "f52", easing = "CubicV2", direction = "Out", poses = {
	["Torso"] = { forward = 28.1, tilt = 4.6, yaw = 41.3, offset = Vector3.new(-0.34, -0.62, -1.41) },
	["Left Arm"] = { forward = -30.9, out = 48.8, twist = 45.9, offset = Vector3.new(-0.45, -0.25, 0.15), easing = "Linear", direction = "In" },
	-- Head, Right Arm, Right Leg, Left Leg
} },
```

- `time` is in seconds and `name` is the source frame. The key's `easing` and `direction` shape the segment that leaves it. A pose's own `easing` overrides the key's for that part.
- Field meanings and signs are in [Authoring keyframes with Luau](r6-animation.md#authoring-keyframes-with-luau). In short, `forward` swings the free end toward the facing direction. `out` swings a limb away from the body. Torso `tilt` and `yaw` are toward the character's left. Torso `offset` is in the root's space, with −Z forward.
- Limb `offset` and `slide` are the implied elbows and knees ([Tucked limbs](r6-animation.md#tucked-limbs-implied-knees-and-elbows)), so every clip sets `intendedOffsets`.
- Every part is keyed on every key. Delete a part's poses to leave it to a lower-priority track (see below).

## Build and play one in Studio

Copy a spec into a ModuleScript (for example `ReplicatedStorage.Clips.HeavyPunch`), then:

```luau
local R6Clip = require(ReplicatedStorage.Shared.R6Clip)
local spec = require(ReplicatedStorage.Clips.HeavyPunch)
local sequence = R6Clip.build(spec) -- validates first
local id = game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(sequence) -- Studio preview only
```

Publish the `KeyframeSequence` to get an asset id for a live game. Hit reactions and GuardBreak are `Action2`, so they override a punch already playing. The sword clips need the sword welded as the catalog's [weapon grip](r6-clips/catalog.md#weapon-grip) describes; specs carry only the body. The rest of the clips are at the priority their role needs (see the catalog table).

## Make a new animation from the library

Start from the clip closest to the move, then change it the way the catalog's notes explain. Validate with `R6Clip.validate` after every change, and preview with `R6Clip.stepped` for the blocking.

- **Retime.** Multiply every key's `time` to change speed. To change rhythm instead, move only the keys of one phase. A heavy reads heavy from its contrast: HeavyPunch coils for 0.77 s and releases in 0.1 s, LightCombo strikes in 4–5 frames.
- **Exaggerate or soften.** Scale the angles and offsets of the strike keys and leave the guard keys alone. Keep each part's turn between two keys under 170° (the validator's limit), and add a breakdown for anything faster.
- **Upper body only.** Remove the `Right Leg` and `Left Leg` poses (and the Torso `offset`) from every key, and the walk keeps the legs. Do it on every key: a part must be keyed on the first key if it appears at all.
- **Chain.** CombatIdle's first pose starts and ends LightCombo, HeavyCross, GuardBreak and ClashA, so they play back to back without a blend. A new attack that should chain starts and ends on that pose.
- **From scratch.** Use the numbers as targets: lean 20–40° on strikes and landings, drops of 0.25–0.75 studs, strike segments of 2–6 frames at 60 fps, recoveries of 0.3–0.5 s, and hit snaps within 2–4 frames. Counter-turn the head against the torso's twist and lean so the eyes stay level, as every clip here does.

### Mirror a clip

DashLeft and DashRight are exact mirrors and show the rule:

- Swap the `Right Arm` and `Left Arm` poses, and swap the `Right Leg` and `Left Leg` poses. Keep their `forward`, `out` and `twist` values, which are already defined per side.
- On the Torso and Head, negate `tilt` and `yaw`.
- Negate the X of every `offset`.

## Extract more clips from Blender

On a Rodex R6 rig (bones named as in `RIG`, facing −Y), with the action assigned:

```python
import sys; sys.path.insert(0, "<rodex>/skills/rodex-art/scripts")
import r6_bake
source, report = r6_bake.export_spec("R6M_Kick_Armature", "Kick", frames=(0, 58), priority="Action",
                                     path="<rodex>/skills/rodex-art/references/production/r6-clips/Kick.luau")
print(report)  # keys, added breakdowns, max_deg, mean_deg, max_studs
```

`sample_clip` reads the posed bones per frame, so any interpolation, constraint or driver in the action is captured. HumanoidRootPart motion is baked into the Torso offset, as `export_luau` does. Torso offsets beyond 4 studs fail validation, so strip root travel that gameplay should own. `bake_spec(armature, spec)` goes the other way: it keys an action from a spec, frame by frame, the way Roblox interpolates it. Use it to edit a library clip in Blender and export it back. Then add the clip to the catalog and to the count in `roblox/tests/unit/R6ClipLibrary.spec.luau`, which loads and validates every spec.

## Checks

- `roblox/tests/unit/R6ClipLibrary.spec.luau` loads each spec and validates it. It also checks that `R6Clip.transform` matches the Python port (`transform_from_pose`) that wrote the specs, including `slide`.
- `tests/test_r6_bake.py` covers the pose round trip, easing, breakdown fitting and the Luau writer.
- Not yet checked: playing the built clips on a Studio rig. The joint conversion they use was measured in Studio on 2026-12-04 (0.0003 studs, see [Workflow in Blender](r6-animation.md#workflow-in-blender)).
