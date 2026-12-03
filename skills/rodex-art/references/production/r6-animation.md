# R6 animation: implied joints, walk and run

An R6 character has six rigid parts: Head, Torso, two arms and two legs. Each limb is one block with no elbow or knee. A believable walk or run comes from **moving and rotating the whole limb block** so the viewer imagines the missing joint. The Motor6D stays connected; only its animated transform changes.

These workflows come from repeated walk and run passes on one R6 rig in Blender and in Roblox Studio. Frame counts and distances are starting points from that rig. Tune them against your own rig's profile silhouette.

## The core test

Pause on any key pose and ask: **can you point to where the elbow and knee are?** A seamless loop, correct rigid weights and clean foot contact can all pass while this test fails. A pass that only rotates limbs from the shoulder and hip reads as stiff and toy-like, no matter how good the timing is.

## The two-segment model

Treat every R6 limb block as the **lower** segment only: an arm block is the forearm and fist, a leg block is the shin and foot. The upper arm and thigh are invisible. Their far end, the elbow or knee, is where the **top of the block** sits.

```text
shoulder ──(invisible upper arm)──> elbow = top of arm block ──(block)──> fist
hip      ──(invisible thigh)──────> knee  = top of leg block ──(block)──> foot
```

So a bent elbow or knee is drawn by **moving the block out of its socket** to the joint and pointing it at the fist or foot. When the limb is straight, the block returns close to the socket. Connect the dots in any pose: shoulder → block top → block bottom should read as a bent arm, and hip → block top → block bottom as a bent leg. If the block top is still in the socket while the limb is meant to bend, the pose reads as a stiff swing from the shoulder or hip.

Solve the joint like a two-bone chain: an invisible upper segment of fixed length from the shoulder or hip, then the 2-stud block to the target. On a standard 2×2×1 torso, an upper arm of about 0.9 studs and a thigh of about 0.7 studs read clearly without the block looking detached. Choose the pole (bend) direction per limb: elbows down and out, knees forward and slightly out.

```python
def two_segment(root, target, upper, hint, block=2.0):
    # Returns (joint, direction): the block top and the block's axis toward the target.
    d = target - root
    L = max(abs(block - upper) + 1e-3, min(d.length, upper + block - 1e-3))
    dn = d.normalized()
    ca = (upper * upper + L * L - block * block) / (2 * upper * L)
    sa = max(0.0, 1 - ca * ca) ** 0.5
    h = (hint - hint.project(dn)).normalized()
    joint = root + dn * upper * ca + h * upper * sa
    return joint, (root + dn * L - joint).normalized()
```

A target beyond reach straightens the limb along the line, which is what a locked-out punch wants. A target too close folds it fully.

## Posing an invisible joint

Work in profile first. For each limb pick three landmarks: shoulder, elbow, hand or hip, knee, foot. The first segment is imagined. The visible block supplies the second segment.

1. **Find the facing direction from the character**, such as its face decal. Bone names and the current viewport can mislead.
2. **Choose the imagined upper segment first.** Pick the direction from shoulder to elbow or hip to knee. Separately pick the direction from that joint to the hand or foot. The angle between those two directions is the fold the viewer sees.
3. **Rotate the block** so its long axis runs from the imagined joint toward the hand or foot.
4. **Translate the block** until its upper end sits close to the imagined joint. Key position as well as rotation. If the two directions agree, the offset vanishes; as they diverge, the block moves out of its rest socket.
5. **Let the gap show the upper segment.** The space between the socket and the block top is the invisible upper arm or thigh, so it should be about that segment's length on a bent limb. Keep it short enough for the eye to connect. Check neighbouring frames: if the block appears to pop loose for one frame, fix its path and spacing. Do not weld, stretch or split the mesh.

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

## Combat strikes

Strikes use the same two-segment model with a fighting stance. These phases come from the [R6 reference library](r6-reference-library.md); study the listed videos before authoring a new strike, and add new references there.

**Ready stance.** Both forearm blocks are roughly horizontal in front of the chest, with fists at chin to chest height. The elbows sit low beside the ribs, so each block top is well below and in front of its shoulder. Use a split stance with the lead foot forward. The front knee is bent with the shin near vertical. The rear leg extends back diagonally. Both leg blocks sit below the hips with the thigh gap visible.

**Heavy punch phases** (30 fps; the reference heavy punch runs about 53 frames). Every strike is built on four core poses: idle, wind-up, hit and recoil. See the library's [lessons](r6-reference-library.md#lessons-across-the-library).

| Phase | Frames | Pose |
| --- | --- | --- |
| Ready | 0 | Guard stance: both fists up in front of the chest, small torso turn toward the punching side |
| Pull back | 0–13 | Load in stages, slower than the strike. The torso turns about 45° to load the punching shoulder and the pelvis drops. The elbow drives back behind the body, and the fist stays at chest height beside the ribs, palm turned up, with the forearm block near level. A fist cocked up by the head reads as a throw, not a punch. The lead arm reaches forward to counterbalance. The head keeps facing the target. |
| Hold | 13–19 | The torso trembles on the spot (yaw, pitch and height offsets of 1–2° that alternate on every key). Limbs stay fairly still. Ease through the tremble keys; linear keys turn the shake into jolts. Frame 19 is the deepest load. |
| Release and hit | 19–23 | Four frames that leave at full speed and decelerate into the hit. The torso squares up to the target, turning about 30° past neutral, and leans in about 15°. The arm locks straight out of the shoulder at shoulder height (less than 5° of elbow bend), aimed along the target line slightly toward the centre line, and corkscrews about 90°. The guard arm snaps back tight, elbow down against the ribs and fist by the chin. The feet stay planted, with no step. |
| Recoil | 23–29 | The punching arm bounces back about half a stud, then re-extends. |
| Follow-through | 29–37 | The fist holds the target line while the torso drifts a few degrees. |
| Retract and recover | 37–53 | The fist un-tilts as it is pulled back. The torso dips below idle height, then rises into the ready stance on the loop key. |

The block top of the punching arm reaching past the shoulder at impact reads as reach. Keep the arm direction in **world space** while the torso turns, or the turn throws the fist across the body. Re-solve the legs after every torso change so the feet stay planted.

## Other action types

Each type has lessons and video references in the [R6 reference library](r6-reference-library.md). The two-segment model applies throughout.

| Type | Core poses | Key rules |
| --- | --- | --- |
| Kick | Wind-up (knee chamber) → impact → exaggerated impact → follow-through | The shin block tucks under the lifted knee, then extends. The torso leans away to counterbalance and the arms swing out. |
| Weapon swing | Pull back (two steps) → apex → slash on target → overshoot and bounce | Pose the torso first. Switch the lower shoulder at the swing and keep the eyes on the target. On a one-handed swing the free arm guards, then flies back. Action priority. |
| Idle | Base → breath (arms and head in toward the chest) → base, over 60–80 frames | Slant the legs slightly, keep the feet planted, and lead the arm and head keys by a few frames. Idle priority. |
| Jump | Start (crouch) → air → heavy landing | Skip or shorten the anticipation in gameplay clips so the jump starts on the press. Movement priority. |
| Knock-back | Launch → tumble → land | Animate travel, height and rotation on separate controls, then re-pose the limbs each rotation. |

## Combat systems

These patterns come from battlegrounds, stand-game and combat-system showcases in the [R6 reference library](r6-reference-library.md#combat-system-showcases). They describe how top combat games make rigid R6 bodies read as fast and heavy. Timings are measured from sampled video frames: treat them as starting points.

### Timing contrast

Strikes are one or two in-betweens: about 2 frames at 30 fps (4 at 60). Spend the time on the load and on the hold after contact. A heavy attack is not a slower strike. It has a longer load (a twist before the lift, a raised leg) and a longer hold after contact: about 0.8 s of load and 0.4–0.7 s of hold on a two-handed heavy. Big showcase moves run hold, burst, hold, and in cinematic beatdowns a pose can hold 1–3 s while only the camera drifts. **Gameplay combos are different:** a static hold there reads as a pause. See Rhythm at fight speed below.

#### Rhythm at fight speed

Poses that read well on a slow posing timeline feel floaty when played as a real exchange. Pose slowly, then compress the timing. In a fight the climaxes, not the holds, carry the weight.

- **Retime, don't re-pose.** [`retime(spec, pairs)`](../../scripts/r6_bake.py) moves every key through a piecewise-linear map of (posing frame, game frame) pairs. Apply the same pairs to the attacker and the target so their contacts stay in sync.
- **Budget for a three-hit chain:** about 1.3 s at 30 fps. Loads of 2–3 frames, strikes of 2 frames (2.5 for a large swing such as an uppercut, which keeps its release under about 60° per 60 fps frame; a 2-frame jab peaks near 67°), recoils of about 1.5 frames, and about 6 frames back to guard.
- **Accent the climax; don't stop on it.** Ease out into each contact so the fist decelerates onto the target. Then give a finisher a 4–5-frame follow-through that keeps moving (the arch and reach keep growing slightly) and flows straight into the recovery. On the reference chain, a 0.5 s static hold after the uppercut read as a pause.
- **Launched bodies obey gravity.** The rise decelerates to the apex and the fall accelerates into the floor. Give the last airborne key `ease_in` so the body hits the ground at speed. A cubic slows to a stop at the landing key, and the body appears to hang in the air. On the reference chain the target rises about 2.8 studs in 0.2 s and falls in about 0.2 s.
- **Re-check contacts after every retime.** At fight speed one 60 fps frame decides a hit. If the target reacts a frame before the fist arrives, the punch visibly misses; a frame late, the fist sinks in. Check in close-up renders from the side and from above. Vertex distances mislead on large flat faces.

### M1 chain

| Part | Rule |
| --- | --- |
| Length | 3–5 hits about 0.5 s apart, then a finisher. Export each hit as its own clip that ends near guard, so the chain can stop after any hit. |
| Alternation | Alternate arms. Each hit twists the torso 30–45° toward its own side (60–80° on a hook), so the twist that ends one hit is the load for the next. Mix in a knee-height front kick for variety. |
| Per hit | Load about 4 frames at 30 fps, strike 2–3, short recoil. Torso leans 20–30° toward the target at contact, the striking arm straight at shoulder height, the rear leg extended. |
| Travel | The attacker creeps forward through the chain. Drive that travel from the combat script's velocity, not from root motion in the clip. |
| Finisher | The largest silhouette in the chain, with a short follow-through that keeps moving (4–5 frames at 30 fps in gameplay; showcases hold 0.5 s or more). Choose one outcome: **knockback** (a lunge with the arm extended across the body), **launch** (sink and coil, then drive up through the legs) or **downslam** (above the target with both arms up in a wide V, a vertical drop, then a landing with the arms in a W). |
| Victim | Stun lock: the victim barely moves on normal hits, flashes a colour for 0.15–0.2 s and leans 10–30° away. The finisher sends it flying, then it lies for 0.6–1.25 s before a get-up. Use the ragdoll technique under Hit reactions in the library. |

On R6, finish an uppercut with the **elbow bent and the fist at forehead height**. With the two-segment model, a straight arm raised overhead puts the block a full upper-arm length above the shoulder, and from the front it reads as detached. [`m1_combo.py`](../../scripts/examples/m1_combo.py) is a tested three-hit chain: lead jab, rear cross and an uppercut finisher, posed slowly and retimed to fight speed.

#### Animating the target

Author the target in the same scene as the attacker so contacts are measured, not guessed. [`copy_rig()`](../../scripts/r6_bake.py) adds a second rig that shares the mesh and bones. Write its spec as if it faced −Y at the origin, then place it with `copy_rig("Target", (0, -d, 0), 180)` so it faces the attacker. [`m1_combo_target.py`](../../scripts/examples/m1_combo_target.py) is the tested reaction set for the chain.

1. **Place the target from the reach.** Measure the attacker's fist at each contact frame. Put the target's front where the jab and cross land at full extension: about 4.1 studs from a planted attacker on a standard rig.
2. **Close the distance for a short-range finisher.** An uppercut passes chin height only about 1.5 studs in front of a planted attacker, far short of a jab. Shuffle the stance forward one stud before the finisher (lead foot, then rear, each lifted mid-step), as battlegrounds chains creep forward. Have the stunned target stumble toward the attacker doubled over (torso pitched 35° forward), which puts its chin on the uppercut's path.
3. **React on the contact frame.** Key the target's pre-hit pose on the attacker's contact frame and the reaction peak one or two 30 fps frames later, with ease-out so it snaps. Alternate the twist with the hand that hit: the jab pushes one shoulder back, the cross the other. The head snaps back further than the torso.
4. **Check contact on the mesh.** At each contact frame, measure the gap between the fist block and the target's torso or head. Aim for touching to about 0.1 studs of overlap. If the fist sinks further, key the reaction half a frame earlier.
5. **Launch and land.** Rotate the target backwards through the flight on `through` keys, with straight limbs trailing. Land it on its back with one small bounce. A lying R6 body needs its torso centre about 0.6 studs up (the head is 1.2 studs deep), with the chin tucked: a head tipped back goes through the floor.
6. **Shorten the implied segments on a limp body.** Straight, flailing limbs show the whole gap between socket and block, so a ragdolling target looks like it has come apart. Bake the target with upper arms of about 0.5 studs and thighs of about 0.4 (`bake(SPEC, TARGET_RIG)`), instead of a fighter's 0.9 and 0.7.
7. **Use straight arms in flight.** Moving between bent-arm targets on opposite sides of the shoulder flips the elbow. Moving between straight arms keeps the hands far from the shoulder.

In the game, the target's reactions are separate clips (hit-left, hit-right, stun, launch, land), played by the combat script when a hit registers. Authoring them against the attacker in one scene is how the timing and spacing get checked.

#### Weak points found when testing a chain, and their fixes

A first pass at a chain usually has the right timing but poses that are too safe. These came from reviewing the M1 chain against the references, in profile and from the front, then reworking it. Values are torso pitch, yaw and root height in the `r6_bake.py` spec, with 0.25 studs of crouch already in the guard.

| Weak point | Fix |
| --- | --- |
| Strikes look upright in profile | Pitch the torso 25–35° toward the target at contact (the guard is about 6°), drop the torso about 0.2–0.3 studs below guard and move it about 0.3–0.55 studs toward the target. Counter-pitch the head by roughly the extra lean so the eyes stay on the target. Judge this in true profile: the front three-quarter view hides lean. |
| The finisher has no lift | Exaggerate both ends. Sink about 0.5 studs below guard with 30° of forward pitch and the torso coiled 40° away. Then rise above standing height and arch back 20–27°, and keep arching into the follow-through. |
| The off arm hangs | Fling it back and out, behind the shoulder: in torso space about 1.5 studs back and 1.5 studs out from the centre, at mid-torso height. Hold it there through the follow-through. |
| The off arm flips going to or from the counterweight | A hand that moves straight from in front of the shoulder to behind it passes closer to the shoulder than the block length minus the upper arm, and the elbow flips. Route it both ways through a low breakdown with the hand down past the hip. |
| The rear foot slides | If a foot travels more than about half a stud while the body rises or settles, step it. Key it lifted about 0.4–0.5 studs at the middle of the move. Do not drag it along the floor. |
| A planted leg straightens and its foot lifts | Pitching the torso moves the hips. An arch of 22° carries them about 0.4 studs forward. After every torso change, check that the hip-to-foot distance stays below the thigh plus the shin (2.7 studs). Otherwise draw the foot in. |
| The big release pops | A swing of over 90° in two 30 fps frames gives steps above 60° per 60 fps frame. Three frames for the uppercut release brought its largest step down from 63° to 44°. |

### Heavy and weapon attacks

- **Change the root height:** crouch for the load, rise tall at the peak, fold deep at contact. A heavy at constant height looks weightless.
- **Two-handed overhead:** both arms straight up (about 170°) at the peak, then the torso folds 45–90° over the contact. The fold stands in for the missing elbows and knees.
- **Use a large vertical arc.** A heavy blade drags behind, travels about 270° over the head and ends planted in the floor. A flat chest-height sweep reads weak.
- **Counterweight arm:** at the peak of the load, throw the off arm back or out.
- **Pose in the view that reads each key:** block 4–5 key poses, each in the orthographic view (side, front or back) where its silhouette is clearest, then retime.
- **Weapon sprint:** lean the torso about 25° forward and hold the weapon arm back and out with the blade trailing horizontally.

### Defence

| Move | Pose | Rules |
| --- | --- | --- |
| Block | Forearms crossed in an X in front of the face or chest, torso upright, legs nearly straight | One held, symmetrical shape that contrasts with the twisting attacks. Each blocked hit gets a small spark and chip damage. |
| Parry | A fast outward sweep of both arms | On success, a flash then a ring of sparks. The parried attacker flings both arms wide and holds about 0.5 s before it can act. |
| Guard break | The blocker hunches forward with the arms hanging | Hold 0.25–0.5 s with a dark burst. A critical guard break can freeze about 0.5 s as hit-stop. |

### Movement

| Move | Pose |
| --- | --- |
| Dash | 0.3–0.5 s. Lean 15–30° toward travel; a side dash tilts 45–70° with the legs scissored. Acrobatic variants: a cartwheel side dash and a backflip back dash. Afterimages or limb trails can carry a dash whose pose is barely seen. |
| Double jump | First jump: arms spread almost horizontal, one knee up. Second jump: a tucked front flip. Fall: arms wide again. |
| Wall climb | Facing the wall, both arms raised high and alternating, then a vault over the top. |
| Wall run | Body turned sideways along the wall, then a kick-off with the legs trailing and one arm reaching forward. |
| Run | Torso leans 15–20° forward with pumping arms. Build it from the walk-versus-run rules below. |

Flips, cartwheels and tucks hide the fact that R6 limbs cannot bend, so they are worth more than subtle leg work on a movement clip.

### Stands and barrages

- Place the stand 1–1.5 studs behind and to one side of the user at shoulder height, overlapping the user's silhouette. On cinematic cuts the stand mirrors the user's pose.
- A barrage alternates straight punches with the arm fully horizontal at contact and the torso twisting 30–45° each way. Keep a steady cadence, then roughly double it mid-barrage.
- Animate the stand as a second rig, and the victim as a third, in one scene so the contacts line up (`copy_rig()`; see Animating the target).

### Readability and cinematics

At gameplay distance, R6 limb poses are small. The strongest showcases sell every hit with effects timed to the contact frame. Use a whole-body colour flash on the victim, sparks or a ring at the contact point, a status label, a screen tint when the player is hit, and a crater or long knockback on finishers. Put each contact on an animation marker and play the effect from `GetMarkerReachedSignal` on the client (see the [polish guide](../polish/guide.md) and the emit-all pattern in [VFX recipes](vfx-recipes.md)). In Moon Animator, tick Animation Events on the rig (Edit Item) and add events on its track. Only the event names and parameters export, not the preview code. An invisible part welded to the rig with named attachments (impact, kick hit, ground dash) gives each effect a fixed spawn point.

Cinematic beatdowns are authored camera sequences, not dynamic cameras. Cut every 0.25–0.75 s between close-up, low hero, over-the-shoulder and overhead shots. Roll the camera 10–30°, with a letterbox that rolls with it, and flip the roll between cuts. Use a one-frame silhouette impact frame on the biggest hit, and follow the next one with its inverse. Gate flashes and impact frames behind the game's reduced-flash setting. Key fewer, stronger poses: the cuts supply the speed.

## Walk versus run

At 60 fps these were good starting strides: Walk 56 frames (about 0.93 s), Run 36 frames (about 0.60 s). Key the first contact at frame 0, the opposite contact at half the stride, and repeat the first contact at the end. Loop playback stops one frame before the closing key so that pose does not play twice.

| Phase | Walk | Run |
| --- | --- | --- |
| Contact and load | One foot reaches while the other finishes support. Chest banks toward the loaded side. Torso mostly upright. | Lead with one foot and the opposite arm, with forward lean. Let the reach settle briefly. |
| Passing | Trailing foot passes the supporting ankle. Elbows open enough for the hands to clear the hips. Smaller elbow fold. | Knee comes through quickly. The hand trails the elbow slightly so it clears the rising knee. |
| Push and recovery | At least one foot stays near the floor. | Rear leg extends, brief flight. Pelvis stays level while the limbs fold under it. |

Mirror the two contacts with sides exchanged, then adjust hand paths and reversal timing on each side separately. Give the torso's rise and fall ball-bounce easing (slow out of contact, slow in at the top), and let the head and chest drag a frame or two behind the hips. For more energy, increase the contrast between a held reach and a quick passing pose before adding bounce or bigger socket gaps. A sped-up walk is not a run; the run needs its own flight and recovery shapes.

In a hand-keyed Blender walk, a good build order is: torso tilt, contact pose (with IK foot targets if the rig has them), side-to-side shift, down and up poses, passing pose, foot arc, torso rotation and arc, head offset, stance width. On a 60-frame cycle, key the torso every 7.5 frames (contact 0/30/60, down 7/37, passing 15/45, up 23/53) with auto-clamped Bezier handles, so the torso traces a figure-eight from behind. Mirror with Copy Pose and Paste X-Flipped Pose, repeating every change on the other side. Duplicate the keys a full cycle before 0 and after the end, so the curves stay continuous across the loop seam. Too much forward tilt or torso rotation reads as waddling; legs that kick forward too early are fixed by retiming those keys a few frames later, not by re-posing.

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
3. **If the rig is a single joined mesh,** split it into the six parts by mesh island and assign each island rigidly to one bone. Group islands by bounding box, not centroid alone: end-cap planes sit exactly on part boundaries and are easy to misassign. Put each limb bone's head at the top centre of its block, so the bone head is the elbow or knee in the two-segment model. `rig_from_mesh(name, face="+Y")` in [`r6_bake.py`](../../scripts/r6_bake.py) does this in one call: it bakes the object transform into the mesh, centres the feet at z = 0, turns the rig to face −Y (pass the axis the face decal points along), builds the seven bones and weights each island. It assumes 1 unit = 1 stud and standard part sizes. In your own setup scripts, call `view_layer.update()` after changing an object's transform: until then its `matrix_world` is stale.
4. **Pose in profile** with Move and Rotate, then insert **Location & Rotation** keys on the limb bones. Scrub off the frame and back to confirm both channels were keyed. Convert the intended motion through the animated torso and each bone's rest axes before keying; on rigs where the arm pivot sits inward and below the top of the block, the shoulder also needs an offset.
5. **Script poses in world space where it helps.** Compute each block's world matrix (top position, axis, twist) and set the pose bone's armature-space matrix, parents first, updating the view layer between bones. Keep quaternion signs continuous between keys (negate a key whose dot product with the previous key is negative), or the interpolation can spin the long way round. In the UI, Pose → Flip Quats (Alt+F) fixes a single key. In Blender 5 (verified on 5.2.2), F-curves live under `action.layers[].strips[].channelbags[].fcurves`; `action.fcurves` does not exist.
6. **Bake every frame from smooth controls.** Bone-rotation blending between distant keys does not follow the arm path you intended: the fist can swing through the body or the elbow can flip between two good key poses. Instead, describe each key pose as a small set of controls (torso centre, yaw, pitch and roll, head yaw and pitch, and per arm a torso-local fist target, an elbow hint and a twist). Interpolate each control with a monotone cubic (Fritsch–Carlson slopes: zero at turning points, no overshoot), solve the two-segment limbs on every frame and key every frame. Store fist targets torso-local so the guard rides the body as it turns. Give a straight arm as a reach (direction and length from the shoulder) and convert it at the key, so the arm stays straight while the torso moves. For the strike segment, replace the cubic with an ease-out (`1 - (1 - t)^2`) so the punch leaves fast and settles into the hit. Retime by remapping key frames with `retime()`; the poses do not change. Measure the per-frame rotation of each bone after baking: the largest step should fall on the release frame only.

   [`scripts/r6_bake.py`](../../scripts/r6_bake.py) does all of this. In Blender, `exec` the file, then call `bake(SPEC)`; it returns the frame range and each bone's largest per-frame rotation. Keys are authored in 30 fps frame numbers and baked at 60 fps by default (`key_fps`, `bake_fps`), which doubles the samples the engine interpolates between and halves the largest per-frame step; the timing in seconds does not change. Three tested specs show the format: [`heavy_punch.py`](../../scripts/examples/heavy_punch.py), [`front_kick.py`](../../scripts/examples/front_kick.py) and the three-hit [`m1_combo.py`](../../scripts/examples/m1_combo.py), which shows short ease-out strikes chained by alternating torso twist. Arms interpolate in torso space and legs in world space, so a foot keyed at the same world point on consecutive keys stays planted. Lessons from building the kick with it:
   - **Breakdown keys on arcs.** A target that moves in a straight line past the shoulder or hip comes closer than the block length minus the upper segment, and the joint flips. Add a breakdown where the block hangs from the joint (the shin straight down under the raised knee, the hand down by the hip) and list it under `through`, so the limb passes it at speed instead of stopping at the low point.
   - **Keep the hint off the limb axis and on one side.** An elbow or knee hint nearly parallel to the shoulder-to-hand line is unstable, and two keys whose hints point to opposite sides make the elbow swap sides mid-swing. Point the hint where the joint should go and keep it on that side for the whole swing.
   - **Pace big swings.** A shin turning through more than 100° needs about four frames at 30 fps; fewer gives steps above 40° per 30 fps frame.
7. **Keep feet on the floor.** A tilted block drops its lowest corner below the bone tail by half its width times the tilt. Lift the foot target by that amount, and re-solve the legs on every frame from the interpolated torso so planted feet do not slide between keys.
8. **Export and check on the destination rig.** If the import keeps only rotations, the implied bend disappears. Play the result in Studio and confirm the limb translations survived.

## Review checklist

- **Connect the dots.** On every key pose, trace shoulder → block top → fist and hip → block top → foot. Each bent limb should show a visible elbow or knee point away from the socket.
- **Commit to the pose.** In profile, a strike should lean clearly into the target, a finisher should rise and arch, and the off arm should counterbalance. If a hit pose would look normal standing still, push it further.
- **Two angles.** Review in true profile and in the gameplay's front three-quarter view. Profile shows the joint angles; three-quarter shows one limb hiding another. A compact pose can hide the knee behind the hand in profile; delaying or slightly lifting the passing hand fixes it without widening the shoulders.
- **No pops.** List each bone's largest per-frame rotation. Outside the release, steps should stay small and change gradually. A step near 360° is a quaternion sign flip, not a real turn.
- **Key poses first.** Approve contact, load and peak knee drive against the reference before polishing interpolation.
- **Between keys.** Play through the Animator, or evaluate the mesh, at sub-frame steps. Check the lowest foot corner for floor penetration and sudden height jumps at takeoff and landing. Keyed contacts can pass while the interpolation dips below the floor.
- **Support and flight.** Walk keeps continuous support; Run has brief flight.
- **Body path.** Measure peak-to-peak hip height and shoulder travel. On the reference rig, leveling the run cut peak-to-peak hip travel from 0.657 to 0.038 Blender units.
- **Loop seam.** The start and end poses match, with no hitch at the seam.
- **Root travel.** Preview with the character moving at gameplay speed to catch planted feet sliding.
- **Several repeats at authored speed** to judge rhythm. Measurements describe the path, not the feel.

## Sources

- [R6 reference library](r6-reference-library.md): punch and combat videos with timestamped observations.
- [Moon Animator run-cycle tutorial](https://www.youtube.com/watch?v=uMX291GehSc)
- [Blender R6 run tutorial](https://www.youtube.com/watch?v=FoKSBfFGDBI)
