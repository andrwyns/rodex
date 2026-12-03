# R6 animation: implied joints, walk and run

An R6 character has six rigid parts: Head, Torso, two arms and two legs. Each limb is one block with no elbow or knee. A believable walk or run comes from **moving and rotating the whole limb block** so the viewer imagines the missing joint. The Motor6D stays connected; only its animated transform changes.

These workflows come from repeated walk and run passes on one R6 rig in Blender and in Roblox Studio. Frame counts and distances are starting points from that rig. Tune them against your own rig's profile silhouette.

## The core test

Pause on any key pose and ask: **can you point to where the elbow and knee are?** A seamless loop, correct rigid weights and clean foot contact can all pass while this test fails. A pass that only rotates limbs from the shoulder and hip reads as stiff and toy-like, no matter how good the timing is.

## Posing an invisible joint

Work in profile first. For each limb pick three landmarks: shoulder, elbow, hand or hip, knee, foot. The first segment is imagined. The visible block supplies the second segment.

1. **Find the facing direction from the character**, such as its face decal. Bone names and the current viewport can mislead.
2. **Choose the imagined upper segment first.** Pick the direction from shoulder to elbow or hip to knee. Separately pick the direction from that joint to the hand or foot. The angle between those two directions is the fold the viewer sees.
3. **Rotate the block** so its long axis runs from the imagined joint toward the hand or foot.
4. **Translate the block** until its upper end sits close to the imagined joint. Key position as well as rotation. If the two directions agree, the offset vanishes; as they diverge, the block moves out of its rest socket.
5. **Allow a small, purposeful gap.** The block may leave its socket a little during the pose. Keep the shoulder-to-elbow or hip-to-knee path short enough for the eye to connect. Check neighbouring frames: if the block appears to pop loose for one frame, fix its path and spacing. Do not weld, stretch or split the mesh.

### Arms

- **Drop the elbow before driving the forearm.** At full running drive the imagined upper arm hangs nearly vertical beside the ribs and the forearm reaches nearly horizontal at lower-rib height. A horizontal block at shoulder height misses this pose; lower its position.
- **Let the hand lag.** The upper arm reverses first; the hand continues along a shallow inward arc. Check several frames around the forward extreme, because two strong endpoints can still hide a hand that hangs across the chest.
- **Widen the arc by rotating about the elbow.** Moving the whole arm sideways for a wider fist path pulls the apparent joint away from the body and opens an obvious shoulder gap.
- **Vary the two sides.** Identical lateral travel and timing on both hands looks rehearsed. Let the elbow open on recovery and roll the forearm slightly as the hand sweeps inward.

### Legs

- **Lead with the knee.** On recovery, put the imagined knee ahead of the hip while the foot still trails. Aim the block back and down from that knee and move its top toward it.
- **Open into contact.** Bring the foot forward and down as the leg approaches its footfall.
- **Keep the rear push-off visible.** While posing the recovering leg, check that the supporting leg's extension still reads behind the body.

### Torso and head

- **Set the pelvis path first.** If the lowest foot drives root height, every fold and extension bounces the whole body. Keep hip height on a nearly level path and move each leg vertically on its own stance and recovery curve.
- **Twist the chest around its own long axis.** Twisting a torso that already leans forward swings the shoulders sideways. Measure shoulder travel, not only pelvis travel.
- **Time chest twist to the arms.** Turn the shoulder line as the arms separate and bank toward the loaded side. The head follows a smaller amount, slightly later, so the face stays readable.
- **Re-pose the legs after changing torso twist.** Recompute leg poses against the new torso transform so the planted feet keep their paths.

## Walk versus run

At 60 fps these were good starting strides: Walk 56 frames (about 0.93 s), Run 36 frames (about 0.60 s). Key the first contact at frame 0, the opposite contact at half the stride, and repeat the first contact at the end. Loop playback stops one frame before the closing key so that pose does not play twice.

| Phase | Walk | Run |
| --- | --- | --- |
| Contact and load | One foot reaches while the other finishes support. Chest banks toward the loaded side. Torso mostly upright. | Lead with one foot and the opposite arm, with forward lean. Let the reach settle briefly. |
| Passing | Trailing foot passes the supporting ankle. Elbows open enough for the hands to clear the hips. Smaller elbow fold. | Knee comes through quickly. The hand trails the elbow slightly so it clears the rising knee. |
| Push and recovery | At least one foot stays near the floor. | Rear leg extends, brief flight. Pelvis stays level while the limbs fold under it. |

Mirror the two contacts with sides exchanged, then adjust hand paths and reversal timing on each side separately. For more energy, increase the contrast between a held reach and a quick passing pose before adding bounce or bigger socket gaps. A sped-up walk is not a run; the run needs its own flight and recovery shapes.

## Workflow in Roblox Studio

1. **Inspect the rig.** Confirm the Humanoid uses R6. Find HumanoidRootPart, the Animator and the six Motor6Ds, and follow each joint's Part0 and Part1. Usually RootJoint connects HumanoidRootPart to Torso and the other five joints hang off Torso. The model's PrimaryPart may differ from the joint root; use the joint chain.
2. **Ground the preview.** If the rig stands above the floor in Edit mode, preview on a grounded copy so a placement offset is not mistaken for a hop.
3. **Block contacts in Animation Editor.** Create a clip and block both contact poses. For each limb use Move as well as Rotate. Scrub away and back to confirm the position offset was recorded.
4. **Fill passing and push-off,** applying the posing rules above to both sides together.
5. **Close the loop.** Copy the opening pose to the end time, enable looping and set Movement priority for locomotion.
6. **Save the editable clips.** Animation Editor stores them under `ServerStorage.RBX_ANIMSAVES`; the rig's `AnimSaves` ObjectValue points at its folder when several rigs share a name. Gameplay playback needs a published animation ID that the experience has permission to use.

### Authoring keyframes with Luau

Build one KeyframeSequence per clip. Each Keyframe holds a Pose tree named after the parts in the Motor6D chain: HumanoidRootPart, then Torso, then Head and the four limbs. A child Pose's CFrame is the joint's animated transform. Given the parent and child part frames you want, both in the same space:

```luau
local relative = parentFrame:ToObjectSpace(childFrame)
childPose.CFrame = motor.C0:Inverse() * relative * motor.C1
```

This follows from the Motor6D relation `Part1 = Part0 * C0 * Transform * C1:Inverse()`. Keep the translation in the result, because it carries the implied joint. Use each shoulder's and hip's own C0 and C1, since the left and right axes are mirrored.

## Workflow in Blender

1. **Prepare the rig.** Save an editable copy. In front and side orthographic views check facing, symmetry and floor height. In Pose Mode, move each limb control away from its socket and confirm the block follows rigidly.
2. **Create one Action per gait** with the stride lengths above.
3. **Pose in profile** with Move and Rotate, then insert **Location & Rotation** keys on the limb bones. Scrub off the frame and back to confirm both channels were keyed. Convert the intended motion through the animated torso and each bone's rest axes before keying; on rigs where the arm pivot sits inward and below the top of the block, the shoulder also needs an offset.
4. **Export and check on the destination rig.** If the import keeps only rotations, the implied bend disappears. Play the result in Studio and confirm the limb translations survived.

## Review checklist

- **Two angles.** Review in true profile and in the gameplay's front three-quarter view. Profile shows the joint angles; three-quarter shows one limb hiding another. A compact pose can hide the knee behind the hand in profile; delaying or slightly lifting the passing hand fixes it without widening the shoulders.
- **Key poses first.** Approve contact, load and peak knee drive against the reference before polishing interpolation.
- **Between keys.** Play through the Animator, or evaluate the mesh, at sub-frame steps. Check the lowest foot corner for floor penetration and sudden height jumps at takeoff and landing. Keyed contacts can pass while the interpolation dips below the floor.
- **Support and flight.** Walk keeps continuous support; Run has brief flight.
- **Body path.** Measure peak-to-peak hip height and shoulder travel. On the reference rig, leveling the run cut peak-to-peak hip travel from 0.657 to 0.038 Blender units.
- **Loop seam.** The start and end poses match, with no hitch at the seam.
- **Root travel.** Preview with the character moving at gameplay speed to catch planted feet sliding.
- **Several repeats at authored speed** to judge rhythm. Measurements describe the path, not the feel.

## Sources

- [Moon Animator run-cycle tutorial](https://www.youtube.com/watch?v=uMX291GehSc)
- [Blender R6 run tutorial](https://www.youtube.com/watch?v=FoKSBfFGDBI)
