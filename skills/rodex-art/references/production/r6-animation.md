# R6 animation: rigid limbs, poses, walk and run

An R6 character has six rigid parts: Head, Torso, two arms and two legs. Each limb is one block with no elbow or knee, joined to the torso by a Motor6D that **only rotates**. Top R6 games pose this way: the A Universal Time stand and spec renders, battlegrounds M1 chains and stand showcases all turn whole limbs about their sockets, and no limb is pulled out of its socket. The pose reads through the angle of each whole limb, the torso's height, lean and twist, and a clear silhouette.

Versions up to 3.7.1 taught a "two-segment model" that moved each block away from its socket to suggest an elbow or knee. In games that read as a stretched, detached arm, and the shoulder opened and closed between keys as the limb straightened and bent. Do not use it. What failed was the gap, not the translation: a limb slid **along its own axis toward its joint** still covers the joint and reads as a bent knee or elbow (see [Tucked limbs](#tucked-limbs-implied-knees-and-elbows)). Existing clips with gaps can be found and fixed with the audit in [Fixing existing animations](#fixing-existing-animations-in-studio).

These workflows come from repeated passes on one R6 rig in Blender and in Roblox Studio. Frame counts and distances are starting points from that rig.

## The core test

Pause on **any** frame, not only the keys, and check every socket. The top of each arm stays against the shoulder and the top of each leg against the hip. A gap, or a part sliding along the torso, means a limb was translated. Then check that the pose reads as one clear shape from the gameplay camera (usually front three-quarter) and that planted feet sit on the floor.

## Rigid limbs

| Joint | Pivot (default R6 Motor6D C0, torso space) | Where it is on the part |
| --- | --- | --- |
| RootJoint | (0, 0, 0) | Torso centre. The only joint that also moves. |
| Neck | (0, 1, 0) | Centre of the torso's top face |
| Left/Right Shoulder | (∓1, 0.5, 0) | The arm's inner face, 0.5 studs below its top |
| Left/Right Hip | (∓1, −1, 0) | The leg's outer top edge |

- **Rotate limbs and the head first; translate only to tuck.** Rotation alone never opens a socket. A limb may also move, but only so that the block still covers its joint: slide it along its own long axis toward the torso (`slide` in `R6Clip`). Moving a rotated limb along the torso's axes usually opens a gap. In Blender, [`rig_from_mesh()`](../../scripts/r6_bake.py) puts each bone head on its pivot and locks limb and head location; unlock location only for a tuck.
- **Torso height sets the stance.** The hips sit 1 stud below the torso centre and the legs are 2 studs long, so a standing torso centre is 3 studs above the feet. Lowering it splays the planted legs: about 18° at 2.9, 26° at 2.8 and 32° at 2.7. Below about 2.7 the stance turns into a split.
- **Roll and pitch move the hips.** 10° of roll lifts one hip about 0.17 studs, and that foot leaves the floor unless the torso drops by the same amount. A forward pitch swings the hips back.
- **Planted feet travel with the hips.** A rigid leg cannot keep its foot still while the torso moves. Keep torso travel inside a clip under about half a stud, step the foot for anything larger, and move the character with the combat script's velocity.
- **Suggest a bend with the whole limb.** A guard is the whole arm raised forward and turned in, fist by the chin. A raised knee is the whole leg swung 50–70° forward with the torso leaning back. A crouch is a lower torso, splayed legs and a forward lean.

## Posing rigid limbs

1. **Set the torso first:** height, twist, lean and roll. Re-check the feet after every torso change.
2. **Point each limb.** Choose where the fist or foot should be and rotate the limb about its socket toward it. In `r6_bake.py`, `("local", target, twist)` does this for an arm and `("world", (x, y, 0), twist)` plants a foot.
3. **Twist about the long axis** to choose the face shown to the camera, for example a 90° corkscrew on a straight punch.
4. **Check the sockets and the floor** in front and in profile.

### Arms

- **Guard:** raised forward 50–70° and turned in 20–30°, fist in front of the chin.
- **Hand on hip:** turned out 20–30° from the side and 5–10° back, twisted 20–30°, the fist resting by the hip. Never slide the arm in toward the hip; the shoulder opens.
- **Across the body:** forward 60–90° and turned in 40–60°, the block overlapping the chest.
- **Straight punch:** horizontal along the target line, slightly toward the centre line, twisted about 90°.
- **Overhead:** keep the arm 10–30° in front of vertical so it reads from the front instead of hiding behind the head.
- **Vary the two sides.** Mirror-identical arms look rehearsed; change angle and timing per side.

### Legs

- **Stance:** feet a little apart, torso centre 2.9–2.97.
- **Split stance:** lead leg angled forward and rear leg back, each about 15–25° from vertical, with the torso at 2.8–2.9.
- **Fighting stance triangle:** the split stance plus about 24° of outward splay on each leg, so the front view is an A and the profile is a split. Give these legs as fixed angles with `stance(forward, side, turn, twist)` rather than as foot positions. Turn both legs 16–20° with the hips on each hit, or the legs cross into an X when the torso twists.
- **Why foot positions fail on a low torso.** The hip pivot sits on the leg's outer top edge, and the leg block hangs inward of it. Swinging a leg out to the side first lowers its inner bottom corner (deepest at about 27°). A foot placed far to the side of a lowered torso therefore forces the leg to 60–75° from vertical. A fore-aft swing is symmetric, so a split absorbs a lower torso. Lower the stance by splitting the legs further, not by spreading them sideways.
- **Raised knee or chamber:** the whole leg forward 50–70°, the torso leaning back 10–20°.
- **Kick:** the leg horizontal or 10–15° above it, the torso leaning away.
- **Floating stand (only when asked for):** both legs straight, one further than the other. In an idle, the legs can be held forward of the hips, about 30–35° and 20° from the torso's long axis, as in a sitting flying pose. When the stand attacks someone, the legs trail back, away from the target: about 28° and 16° behind vertical, with the body leaning 4–8° toward the target. Legs hanging straight down read as standing on air. Hold them still through attacks (see [the approved recipe](#floating-stand-attacks-the-approved-recipe)).

### Torso and head

- **Set the pelvis path first.** Keep hip height on a nearly level path. With rigid legs every change in torso height changes the leg angles, so a bouncing torso makes the feet slide.
- **Twist the chest around its own long axis.** Twisting a torso that already leans forward swings the shoulders sideways. Measure shoulder travel, not only pelvis travel.
- **Time chest twist to the arms.** Turn the shoulder line as the arms separate and bank toward the loaded side. The head follows a smaller amount, slightly later, so the face stays readable.
- **Re-pose the legs after changing torso twist.** Recompute leg poses against the new torso transform so the planted feet keep their paths.

## Pose library: A Universal Time stand and spec renders

The [AUT wiki](https://a-universal-time-roblox.fandom.com/wiki/Stands_and_Specs) shows an in-game render for each stand and spec. They are a good reference for held R6 poses: every limb turns about its socket and none is moved out of it. Angles below are estimates from those 2D renders.

| Render | Arms | Legs and torso |
| --- | --- | --- |
| Star Platinum | One arm raised forward-up about 110° with the fist above the head; the other forward-down and across | Feet together, torso pitched about 10° forward |
| The World | Both arms raised in front, fists at head height and turned in | One leg swung about 60° forward (the raised-knee read), torso leaning back slightly |
| Gold Experience | One arm across the chest near horizontal, turned in about 40°; the other forward and down | Narrow stance |
| Killer Queen | One arm raised to the side near horizontal and slightly forward; the other relaxed | One leg a little forward |
| Sol (floating) | Arms out 15–20° and forward, one across the body | Legs hanging, splayed 10–15° |
| Vergil (player) | Arms 8–10° out from the sides, sword hand slightly forward | Feet a little apart, legs splayed about 8° |

Common to all: limbs stay attached, the silhouette is set by a few large angles, and the torso leans or twists to add attitude.

## Idle and held poses

An idle or stance clip should show **one pose** that only breathes. Every frame should read as the same pose.

- **Key the pose once.** Loop it as pose → inhale → the same pose over 60–90 frames at 30 fps.
- **Breathe with the chest.** Tilt it back 1–2°, let the arms float out a degree or two, and have the head settle a few frames after the chest. Nothing else moves.
- **Do not bob a planted character.** Rigid legs cannot absorb a torso moving up and down, so the feet slide or lift. A floating stand bobs about 0.2 studs each way (see below).
- **Never move a limb out of the pose.** A clip that reaches the ideal pose and then drifts toward a different joint position reads as two poses fighting. Every key of a held idle uses the same limb targets.

[`breathe(pose, armature, action)`](../../scripts/r6_bake.py) builds this loop from one pose. **A floating stand keeps moving.** The rules above are for characters on the floor. A stand idle that only breathes looked too still to the user. Use [`float_loop(pose, armature, action)`](../../scripts/r6_bake.py) instead: the body bobs about 0.2 studs each way and turns about 6°, the chest pitches about 4°, the arms drift out and up about 0.18 studs, the legs flutter about 6° fore and aft in opposite phase and the head follows a quarter cycle late. Each channel runs on its own phase, and loops of 84–108 frames keep it slow (under 1° per 60 fps frame). Give stands beside each other different loop lengths so they never move together. [`stand_idles.py`](../../scripts/examples/stand_idles.py) has three floating stand idles on three rigs (arms crossed, fists up, arm out), with the legs set as in [the approved recipe](#floating-stand-attacks-the-approved-recipe). [images/stand-idles-loop.jpg](images/stand-idles-loop.jpg) shows its render 0.7 s apart, front view, read left to right and top to bottom: StandCrossed, StandFistsUp and StandArmOut bob, turn and flutter out of step. It is a render of the plugin's own example. [`idle_poses.py`](../../scripts/examples/idle_poses.py) has a tested hand-on-hip player stance and a floating stand idle with its legs held 20–32° forward; their largest per-frame rotation is 0.1°.

## Combat strikes

Strikes use the same rigid limbs with a fighting stance. These phases come from the [R6 reference library](r6-reference-library.md); study the listed videos before authoring a new strike, and add new references there.

**Ready stance.** Both arms raised forward and turned in, fists at chin to chest height. A split stance with the lead leg angled forward and the rear leg back, the torso centre at about 2.9 studs and pitched about 6° forward.

**Heavy punch phases** (30 fps; the reference heavy punch runs about 53 frames). Every strike is built on four core poses: idle, wind-up, hit and recoil. See the library's [lessons](r6-reference-library.md#lessons-across-the-library).

| Phase | Frames | Pose |
| --- | --- | --- |
| Ready | 0 | Guard stance: both fists up in front of the chest, small torso turn toward the punching side |
| Pull back | 0–13 | Load in stages, slower than the strike. The torso turns about 45° to load the punching shoulder and the pelvis drops. The punching arm swings back past the ribs and turns out, its fist at chest height. An arm cocked up by the head reads as a throw, not a punch. The lead arm reaches forward to counterbalance. The head keeps facing the target. |
| Hold | 13–19 | The torso trembles on the spot (yaw, pitch and height offsets of 1–2° that alternate on every key). Limbs stay fairly still. Ease through the tremble keys; linear keys turn the shake into jolts. Frame 19 is the deepest load. |
| Release and hit | 19–23 | Four frames that leave at full speed and decelerate into the hit. The torso squares up to the target, turning about 30° past neutral, and leans in about 15°. The arm swings straight out of the shoulder at shoulder height, aimed along the target line slightly toward the centre line, and corkscrews about 90°. The guard arm snaps back up in front of the chin. The feet stay planted, with no step. |
| Recoil | 23–29 | The punching arm drops and turns in about 10°, then re-extends. |
| Follow-through | 29–37 | The fist holds the target line while the torso drifts a few degrees. |
| Retract and recover | 37–53 | The fist un-tilts as it is pulled back. The torso dips below idle height, then rises into the ready stance on the loop key. |

Keep the arm direction in **world space** while the torso turns, or the turn throws the fist across the body. Re-solve the legs after every torso change so the feet stay planted.

### Attacks aimed at someone

These rules hold for any R6 strike toward a target: punches, combos, a stand's punches, kicks and weapon swings. They come from the user's stand and battlegrounds references studied on 2026-12-03 (see the [reference library](r6-reference-library.md)). A stand attacks with the same grounded body mechanics unless the user asks for a floating stand.

- **Stance.** Use the fighting stance triangle (see [Legs](#legs)). The feet never step during a strike or a combo.
- **Guard.** Keep it compact: both fists at the face, close together or slightly crossed, the head tucked behind them. A guard at chest height with the arms forward reads as a pose, not a fighter.
- **Pull back the shoulder, not the fist.** This is the default for almost every punch. The torso turns 30–36° away (44–54° on a stand) and carries the shoulder back. The arm keeps pointing forward, within about 35° of the target line and 10–20° below horizontal, so the fist still faces the target, tucked beside the ribs. Key it as a `local` arm target in front of the shoulder, so it rides the torso turn. The punch is then a short arm raise to horizontal plus the torso turning through. An arm swung down and behind the body reads as a wide haymaker, so keep that for heavy or wind-up attacks only. A floating stand holds the pulled-back arm horizontal instead (see [the approved recipe](#floating-stand-attacks-the-approved-recipe)).
- **Two stages for heavy punches.** First the torso turns away. Then the deepest load turns the torso 45–50°, with the back almost toward the target. Route the arm low and out to the side. A pull-back that passes over the shoulder flips the arm's twist and pops on release.
- **Hit.** Ease out over 2–3 frames into the contact pose. Turn the torso 30–38° through neutral, pitch it 24–27° in and tilt it 12–15° toward the punching side. Drop it 0.12–0.14 studs. The arm is horizontal along the target line, with a corkscrew of about 90°. The lead leg pushes 4–6° further forward, and both legs turn with the hips.
- **Bounce and recoil.** Two frames after contact the arm bounces back about 8–15° low and the torso un-turns about 4°. Two frames later it re-extends almost to the line. Put an `ease_out` on the hit key so the bounce leaves fast.
- **Follow-through.** The fist then holds the target line for about 3–5 frames while the body keeps settling by a few degrees.
- **Chain.** The next strike loads from the twist of the previous one: the off fist drops low and out while the striking fist returns to the guard.
- **Recover.** Dip the torso slightly below idle, then rise into the idle pose on the last key so the clip chains into a combo.
- **Review cameras.** Check the leg triangle in an orthographic front view and the split and lean in an orthographic profile. Check the read in an over-the-shoulder view from behind the attacker, which is how battlegrounds players see it. A target rig in the scene blocks these views, so hide it while posing.

[`double_punch.py`](../../scripts/examples/double_punch.py) is a tested rear cross and lead punch built this way. Its largest per-frame rotation is 73.5° on the right arm at the release, and under 14° on the legs. Because stance legs are fixed angles and not solved to the floor, the feet sink up to about 0.4 studs at the hits and slide up to about 0.18 studs as the torso travels. Check this in Studio before shipping, and reduce the torso drop if it shows.

## Other action types

Each type has lessons and video references in the [R6 reference library](r6-reference-library.md). Limbs only rotate throughout.

| Type | Core poses | Key rules |
| --- | --- | --- |
| Kick | Wind-up (knee chamber) → impact → exaggerated impact → follow-through | The whole leg swings forward 50–60° for the chamber, then snaps to waist height. The torso leans away to counterbalance and drops slightly, and the arms swing out. |
| Weapon swing | Pull back (two steps) → apex → slash on target → overshoot and bounce | Pose the torso first. Switch the lower shoulder at the swing and keep the eyes on the target. On a one-handed swing the free arm guards, then flies back. Action priority. |
| Idle | One held pose → breath → the same pose, over 60–90 frames | Only the chest, arms and head move, by 1–2°. See [Idle and held poses](#idle-and-held-poses). Idle priority. |
| Jump | Start (crouch) → air → heavy landing | Skip or shorten the anticipation in gameplay clips so the jump starts on the press. Movement priority. |
| Knock-back | Launch → tumble → land | Animate travel, height and rotation on separate controls, then re-pose the limbs each rotation. |

## Combat systems

These patterns come from battlegrounds, stand-game and combat-system showcases in the [R6 reference library](r6-reference-library.md#combat-system-showcases). They describe how top combat games make rigid R6 bodies read as fast and heavy. Timings are measured from sampled video frames: treat them as starting points. The [R6 technique digest](r6-technique-digest.md) adds parries, stuns, grabs, deaths, traversal, weapons and emotes from a 227-video study. Evidence labels: (Measured) means measured in Roblox Studio; (Unverified) means a footage observation to tune in Studio.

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

Finish an uppercut with the arm driven up and forward from the shoulder, the fist above the forehead and the arm 20–30° in front of vertical. A vertical arm hides behind the head from the front. [`m1_combo.py`](../../scripts/examples/m1_combo.py) is a tested three-hit chain: lead jab, rear cross and an uppercut finisher, posed slowly and retimed to fight speed.

#### Animating the target

Author the target in the same scene as the attacker so contacts are measured, not guessed. [`copy_rig()`](../../scripts/r6_bake.py) adds a second rig that shares the mesh and bones. Write its spec as if it faced −Y at the origin, then place it with `copy_rig("Target", (0, -d, 0), 180)` so it faces the attacker. [`m1_combo_target.py`](../../scripts/examples/m1_combo_target.py) is the tested reaction set for the chain.

1. **Place the target from the reach.** Measure the attacker's fist at each contact frame. Put the target's front where the jab and cross land at full extension. In the tested chain the two rigs' origins are 4.75 studs apart.
2. **Close the distance for a short-range finisher.** An uppercut passes chin height only about 1.5 studs in front of a planted attacker, far short of a jab. Shuffle the stance forward one stud before the finisher (lead foot, then rear, each lifted mid-step), as battlegrounds chains creep forward. Have the stunned target stumble toward the attacker doubled over (torso pitched 35° forward), which puts its chin on the uppercut's path.
3. **React on the contact frame.** Key the target's pre-hit pose on the attacker's contact frame and the reaction peak one or two 30 fps frames later, with ease-out so it snaps. Alternate the twist with the hand that hit: the jab pushes one shoulder back, the cross the other. The head snaps back further than the torso.
4. **Check contact on the mesh.** At each contact frame, measure the gap between the fist block and the target's torso or head. Aim for touching to about 0.1 studs of overlap. If the fist sinks further, key the reaction half a frame earlier.
5. **Launch and land.** Rotate the target backwards through the flight on `through` keys, with straight limbs trailing. Land it on its back with one small bounce. A lying R6 body needs its torso centre about 0.6 studs up (the head is 1.2 studs deep), with the chin tucked: a head tipped back goes through the floor.
6. **Keep a limp body rigid too.** Give flung arms and dangling legs as directions (`reach`) through the flight. A ragdolled limb still turns about its socket and never changes length.

In the game, the target's reactions are separate clips (hit-left, hit-right, stun, launch, land), played by the combat script when a hit registers. Authoring them against the attacker in one scene is how the timing and spacing get checked.

#### Weak points found when testing a chain, and their fixes

A first pass at a chain usually has the right timing but poses that are too safe. These came from reviewing the M1 chain against the references, in profile and from the front, then reworking it. Values are torso pitch, yaw and root height in the `r6_bake.py` spec, with the guard at a torso height of 2.9 studs.

| Weak point | Fix |
| --- | --- |
| Strikes look upright in profile | Pitch the torso 25–35° toward the target at contact (the guard is about 6°), drop the torso about 0.1–0.2 studs below guard (more splays the legs) and move it about 0.3–0.55 studs toward the target. Counter-pitch the head by roughly the extra lean so the eyes stay on the target. Judge this in true profile: the front three-quarter view hides lean. |
| The finisher has no lift | Exaggerate both ends. Sink about 0.25 studs below guard (the legs splay to about 30°) with 30° of forward pitch and the torso coiled 40° away. Then rise to standing height and arch back 20–27°, and keep arching into the follow-through. |
| The off arm hangs | Fling it back and out, behind the shoulder: in torso space about 1.5 studs back and 1.5 studs out from the centre, at mid-torso height. Hold it there through the follow-through. |
| The off arm flips going to or from the counterweight | An arm swung straight from in front of the shoulder to behind it passes through vertical, where its twist flips. Route it both ways through a low breakdown with the hand down past the hip. |
| The rear foot slides | If a foot travels more than about half a stud while the body rises or settles, step it. Key it lifted about 0.4–0.5 studs at the middle of the move. Do not drag it along the floor. |
| A planted foot lifts off the floor | Rolling or pitching the torso raises a hip: 10° of roll lifts one hip about 0.17 studs, and an arch of 22° at full height leaves both feet in the air. Lower the torso on that key. `bake()` reports each leg's largest contact error. |
| A floating stand looks as if it stands on air, or its legs thrash | Legs hanging straight down read as standing; legs that swing with every punch look busy. Trail them 28° and 16° back with `stance(-28, side, yaw / 5)` and move them with `hip_offset`. See [the approved recipe](#floating-stand-attacks-the-approved-recipe). |
| A punch looks like a wide swing | The arm swings down and behind the body on the pull-back. Pull the shoulder back with the torso turn and keep the arm pointing forward. See [Attacks aimed at someone](#attacks-aimed-at-someone). |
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
| Parry | A fast outward sweep of both arms | On success, a flash then a ring of sparks. The parried attacker flings both arms wide in one frame, holds them 0.25–0.45 s and is back to neutral about 0.75 s after the flash (Unverified). One preview showed about 0.5 s; five later sources hold shorter ([digest](r6-technique-digest.md#stuns-defence-and-reactions)). |
| Guard break | The blocker hunches forward with the arms hanging | Hold the hunch 0.25–0.5 s with a dark burst, inside a guard-break stun of about 1 s ([digest](r6-technique-digest.md)). A critical guard break can freeze about 0.5 s as hit-stop. |

Sources: [Parry-Based Combat System](https://www.youtube.com/watch?v=d3NkSxD58Js&t=51s), [R6 Parry Based Combat System](https://www.youtube.com/watch?v=38HzvcQi-GM&t=20s), [Parry-Based Combat X Dynamic Movement](https://www.youtube.com/watch?v=uPLoVDUfoO0&t=63s).

### Movement

| Move | Pose |
| --- | --- |
| Dash | 0.3–0.5 s. Lean 15–30° toward travel; a side dash tilts 45–70° with the legs scissored. Acrobatic variants: a cartwheel side dash and a backflip back dash. Afterimages or limb trails can carry a dash whose pose is barely seen. |
| Double jump | First jump: arms spread almost horizontal, one leg swung up. Second jump: a tucked front flip. Fall: arms wide again. |
| Wall climb | Facing the wall, both arms raised high and alternating, then a vault over the top. |
| Wall run | Body turned sideways along the wall, then a kick-off with the legs trailing and one arm reaching forward. |
| Run | Torso leans 15–20° forward with pumping arms. Build it from the walk-versus-run rules below. |

Flips, cartwheels and tucks hide the fact that R6 limbs cannot bend, so they are worth more than subtle leg work on a movement clip.

### Stands and barrages

- Place the stand 1–1.5 studs behind and to one side of the user at shoulder height, overlapping the user's silhouette. On cinematic cuts the stand mirrors the user's pose.
- A barrage alternates straight punches with the arm fully horizontal at contact and the torso twisting 30–45° each way. Start at about 6 punches per second, a 0.33 s pose cycle in which both arms strike (Unverified). The 2026-12-03 stand study saw the cadence roughly double mid-barrage; two later barrages sampled over 0.5–0.7 s held a steady rate, so treat the speed-up as optional (Unverified).
- Animate the stand as a second rig, and the victim as a third, in one scene so the contacts line up (`copy_rig()`; see Animating the target).

Sources: [Josuke Barrage](https://www.youtube.com/watch?v=EI8m7oVcdz8&t=12s), [Star Platinum beatdown concept](https://www.youtube.com/watch?v=G55JNoAJnfE&t=8s). See the [technique digest](r6-technique-digest.md#game-specific-references).

#### Floating stand attacks: the approved recipe

The user approved this stand double punch on 2026-12-03 after eleven review rounds. Start every floating stand attack from it: copy [`stand_double_punch.py`](../../scripts/examples/stand_double_punch.py) and change the moves, not the body mechanics. The approved key poses are in [images/stand-double-punch-keys.jpg](images/stand-double-punch-keys.jpg): over the shoulder on top, profile below; columns are guard, right load, right hit, bounce, left load and left hit (baked frames 0, 14, 20, 24, 38 and 44). It is a render of the plugin's own example, not a frame from someone else's video. A stand floats only when the user asks; otherwise its attacks are grounded (see [Attacks aimed at someone](#attacks-aimed-at-someone)).

**Legs: one held pose, positioned by the hips.**

| Setting | Value | Why |
| --- | --- | --- |
| Leg angle | Right 28° and left 16° behind vertical, away from the target; splayed 5° and 7° out | Trailing legs read as flying at the target. Legs angled forward toward the target were rejected. |
| Leg form | `stance(-28, -5, yaw / 5, 8)` and `stance(-16, 7, yaw / 5, -6)` on every key | A world direction that follows a fifth of the torso turn, so 50° turns barely move the legs. `hang` legs ride the full turn and swing about 60° between punches; the user rejected that as busy. |
| Leg position | `"hip_offset": (0, -0.5, 0.4)` in the spec | Moves both hip joints 0.5 studs forward and 0.4 up, so the whole legs sit in front and higher. "Further forward" meant this position, not a bigger angle: a 48° forward angle was rejected. |
| Body | Torso centre 3.45 studs up; leaning 4° toward the target at rest | |

**Arms: pull back the shoulder, punch past the socket.**

| Phase | Frames (30 fps) | Torso | Punching arm |
| --- | --- | --- | --- |
| Guard | 0 | Turned 10°, leaning 4° in | Both fists at the face, crossed slightly |
| Load | 5–7 | Turns 44–52° away, draws back 0.2–0.3 studs, `ease_out` on the last load key | **Horizontal**, pointing forward and a little out in torso space (`local` target about (∓1.5, −1.3, 0.5)), so the turn carries it back and the fist still faces the target. Raise the target to compensate if the torso pitches on that load. Never swing it down or behind the body. |
| Hit | 10 (3 frames after the load) | Turns about 50° through, pitches 24° in, tilts 12°, lunges about 0.85 studs; `ease_out` | `reach` along the target line, corkscrewed 90°, with `"extend": {"Right Arm": 0.6}`: the arm slides 0.6 studs out of its shoulder along the punch |
| Bounce | 12 | Un-turns 6°, settles 0.13 back | Drops about 8° and eases to `extend` 0.35 |
| Re-extend | 14 | Turns back 4° | Back on the line, `extend` 0.55 |
| Next load | 17–19 | Stays turned from the hit, which loads the other side | `extend` returns to 0; the other arm takes the horizontal load pose |
| Recover | 32–40 | Dips, then back to the guard | Both arms back to the guard |

The fist lands about 4.3 studs ahead of the stand's start, so place the target with its front there (origin at y = −4.8 for a stand at the origin). The off arm holds a tight guard at the face during each hit.

**Workflow.**

1. Copy the example and change only the moves. Keep the leg, hip offset, pull-back and extend rules.
2. Bake with `bake(SPEC)`. Check `pops`: the releases reach about 34° per 60 fps frame on the torso and 31° on the arms; everything else stays under about 15°.
3. Run `pose_report(armature, frames)` on the load, hit and recover frames. On loads, the punching arm's `elevation` is within 5° of 0 and its `off_line` stays under about 80°. On hits, `off_line` is under 10°. The legs' `forward` stays within 2° of −28 and −16 on every frame.
4. Measure the fist (the arm bone's tail) at each hit and place the target's front there.
5. Render the over-the-shoulder, profile and three-quarter views with the target visible, real time and quarter speed, and send both videos. Compare the frames with the key-pose sheet.
6. Change one thing per review round and record it. In the approved run, users asked three times for more pull-back and reach, so start exaggerated.
7. `hip_offset` and `extend` move limbs out of their sockets. Use them only on stands. Mark the clip's KeyframeSequence with `IntendedOffsets = true` so the [socket audit](#fixing-existing-animations-in-studio) keeps the offsets, and check playback of the Motor6D offsets in Studio before shipping.

### Readability and cinematics

At gameplay distance, R6 limb poses are small. The strongest showcases sell every hit with effects timed to the contact frame. Use a whole-body colour flash on the victim, sparks or a ring at the contact point, a status label, a screen tint when the player is hit, and a crater or long knockback on finishers. Put each contact on an animation marker and play the effect from `GetMarkerReachedSignal` on the client (see the [polish guide](../polish/guide.md) and the emit-all pattern in [VFX recipes](vfx-recipes.md)). In Moon Animator, tick Animation Events on the rig (Edit Item) and add events on its track. Only the event names and parameters export, not the preview code. An invisible part welded to the rig with named attachments (impact, kick hit, ground dash) gives each effect a fixed spawn point.

Cinematic beatdowns are authored camera sequences, not dynamic cameras. Cut every 0.25–0.75 s between close-up, low hero, over-the-shoulder and overhead shots. Roll the camera 10–30°, with a letterbox that rolls with it, and flip the roll between cuts. Use a one-frame silhouette impact frame on the biggest hit, and follow the next one with its inverse. Gate flashes and impact frames behind the game's reduced-flash setting. Key fewer, stronger poses: the cuts supply the speed.

## Walk versus run

At 60 fps these were good starting strides: Walk 56 frames (about 0.93 s), Run 36 frames (about 0.60 s). Key the first contact at frame 0, the opposite contact at half the stride, and repeat the first contact at the end. Loop playback stops one frame before the closing key so that pose does not play twice.

| Phase | Walk | Run |
| --- | --- | --- |
| Contact and load | One foot reaches while the other finishes support. Chest banks toward the loaded side. Torso mostly upright. | Lead with one foot and the opposite arm, with forward lean. Let the reach settle briefly. |
| Passing | Trailing foot passes the supporting foot. Arms swing about 20–30° each way, clear of the hips. | The leg swings through quickly. Arms pump 40–60° from the shoulder. |
| Push and recovery | At least one foot stays near the floor. | Rear leg extends, brief flight. Pelvis stays level while the legs swing under it. |

Mirror the two contacts with sides exchanged, then adjust hand paths and reversal timing on each side separately. Give the torso's rise and fall ball-bounce easing (slow out of contact, slow in at the top), and let the head and chest drag a frame or two behind the hips. For more energy, increase the contrast between a held reach and a quick passing pose before adding bounce. A sped-up walk is not a run; the run needs its own flight and recovery shapes.

In a hand-keyed Blender walk, a good build order is: torso tilt, contact pose (with IK foot targets if the rig has them), side-to-side shift, down and up poses, passing pose, foot arc, torso rotation and arc, head offset, stance width. On a 60-frame cycle, key the torso every 7.5 frames (contact 0/30/60, down 7/37, passing 15/45, up 23/53) with auto-clamped Bezier handles, so the torso traces a figure-eight from behind. Mirror with Copy Pose and Paste X-Flipped Pose, repeating every change on the other side. Duplicate the keys a full cycle before 0 and after the end, so the curves stay continuous across the loop seam. Too much forward tilt or torso rotation reads as waddling; legs that kick forward too early are fixed by retiming those keys a few frames later, not by re-posing.

## Blocking, spacing and easing

Four Roblox animation Shorts studied on 2026-12-04 (listed under [Sources](#sources)) teach one workflow. The steps below separate what the videos show from Rodex's own mapping.

1. **Block key poses, then fill.** Pose-to-pose beats posing every frame in order: a 2026 Short contrasts a "noob" keying every frame with a "pro" who blocks a few key poses first. In Rodex, write the spec's key poses, then preview them held with `R6Clip.stepped(spec)`. It returns a copy named `<name>Blocking` in which every pose holds until the next key. In Blender, select all keys and set Key → Interpolation Mode → Constant. Approve the held poses before adding breakdowns.
2. **Lead with the driving part.** In the Moon Animator Short, the pointing arm is keyed alone first, then the torso, head and other arm are keyed to follow it, then the feet. Key the part that carries the action through all its poses before the parts that react to it.
3. **A gesture's key poses.** That arm runs through anticipation, drag, a middle pose, an exaggerated overshoot, more drag and follow-through, with a small wiggle as it settles.
4. **Spacing is the easing.** Most motion starts slow, speeds up and slows into the end. A wave with four poses and linear interpolation looks robotic. Preset curves make it smoother, but two of the videos key the spacing by hand with linear interpolation instead, for control. The Moon Animator version zooms the 60 fps track until the ruler counts in fives, keys every 5 frames (twos at 24 fps), sets Ease Style to None and moves each key a small step. In Rodex this spacing is automated: [`r6_bake.py`](../../scripts/r6_bake.py) bakes every frame from monotone cubics with `ease_out` and `ease_in` segments. With `R6Clip`, add breakdown keys where the speed changes and keep `Linear` between them. The Animator's linear blend is not exactly linear (see the engine facts below).
5. **Contacts arrive at speed.** Do not ease into a collision with something solid. The ease video shows a limb hitting a wall and a ball bouncing on the floor; easing into either looks off. Use `ease_in` (r6_bake) or `CubicV2` + `In` on the key before a floor or wall contact, and leave from the contact fast. Rodex reading: strikes on a target keep the approved rule of easing out into the contact (see [Attacks aimed at someone](#attacks-aimed-at-someone)), because hit-stop and effects sell the impact. This rule covers bounces, landings, slams and walls.
6. **Keep planted feet planted.** The Moon Animator Short adds animatable ball anchors at the feet and uses the ghost model (B) to place them. `r6_bake.py` solves legs keyed at z = 0 to the floor every frame; in Studio, check the feet between keys as the review checklist says.
7. **Polish last.** Make each movement flow into the next, then do polishing passes.

**Blender export through a third-party add-on.** One Short exports with the community "Roblox Animations Importer/Exporter" Blender add-on and its "Blender Animations" Studio plugin: install the add-on (Edit → Preferences → Add-ons → Install from Disk), open the R6 rig file, pose the armature in Pose Mode with Auto Keying on, then use Rbx Animations → Export animation and paste the result into the Studio plugin's Import animation before uploading. The files come from a Google Drive link in the video's comments. Treat them as untrusted and read the `.py` before installing it. Rodex's own path, [`export_luau`](#workflow-in-blender), needs no add-on or Studio plugin.

## Tucked limbs: implied knees and elbows

Reference packs for R6 (sword crouches, raised-knee guards, seated and kicking poses, studied 2026-12-04) shorten a limb's visible length to suggest a bend. A crouching leg that stays vertical but sits higher, with its top inside the torso, reads as a bent knee. A thigh raised forward and pushed back toward the hip reads as a knee drawn up. An arm pulled into the shoulder reads as a bent elbow. The blocks never stretch or split.

**The rule: the limb must cover its joint.** The joint is the Motor6D's C0 point on the torso (shoulder or hip). If that point lies inside or on the limb block, the limb reads as attached, whatever its angle. `R6Rig.socketGap(part, transform)` returns the distance from the joint to the block (0 when covered), and `R6Clip.validate` rejects any limb or head pose whose gap exceeds 0.05 studs unless the clip sets `intendedOffsets`.

**`slide`, in studs, moves a limb along its own long axis.** Positive slides it toward its joint (a tuck); negative pushes it out. It stays covered for arms between −0.5 and +1.5 (the shoulder sits 0.5 below the arm's top) and for legs between 0 and +2 (the hip sits on the leg's top edge), at any rotation. A torso-space `offset` on a rotated limb moves the joint diagonally through the block: on the first Studio pass, a leg rotated 38° and moved up and forward in torso space opened a 0.36-stud gap; the same pose with `slide` had none.

**From mocap, shift the arm toward the missing elbow.** When retargeting a captured or R15 arm, placing the R6 arm's shoulder point halfway along the source upper arm and aiming the block at the wrist reads as a bent elbow and keeps the shoulder covered; the matching leg shift opens a hip gap. See [Mocap and retargeting](r6-mocap-and-retarget.md#r6-implied-elbows-and-knees-from-mocap).

**Plant a leg under a lowered torso by sliding it.** For a leg at angle θ from the torso's vertical, a torso drop of d needs a slide of about d / cos θ to keep the foot on the floor. Check the lowest corner of the foot.

**Limits seen in Studio.**

- An arm raised over the shoulder (out 150° or more) sinks into the torso and pokes through its front when slid 0.7. Keep raised-arm slides at about 0.3 or less.
- A slide blended from rest together with a large rotation opens a small gap partway, because the Animator interpolates the joint's position in a straight line while the rotation turns. The worst measured was 0.088 studs, on an arm slid 0.45 into a guard from rest. `R6Clip.validate` samples each blend at a quarter, half and three quarters and reports a gap above 0.1 studs. Add a breakdown key or change the slide less between keys.

| Pose | Torso | Legs | Arms |
| --- | --- | --- | --- |
| Sword crouch | `offset (0, −0.75, 0)`, forward 10, yaw 14 | forward 8 and 40, slides 0.85 and 0.95 (both planted) | sword arm forward 22, twist −25, slide 0.15; other arm out 24 |
| Raised-knee guard | `offset (0, −0.3, 0)`, forward 12, yaw −22, tilt 5 | support leg forward −6, slide 0.51 (planted); knee leg forward 80, out −8, slide 0.7 | guard arm forward 80, out −40, slide 0.45 (across the chest); other arm forward 45, slide 0.2 |
| Two-handed overhead | `offset (0, 0.4, 0)`, forward −10 | lifted knee forward 75, slide 0.7; other leg forward −15 | both forward 164–168, out −36 to −38 (hands meet over the face) |
| Seated | `offset (0, −1, 0)` | forward 78–90, slides 0.5–0.6 | forward 30–35, slide 0.2 |
| High kick | `offset (0, −0.15, 0)`, forward −22, yaw 15 | kick leg forward 115, slide 0.3; support leg forward −12, slide 0.22 (planted) | arms flung out 30–40° for balance |

Each pose was built with these values on a default R6 rig in Studio on 2026-12-04, blended from rest by the Animator, and measured on every eighth of the blend. Every key had a gap of 0.000 studs and every planted foot sat on the floor. Head yaw is set against the torso yaw in every pose so the face stays on the target. Review each pose from the front, side, back and front three-quarter view; a tuck that reads in three-quarter view can hide the thigh in profile.

**Motor6D, in short.** `Part1 = Part0 * C0 * Transform * C1:Inverse()`. C0 and C1 are the rig's fixed joint frames; leave them alone. The Animator writes `Transform` every frame, so poses belong in keyframes, and a procedural layer writes `Transform` after the Animator (in `RunService.PreSimulation`). A Pose's CFrame is that `Transform`: its position moves the joint in C0's frame, which is why `R6Rig.transform` builds it from torso-space values.

## Workflow in Roblox Studio

1. **Inspect the rig.** Confirm the Humanoid uses R6. Find HumanoidRootPart, the Animator and the six Motor6Ds, and follow each joint's Part0 and Part1. Usually RootJoint connects HumanoidRootPart to Torso and the other five joints hang off Torso. The model's PrimaryPart may differ from the joint root; use the joint chain.
2. **Ground the preview.** If the rig stands above the floor in Edit mode, preview on a grounded copy so a placement offset is not mistaken for a hop.
3. **Block contacts in Animation Editor.** Create a clip and block both contact poses. Rotate the limbs and the head and move the torso. To tuck a limb, move it along its own long axis only (local move handles), so the block still covers its joint. Scrub away and back to confirm each key was recorded.
4. **Fill passing and push-off,** applying the posing rules above to both sides together.
5. **Close the loop.** Copy the opening pose to the end time, enable looping and set Movement priority for locomotion.
6. **Save the editable clips.** Animation Editor stores them under `ServerStorage.RBX_ANIMSAVES`; the rig's `AnimSaves` ObjectValue points at its folder when several rigs share a name. Gameplay playback needs a published animation ID that the experience has permission to use.

### Authoring keyframes with Luau

Build clips from a typed spec with the reference modules in `roblox/src/shared/`: [`R6Rig`](../../../../roblox/src/shared/R6Rig.luau) holds the default joint data and turns named angles into a Motor6D transform, and [`R6Clip`](../../../../roblox/src/shared/R6Clip.luau) validates a clip and builds its KeyframeSequence. Copy both into `ReplicatedStorage.Shared` (or run them from the command bar) and read their exported types before writing a spec: `R6Clip.Spec`, `R6Clip.Key` and `R6Clip.PartPose` list every field an agent may set.

```luau
local R6Clip = require(ReplicatedStorage.Shared.R6Clip)

local jab: R6Clip.Spec = {
	name = "Jab",
	priority = "Action",
	looped = false,
	keys = {
		{ time = 0, poses = {
			Torso = { yaw = 10, offset = Vector3.new(0, -0.1, 0) },
			["Right Arm"] = { forward = 60, out = -20, easing = "CubicV2", direction = "Out" },
		} },
		{ time = 0.07, markers = { Hit = "jab" }, poses = {
			Torso = { yaw = -25, forward = 12, offset = Vector3.new(0, -0.13, 0) },
			["Right Arm"] = { forward = 90, out = -8, twist = 90 },
		} },
	},
}
local ok, problems = R6Clip.validate(jab)
local sequence = R6Clip.build(jab)
```

**Angles, in degrees, as the character sees them.** All six were checked by playing built clips on a default R6 rig in Studio on 2026-12-04.

| Part | Field | Positive means |
| --- | --- | --- |
| Arms and legs | `forward` | The free end swings toward the facing direction (a raised arm, a kick) |
| Arms and legs | `out` | The free end swings away from the body, on either side |
| Arms and legs | `twist` | The limb's front face turns outward, on either side |
| Torso and head | `forward` | Lean or nod toward the facing direction |
| Torso and head | `tilt` | The top tips toward the character's left |
| Torso and head | `yaw` | Turn toward the character's left, as `CFrame.Angles(0, θ, 0)` does |
| Torso | `offset` | Studs in the root part's space: +Y up, −Z forward |
| Head and limbs | `slide` | Studs along the part's own long axis toward its joint (a tuck); negative pushes it out |
| Head and limbs | `offset` | Studs in torso space; allowed when the part still covers its joint |

Limb fields mirror, so equal numbers on both sides give a symmetric pose. `r6_bake.py` uses world sides instead (`side` and `twist` are toward the character's left on both legs); convert when porting a spec. Order of application: twist, then out, then forward, so `forward = 90, out = 30` is a horizontal arm angled 30° out.

**Blocking preview.** `R6Clip.stepped(spec)` returns a copy whose poses all use `Constant` + `Out`, so each key pose holds until the next key. Build and play it to review the key poses before splining. Measured in Studio on 2026-12-04: a 120° arm key held at 0° until 0.5 s, then jumped, while `Linear` passed 60° at 0.25 s.

**Validation.** `R6Clip.validate` returns every problem, not the first. It rejects HumanoidRootPart poses (the root carries no joint: pose Torso), tilt or yaw on a limb, a limb or head offset or slide that leaves a gap of more than 0.05 studs at its joint, or a blend between two keys that opens one of more than 0.1 studs, unless `intendedOffsets` is set (limb translations stay within 2 studs either way; the approved stands slide an arm up to 1.36 studs out of the shoulder, and the [clip library](r6-clip-library.md) HeavyPunch lunge sets its rear leg 1.6 studs off the hip), `slide` on the torso or beyond ±1.5 studs, a part that appears after the first key without being keyed there, key times that do not increase, a looped clip whose last pose differs from its first, and any turn above 170° between two keys of one part. That last rule exists because keys interpolate the short way round: add a breakdown key.

**Engine facts the builder relies on** (measured in Studio on 2026-12-04 by stepping `Animator:StepAnimations` on registered clips):

- **A Pose's easing describes the segment that leaves it**, toward the next key. The documentation says the same.
- **Legacy `Cubic` swaps In and Out.** `Cubic` + `In` leaves fast and settles; `Cubic` + `Out` starts slow. `CubicV2`, `Elastic` and `Bounce` follow the usual naming: `Out` leaves fast and settles into the next key. `R6Clip` rejects `Cubic`. The strike rule "ease out into the contact" is `CubicV2` + `Out` on the key before contact.
- **`Constant` + `In` jumps** to the next key's value at once; `Constant` + `Out` holds the current value until the next key.
- **Linear is not exactly linear.** The Animator blends rotations with normalised linear interpolation, so a 90° segment is 21.6° in at a quarter instead of 22.5°. Large single segments speed up through the middle; bake dense keys (or use `r6_bake.py`) when the path matters.
- **Only keyed joints should have a Pose.** A Pose with `Weight = 0` leaves lower-priority tracks in control, so `R6Clip` writes HumanoidRootPart and an unkeyed Torso that way. An identity Pose with weight 1 holds the joint still and overrides lower tracks. A full-body idle at Idle priority therefore freezes the walking legs of the default Core walk; leave the legs out of an upper-body clip.
- **Previewing in Edit mode.** `KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)` gives a temporary ID. The loaded track's `Length` is 0 until it finishes loading, so wait for it before `Play`. Then `track:AdjustSpeed(0)`, set `TimePosition` and call `Animator:StepAnimations(0)` to pose the rig. Parts follow the formula below exactly. A dummy made with `Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)` had its pivot 1.5 studs above HumanoidRootPart. That method is now deprecated; use `Players:CreateHumanoidModelFromDescriptionAsync` with the same arguments, and confirm the pivot offset on its dummy.
- `R6Clip.onMarkers(track, handlers)` connects `GetMarkerReachedSignal` for each marker name; a marker fires with the value given in the spec.

The underlying relation, for clips built by other means: each Keyframe holds a Pose tree named after the parts in the Motor6D chain (HumanoidRootPart, then Torso, then Head and the four limbs), and a child Pose's CFrame is the joint's Transform. Given the parent and child part frames you want, both in the same space:

```luau
local relative = parentFrame:ToObjectSpace(childFrame)
childPose.CFrame = motor.C0:Inverse() * relative * motor.C1
```

This follows from `Part1 = Part0 * C0 * Transform * C1:Inverse()`. For limbs and the head, keep only the rotation, so no part leaves its socket. Use each shoulder's and hip's own C0 and C1, since the left and right joint frames are turned in opposite directions. `R6Rig.joints` holds the default values; `R6Rig.fromRig(model)` finds the six Motor6Ds on a real rig.

### Fixing existing animations in Studio

Clips made by moving limbs away from their sockets show the shoulder and hip gaps. `R6Clip.auditSockets(sequence, fix)` lists every limb or head Pose in a KeyframeSequence whose joint lies outside its block, and with `fix` strips that Pose's translation. Tucked poses that still cover the joint are not listed. A stand clip that uses `hip_offset` or `extend` moves its limbs on purpose: mark its KeyframeSequence with the attribute `IntendedOffsets = true`, and the audit still lists those offsets but never strips them.

Animation Editor saves editable clips under `ServerStorage.RBX_ANIMSAVES`. Run the audit first with `fix = false`. Stripping the translation keeps each limb's angle, but a pose that relied on the offset (a hand meant to rest on the hip) needs re-aiming after the fix. Re-publish the clip afterwards, since the game plays the published animation ID. In a marked stand clip, compare the listed offsets with the spec instead: hips at `(0, -0.5, 0.4)` in torso space, arms out of the shoulder by no more than the largest `extend` (0.6 studs in the approved punch). Any other offset is a gap to fix by hand.

## Workflow in Blender

1. **Prepare the rig.** Save an editable copy. In front and side orthographic views check facing, symmetry and floor height. In Pose Mode, rotate each limb bone and confirm the block turns about its socket and stays attached.
2. **Create one Action per gait** with the stride lengths above.
3. **If the rig is a single joined mesh,** split it into the six parts by mesh island and assign each island rigidly to one bone. Group islands by bounding box, not centroid alone: end-cap planes sit exactly on part boundaries and are easy to misassign. Put each limb bone's head on its Motor6D pivot (see Rigid limbs) and lock limb and head location. `rig_from_mesh(name, face="+Y")` in [`r6_bake.py`](../../scripts/r6_bake.py) does this in one call: it bakes the object transform into the mesh, centres the feet at z = 0, turns the rig to face −Y (pass the axis the face decal points along), builds the seven bones and weights each island. It assumes 1 unit = 1 stud and standard part sizes. In your own setup scripts, call `view_layer.update()` after changing an object's transform: until then its `matrix_world` is stale.
4. **Pose in profile** with Rotate on the limbs and the head, and Move only on the torso. Key rotation on the limbs and location and rotation on the torso. Scrub off the frame and back to confirm the keys.
5. **Script poses in world space where it helps.** Compute each block's world matrix (a rotation about its pivot, axis and twist) and set the pose bone's armature-space matrix, parents first, updating the view layer between bones. Keep quaternion signs continuous between keys (negate a key whose dot product with the previous key is negative), or the interpolation can spin the long way round. In the UI, Pose → Flip Quats (Alt+F) fixes a single key. In Blender 5 (verified on 5.2.2), F-curves live under `action.layers[].strips[].channelbags[].fcurves`; `action.fcurves` does not exist.
6. **Bake every frame from smooth controls.** Bone-rotation blending between distant keys does not follow the arm path you intended: the fist can swing through the body between two good key poses. Instead, describe each key pose as a small set of controls (torso centre, yaw, pitch and roll, head yaw and pitch, and per limb a target or direction and a twist). Interpolate each control with a monotone cubic (Fritsch–Carlson slopes: zero at turning points, no overshoot), aim the rigid limbs on every frame and key every frame. Store arm targets torso-local so the guard rides the body as it turns. Give an arm held along a world line (a punch) as a reach, so it stays on that line while the torso moves. For the strike segment, replace the cubic with an ease-out (`1 - (1 - t)^2`) so the punch leaves fast and settles into the hit. Retime by remapping key frames with `retime()`; the poses do not change. Measure the per-frame rotation of each bone after baking: the largest step should fall on the release frame only.

   [`scripts/r6_bake.py`](../../scripts/r6_bake.py) does all of this. In Blender, `exec` the file, then call `bake(SPEC)`; it returns the frame range, each bone's largest per-frame rotation and each leg's largest floor-contact error. Keys are authored in 30 fps frame numbers and baked at 60 fps by default (`key_fps`, `bake_fps`), which doubles the samples the engine interpolates between and halves the largest per-frame step; the timing in seconds does not change. Tested specs show the format: [`heavy_punch.py`](../../scripts/examples/heavy_punch.py), [`front_kick.py`](../../scripts/examples/front_kick.py), the three-hit [`m1_combo.py`](../../scripts/examples/m1_combo.py) with its target, [`idle_poses.py`](../../scripts/examples/idle_poses.py) and the grounded [`double_punch.py`](../../scripts/examples/double_punch.py). Arms interpolate in torso space and legs in world space, except `hang` legs (floating characters), which interpolate in torso space. A leg keyed at z = 0 is solved every frame so the centre of its sole sits on the floor at any hip height. Lessons from building the kick with it:
   - **Breakdown keys on arcs.** Arm targets are interpolated on a sphere around the shoulder. A swing of close to 180° between two keys (front to back) cuts through the shoulder and the arm flips. Add a breakdown with the arm hanging down by the hip and list it under `through`, so the limb passes it at speed.
   - **Pace big swings.** A limb turning through more than 100° needs about four frames at 30 fps; fewer gives steps above 40° per 30 fps frame.
   - **Older specs still run.** A bend hint and a reach length from a 3.7 spec are ignored. Raise the torso heights by about 0.4 studs, since the old specs assumed bent knees.
7. **Keep feet on the floor.** Re-solve the legs on every frame from the interpolated torso. A tilted foot's back edge dips into the floor by half its depth times the tilt, as it does in game.
8. **Export and check on the destination rig.** `export_luau(armature, name, frames=result["frames"], priority="Action", path="clip.luau")` in [`r6_bake.py`](../../scripts/r6_bake.py) samples every baked frame and writes self-contained Luau that builds the KeyframeSequence in Studio (command bar or `execute_luau`) and parents it to ServerStorage. Pass `parts=` to pose only the joints the clip owns, for example the arms of an upper-body attack that plays over the walk. Limb and head translations are written only when the spec moved them (`hip_offset`, `extend`), and then the clip is marked `IntendedOffsets`. On 2026-12-04 the tested front kick, exported and played on a default R6 rig in Studio, matched the Blender part positions to 0.0003 studs. The joint values come from `ROBLOX_JOINTS`, which a unit test pins to the values read from Studio. Limb keys carry rotation only, so the pose survives any importer. The exception is a stand clip that uses `hip_offset` or `extend`: its hip and arm keys also carry a translation, so check that the importer keeps it. Set `IntendedOffsets = true` on that clip's KeyframeSequence. Play the result in Studio and run the socket audit above.

## Review checklist

- **Sockets stay closed.** On every frame, the arms stay against the shoulders and the legs against the hips. Limb and head keys carry no translation.
- **Floating legs trailing and still.** On an attacking floating stand, check in profile that both feet stay behind the hips, away from the target, on every frame, and that the legs move only a few degrees per frame.
- **Pull-back keeps the fist forward.** Measure each arm's angle from the target line during the load. It stays within about 35° for a normal punch.
- **Commit to the pose.** In profile, a strike should lean clearly into the target, a finisher should rise and arch, and the off arm should counterbalance. If a hit pose would look normal standing still, push it further.
- **Stance triangle.** In an orthographic front view the legs form an A on every frame and never cross into an X. In profile they hold the split.
- **Two angles.** Review in true profile and in the gameplay's front three-quarter view, plus an over-the-shoulder view for attacks. Profile shows the joint angles; three-quarter shows one limb hiding another. A compact pose can hide one leg behind the hand in profile; delaying or slightly lifting the passing hand fixes it.
- **No pops.** List each bone's largest per-frame rotation. Outside the release, steps should stay small and change gradually. A step near 360° is a quaternion sign flip, not a real turn.
- **Key poses first.** Approve contact, load and peak leg drive against the reference before polishing interpolation.
- **Contacts arrive at speed.** A bounce, landing or wall hit does not slow into the contact frame.
- **Between keys.** Play through the Animator, or evaluate the mesh, at sub-frame steps. Check the lowest foot corner for floor penetration and sudden height jumps at takeoff and landing. Keyed contacts can pass while the interpolation dips below the floor.
- **Support and flight.** Walk keeps continuous support; Run has brief flight.
- **Body path.** Measure peak-to-peak hip height and shoulder travel. On the reference rig, leveling the run cut peak-to-peak hip travel from 0.657 to 0.038 Blender units.
- **Loop seam.** The start and end poses match, with no hitch at the seam.
- **Root travel.** Preview with the character moving at gameplay speed to catch planted feet sliding.
- **Several repeats at authored speed** to judge rhythm. Measurements describe the path, not the feel.

## Sources

- [R6 reference library](r6-reference-library.md): punch and combat videos with timestamped observations.
- [R6 technique digest](r6-technique-digest.md): rules from a 227-video footage study closed on 2026-12-05.
- [A Universal Time wiki, Stands and Specs](https://a-universal-time-roblox.fandom.com/wiki/Stands_and_Specs): in-game renders of held stand and spec poses.
- [Moon Animator run-cycle tutorial](https://www.youtube.com/watch?v=uMX291GehSc)
- [Blender R6 run tutorial](https://www.youtube.com/watch?v=FoKSBfFGDBI)
- Blocking, spacing and easing Shorts, studied 2026-12-04 from frames and captions: [Moon Animator smoothness tutorial](https://www.youtube.com/watch?v=clqZ8e4bHIs) (no speech; on-screen text only), [ease in and ease out](https://www.youtube.com/watch?v=jU_nO6C4qJg), [Blender to Roblox export](https://www.youtube.com/watch?v=5PpSwiQUTmc) and [noob versus pro key poses](https://www.youtube.com/watch?v=36Bq_sI-w-s) (no speech).
- [Pose](https://create.roblox.com/docs/reference/engine/classes/Pose) and [KeyframeSequenceProvider](https://create.roblox.com/docs/reference/engine/classes/KeyframeSequenceProvider) reference, read 2026-12-04; easing, weight and interpolation behavior measured in Studio the same day.
- [SyphoDev Roblox skills](https://github.com/SyphoDev-yt/roblox-ai-skills), reviewed 2026-12-04. Its traps list pointed to the `Cubic` direction swap, unkeyed-joint Poses and edit-mode stepping, each re-measured here before use.
