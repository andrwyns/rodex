# Mocap, existing clips and AI-assisted retargeting onto R6

Read this before turning motion that was not keyed for Roblox (a bought or free engine clip, a multi-camera capture, a single video, or an AI-generated reference video) into an R6 or R15 animation. The rules come from two public agent-driven pipeline videos studied on 2026-12-10, checked against Rodex's own socket rules. They are (Unverified) footage and narration claims unless marked. Author the result with [`R6Clip`](../../../../roblox/src/shared/R6Clip.luau) or [`r6_bake.py`](../../scripts/r6_bake.py) and review it with the [R6 animation checklist](r6-animation.md#review-checklist).

Evidence labels: (Measured) in Roblox Studio; (Model) computed from Rodex's R6 joint geometry, not yet played in Studio; (Unverified) footage or narration.

## Pick the motion source

| Source | Use when | Cost and limits |
| --- | --- | --- |
| Existing engine clips (for example Fab packs for the Unreal mannequin) | A move like it already exists | Check the licence allows use outside the source engine. About 70 bones with fingers and twist bones; needs reduction and a weapon pass. |
| Multi-camera capture (FreeMoCap) | Nobody has the move and you can film it | Two or three cameras plus a printed checkerboard for calibration; one camera gives only 2D. Use the MediaPipe detector to get a Blender file. Body only, no props, no floor, and a low capture rate loses fast moves. |
| Single-video capture (RGB MoCap with FlowHMR or XMR models, as the video shows) | One clean shot of the move exists | Large install (about 78 GB claimed), NVIDIA listed as required, gated models and mostly non-commercial licences. Climbs lose height. |
| AI-generated reference video | No footage exists | Generate a start image, then a 10 s image-to-video clip. Costs credits per clip. Distances drift (a sprint's travel is wrong) and the tracker can lose an inverted body. |

Prefer existing clips; capture only what nobody has (Unverified).

## Shoot or generate a video the tracker can read

- One continuous shot. A camera cut breaks the capture.
- The whole body in frame the whole time, nobody passing in front, clothes that show the legs.
- A still camera, or tell the tool it moves. For a sprint, let the camera track sideways so the runner stays in frame.
- Leave empty space above flips. A mannequin with visible joints reads well; stylized anime characters do not.
- For a generated clip, prompt the start image with one plain grey mannequin with visible ball joints, the pose, a fixed camera at waist height in three-quarter view, the whole body in frame, and a plain floor and background with no other objects. Prompt the video with one continuous shot, a camera that never moves, the whole body in frame, then every move in order.
- For a looping combo, start and end the generated clip on the same image. For a walk, have the camera move backward with the character and keep one full stride, so it walks in place.

All from one video (Unverified). Whoever runs the tools signs in and accepts model licences; an agent never does it for them.

## Export to data an agent can read

Run the source engine headless and dump every bone on every frame. One shown Unreal script loads the clip, sets `AnimPoseEvaluationOptions` with `extract_root_motion = False` and `incorporate_root_motion_into_pose = True` (root travel stays in the pose), calls `get_anim_pose_at_time` for each frame and writes world-space translation and quaternion per bone to one JSON file per clip (a 3.58 s, 215-frame clip was 2.2 MB) (Unverified). From capture tools, export BVH or FBX and read it in Blender.

## Retarget: aim, do not copy

1. **Reduce the skeleton.** Drop finger and twist bones. Fold the spine into the Torso (R6) or two torso pieces (R15).
2. **Aim each part at points.** Copying joint rotations fails because Roblox proportions differ (short arms, a brick torso). Point each limb along the direction of its source chain, from shoulder or hip toward wrist or ankle. In `r6_bake.py`, that is a `("world", target, twist)` limb per frame; with `R6Clip`, solve `forward` and `out` from the direction.
3. **Hands first for weapons.** Put the hand on the grip, then turn the arm to reach it. Run a per-frame clearance pass: test the blade against the Torso box and move the hands until it clears. One creator's pass cut 1,700 penetrating frames to 67 across their weapon set (Unverified).
4. **Straight limbs have no twist.** When shoulder, elbow and wrist are in a line, the capture cannot say which way the limb is twisted; hold the twist from the last frame with a clear bend.
5. **Weapons come from the video, not the capture.** Read the blade direction from the footage, roll it so the edge leads the swing, and never let it pass through the body. Guns stay steady.

### R6 implied elbows and knees from mocap

An R6 limb copied from a bent R15 limb looks stiff. One creator's rule ("R6 60/50"): slide the top of each arm block about halfway from the shoulder toward the elbow and point the block at the wrist; slide the top of each leg block 60% toward the knee and point it at the ankle, with the feet locked. Turn the rule off when the whole body tips over (dives, flips) and use plain socket-pinned limbs there. The creator reports foot slide in a fight clip falling from 1.75 to 0.14 studs (Unverified).

```text
arm:  top = S + 0.5 * (E - S)    dir = unit(W - top)    (S shoulder, E elbow, W wrist)
leg:  top = H + 0.6 * (K - H)    dir = unit(A - top)    (H hip, K knee, A ankle)
```

How it fits Rodex's socket rule (Model): with the source skeleton scaled so the upper arm is about 1 stud, placing the arm's shoulder point at `top` keeps the shoulder covered (`R6Rig.socketGap` 0.00 for elbow bends from 0° to 135°), because the arm block extends 0.5 studs above its shoulder point. The block then points between the upper arm and the forearm (about 63° forward for a 90° elbow), which is what reads as a bend. The leg shift does not fit: the hip sits on the leg's top edge, so moving the leg 0.6 studs toward the knee opens a 0.23–0.60-stud gap at the hip. `R6Clip.validate` rejects that unless the clip sets `intendedOffsets`. For legs, keep Rodex's approach: drop the torso and slide the leg toward the hip ([Tucked limbs](r6-animation.md#tucked-limbs-implied-knees-and-elbows)), and aim the leg at the ankle. Play both in Studio and run the socket audit before shipping.

## Clean up before it is an animation

Raw capture is a pose per frame that nobody checked. Clean it in this order (Unverified, one source):

1. Retarget onto the target parts.
2. Find every frame where each foot is on the ground (height and speed thresholds) and draw the contact timeline.
3. Plant: lock each foot's world position for the whole contact. One shown clip slid 4.32 studs before and about 0.31 after.
4. Lift swinging feet slightly so they do not drag through the floor.
5. Remove one-frame spikes: a frame more than about 10° off its neighbours is put back in line (one arm flipped 130° for a single frame).
6. Re-ground: with no floor in the capture, move the root so the lowest foot touches the floor on every frame.
7. Check every frame for teleports (root jumps), skipped frames, sudden turns and parts passing through the body or the weapon.
8. Thin the keys, then import as a normal KeyframeSequence (`export_luau` in `r6_bake.py`) and review it with the checklist.

Captured parkour loses its height: key the root path over obstacles by hand.

## Gameplay data from the same frames

Store each move's per-frame part and weapon transforms as data. The server can then rebuild the blade's position at any time `t` for hit detection, so a hit that looks like it landed did land; a sheathed blade is skipped (Unverified, one source). Combine this with [`CombatHitbox`](../../../../roblox/src/server/CombatHitbox.luau) and keep damage authority on the server.

## Open questions

- The torso tilt at which the R6 60/50 rule should switch off; the video gives no threshold.
- Whether the arm shift plays without visible artefacts in Studio at gameplay speed; the socket result above is a model, not a Studio measurement.
- Licence terms of the capture and tracking models for a commercial Roblox game.

## Sources

- [How I made all my Roblox sword animations (YorusDevs)](https://www.youtube.com/watch?v=X8L-mP92zcA): Unreal export at [1:36](https://www.youtube.com/watch?v=X8L-mP92zcA&t=96s), retarget at [1:51](https://www.youtube.com/watch?v=X8L-mP92zcA&t=111s), clearance pass at [2:28](https://www.youtube.com/watch?v=X8L-mP92zcA&t=148s), server blade data at [3:00](https://www.youtube.com/watch?v=X8L-mP92zcA&t=180s), FreeMoCap from [3:21](https://www.youtube.com/watch?v=X8L-mP92zcA&t=201s) and its failure modes at [5:32](https://www.youtube.com/watch?v=X8L-mP92zcA&t=332s).
- [Best new AI for character animations (YorusDevs)](https://www.youtube.com/watch?v=Q3OczJ2nV-A): video rules at [3:09](https://www.youtube.com/watch?v=Q3OczJ2nV-A&t=189s), cleanup at [4:36](https://www.youtube.com/watch?v=Q3OczJ2nV-A&t=276s), the R6 rule at [6:06](https://www.youtube.com/watch?v=Q3OczJ2nV-A&t=366s), generated reference video at [8:29](https://www.youtube.com/watch?v=Q3OczJ2nV-A&t=509s).
- [FreeMoCap](https://freemocap.org). The RGB MoCap repository and the "Keyframe Coach" skill named in the second video could not be found by web search on 2026-12-10.
