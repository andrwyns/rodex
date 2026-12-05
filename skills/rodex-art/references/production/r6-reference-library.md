# R6 reference library

Video references for R6 animation: punches, kicks, weapon swings, idles, walks, runs, jumps and hit reactions. Read the entries for the move you are about to author, study the listed timestamps, and pose against them. The observations are the transferable part; exact timings belong to each creator's clip.

The [R6 technique digest](r6-technique-digest.md) distils a later study of 227 public videos into rules by theme (parries and stuns, grabs, deaths, traversal, weapons, emotes, tooling), each with a timestamped link. Timestamps come from sampled frames and are accurate to about 0.1 s. These are third-party videos. Link to them and describe what they show; do not redistribute frames or re-upload the clips.

## How to study a reference

1. Open the video and pause it on each phase. Short-form videos can be sampled by seeking the page's `video` element and drawing frames onto a canvas to build a contact sheet in the browser. Crop to the character so the limb blocks are readable.
2. For each key pose, note the angle of each whole limb at its socket (forward, out, twist), the torso height, lean and twist, and whether the limbs stay attached. See [Rigid limbs](r6-animation.md#rigid-limbs).
3. Record the phase order, the rough frame spacing, the torso turn and lean, and what the non-striking limbs do.
4. Add the entry below. Keep observations specific: which limb, which direction, which phase.

## Adding a reference

Add one section per video, newest last, with: link, creator handle, tool shown, what the clip covers, timestamped observations, and the moves it informs. If the user supplies references, record that they did and the date.

## Lessons across the library

These recur across the strike references below. Apply them to every strike before tuning details. Each other animation type has its own lessons in its section.

1. **Four core poses.** Idle, wind-up, hit and recoil (doc7090). Make each a strong, distinct silhouette before adding in-betweens. For game use, end each hit back in idle so clips chain into combos.
2. **Load slower than you strike.** The load builds in stages, often with a final extra pull. Then comes a brief pause, fully loaded, before the strike. The strike itself is a few frames (MonkeyDev, `@_unfold`).
3. **Hit pose: tip the torso hard.** Push the torso almost all the way to the side and lean it forward. Let the punching limb visibly detach from the side of the torso. This pose feels wrong while posing it, but it reads (Shmolp, Nullscript).
4. **Feet stay planted; keep a triangle.** Keep the feet in the same spot through the whole strike and keep a triangle between the legs so the pose looks balanced. Stepping into a punch is a beginner habit, not the default (Shmolp). In Moon Animator, onion skin or marker spheres welded under the feet help hold them in place (WhatatoadFilms).
5. **Long, slow follow-through.** After the fast impact, slow down. The fist face stays put as if pressed against a wall while the torso keeps drifting and compresses. Then the fist un-tilts as it is pulled back (Shmolp).
6. **Dip before idle.** Drop the torso slightly below idle height on the way back, so the body rises into the idle pose (Shmolp).
7. **The head leads.** The head turns to face the target during the load and does not follow the torso rigidly (MonkeyDev, Shmolp).
8. **The arm lags the torso.** On any attack, delay the striking arm a few frames behind the torso to convey weight. Keep the strike's arc straight for a straight attack. Just before the strike, rotate the held anticipation pose slightly further toward the strike so it eases into it. Push the follow-through pose further in the strike direction (distovi).

## Punches

### Cross punch — Moon Animator 2 (`@acertaincreatorwesley`)

<https://www.youtube.com/shorts/X1SlPWUjW3k> · 5.8 s · supplied by the user, 2026-12-02

- 0.00 s: ready stance. Both forearm blocks are horizontal in front of the chest, crossing slightly. The legs are bent, with the shin blocks below and in front of the hips.
- 0.45 s: load. The torso turns away from the target and the striking arm pulls back behind the guard.
- 0.67–0.80 s: impact. The torso turns side-on to the target, and the striking forearm reaches horizontally along the target line well past the shoulder. The rear leg extends.
- 1.0 s onward: the clip repeats the punch from other angles with impact VFX.
- Re-read 2026-12-03 at 8 fps: the guard is compact, the fists crossed at the face and the head tucked. At the deepest load the torso turns so far that its back faces the camera, the punching arm behind the body. The release lands with the arm horizontal and the body low in a wide stance.
- Informs: cross punch, heavy punch, guard stance, two-stage pull-back.

### Punch practice — Moon Animator 2 (`@developer_wesley`)

<https://www.youtube.com/shorts/kiPb5uW4_Ho> · 6.9 s · supplied by the user, 2026-12-02

- 0.0–3.2 s: clean side views of a jab and cross against a partner rig.
- 0.00 s: guard. The forearms are horizontal and point forward at chest height, and the elbows sit low. Split stance with the front knee bent.
- 0.70 s: wind-up. The body drops and the rear leg loads.
- 0.85 s: impact. The punching arm is straight and horizontal. The rear leg extends diagonally back. The front shin stays near vertical under a bent knee.
- 3.6 s onward: top-down views of the same exchange, useful for torso turn amounts.
- Informs: jab, cross, guard stance, profile spacing.

### Punch animation tutorial — Moon Animator (`@_unfold`)

<https://www.youtube.com/shorts/rHfovQ7VapM> · 41 s · supplied by the user, 2026-12-02

The tutorial's on-screen steps, in order:

1. **Ready position** (about 17–23 s). The arm blocks cross horizontally in front of the torso. The legs are straight blocks swung forward from the hip, which reads as bent knees.
2. **Pull back the punch** (about 24 s).
3. **Hold torso; pull back the arm according to velocity** (about 26 s). The arm's pull-back distance follows how fast the punch will be.
4. **Anticipation** (about 28 s).
5. **Hold position: rotate the torso on the spot, keep the limbs fairly still** (about 30 s).
6. **Hold torso, release the punch** (about 32 s).
7. **Bounce and recoil, created from velocity** (about 34 s). The arm bounces back after full extension, then settles.

- 5–8 s: grey rig at the jab. One whole leg is swung forward from the hip close to horizontal, the other angled down and forward, under a torso pitched in. The straight legs held forward read as bent knees.
- 32–36 s (release, bounce and recoil): the torso is pitched far into the punch and the lead leg is swung out close to horizontal. No leg hangs vertical. The user's approved floating stand does not copy these legs: it holds them still and trailing back (see [the approved recipe](r6-animation.md#floating-stand-attacks-the-approved-recipe)).
- Re-read 2026-12-03 from frames sampled at 1 fps: an earlier note described the legs as shins with knee offsets that left the hip socket. The frames show whole straight legs rotated about the hip.
- Informs: any punch, anticipation and recoil timing, R6 strike posing, floating stand leg angles.

### How to make punch animations — Moon Animator 2 tutorial (MonkeyDev)

<https://www.youtube.com/watch?v=WZyvOpIiaYE> · 8:52 · found by search, 2026-12-02 · auto captions

- 0:52–2:30: build the load in stages. Twist the body, raise the arm and turn the head toward the target. Add more load at each step, then "one final load" that pulls the punch furthest back.
- 3:05–4:40: a brief turn, then a sharp rotation forward. The punching arm drives across the body as the other arm swings back.
- 6:18–7:45: slow the load and speed up the strike. Load, a brief fully loaded hold, then a very fast punch and a finishing follow-through.
- Informs: load staging, timing contrast.

### Animating R6 [Punch] — Moon Animator tutorial (Shmolp)

<https://www.youtube.com/watch?v=Dut4T1t8Fe0> · 16:37 · found by search, 2026-12-02 · auto captions

- 0:53–2:30: start from a boxing guard. Keep the feet in the same spot (the creator's "golden rule"). Use rotation as well as movement when re-planting a limb, so it does not snap to an identical pose.
- 3:27: keep a triangle between the legs for the centre of gravity.
- 5:15: no step forward on the punch.
- 6:51–8:30: hit pose. Tilt the torso almost all the way to the side, push the rear knee forward and detach the arm from the side of the torso. Tilt the fist and point the head forward. Frames at about 7:38 and 7:58 show the tipped torso and wide leg triangle.
- 9:00–10:15: follow-through. Slow and long. The fist face stays in place "as if hitting an invisible brick wall" while the body compresses.
- 11:18–12:30: un-tilt the fist on the way back. The head is not slaved to the torso. Dip the torso before rising into idle.
- 15:00: smooth only keyframes that are far apart.
- 7:25–7:35 and 14:20–15:05, re-read 2026-12-03 from frames at 1 fps: the hit lasts about 2 frames, the lead leg pushes forward under the tipped torso, and the clip ends on the idle pose so it chains into a combo.
- Informs: hit pose, follow-through, return to idle, combo chaining.

### M1 combos — Roblox Animation for Beginners (doc7090)

<https://www.youtube.com/watch?v=2FwaIG87LYo> · 2:06 · found by search, 2026-12-02 · auto captions

- 0:09–0:38: an M1 is four core poses: idle, wind-up (turned away from the hit direction), hit (full extension) and recoil (bouncing back opposite to the attack). Exaggerate each one with a distinct silhouette. Keep every hit in a combo the same length.
- 0:51–1:20: split each hit into its own animation for the game, ending at the next hit's idle.
- Informs: combo structure, export for scripting.

### Huge Punch — Moon Animator (Keko)

<https://www.youtube.com/watch?v=5Red6kj4bSk> · 0:14 · found by search, 2026-12-02 · no captions; frames sampled

- About 2–3 s: a lunge with the body leaning hard into the target and the punching arm fully extended. An impact frame with a stylized background freezes the hit.
- Informs: exaggerated finisher punch, impact hold.

### A generic roblox fight animation — Moon Animator (Nullscript)

<https://www.youtube.com/watch?v=dm5WJPQE738> · 0:17 · found by search, 2026-12-02 · frames sampled

- Throughout: profile views of R6 exchanges. Strikes have a strong forward torso lean, horizontal forearm blocks and wide, low leg triangles. Guards hold the forearms horizontal across the face.
- Informs: profile silhouettes for strikes and guards.

## Movement and technique

### How to animate legs the right way — Moon Animator (WhatatoadFilms)

<https://www.youtube.com/watch?v=PjrUlyRiP-M> · 1:14 · found by search, 2026-12-02 · captions

- Weld small marker spheres under both feet (Animatable on). Turn on onion skin, and re-place the spheres where the onion-skin spheres sit so the feet stay planted.
- Informs: planted feet in Moon Animator.

### 3 Moon Animator tips (Mr. Squiggly)

<https://www.youtube.com/watch?v=L3NSd5dP9cg> · 0:49 · found by search, 2026-12-02 · captions are a translated track

- Select the rig's CFrame and use it as a second torso to move the whole pose. Animate the camera with "Look at part". "Stretch" spaces keyframes closer together or further apart.
- Informs: Moon Animator workflow.

## Kicks

**Lessons:** a kick uses the same core poses as a punch: wind-up, impact, an exaggerated impact frame, follow-through. The kicking leg chambers first: the knee lifts with the shin block tucked under it, then extends. The torso leans away from the kick to counterbalance, and the arms swing out for balance. The wind-up leg may run on linear interpolation so it snaps into the chamber.

### Animating R6 [Kick] — Moon Animator (Shmolp)

<https://www.youtube.com/watch?v=Tp3APhAJ_es> · 20:06 · found by search, 2026-12-02 · no captions; storyboards studied

- Storyboards show a chambered knee with the shin block folded under it, a torso tipped well back against a horizontal kicking leg, and arms thrown out for balance. The guidance is visual only; the voice-over has no captions.
- Informs: front and side kicks.

### How 2 Kick for Dumbos — Moon Animator (Charlotte)

<https://www.youtube.com/watch?v=P8C_OOvxiiE> · 1:50 · found by search, 2026-12-02 · the audio is a song; storyboards studied

- On-screen labels in order: wind-up ("ignore the leg here, this is meant to be linear"), middle (impact), exaggerating the impact, follow-through, end.
- Informs: kick phase order, linear interpolation for a snapping wind-up. Frame-level key times for this kick are in the [technique digest](r6-technique-digest.md#timing-and-impact) (#54b).

## Weapon swings

**Lessons:** animate one body part at a time, torso first, on a regular key spacing such as every 5 frames, with a ghost of the previous frame visible (Thundey). The wind-up pulls back in two steps. At the swing, switch which shoulder is lower, so the weight visibly shifts. The torso snaps to the opposite side within about 5 frames, overshoots and bounces. The head keeps its eyes on the target and flips tilt when the torso flips. The sword arm peaks at the top before the slash and lands on the target. On a one-handed swing the free arm guards the face, then flies back with the swing. The feet stay planted except for one transition step. Slight sliding is acceptable in a combat clip played in place. Give attack clips Action priority (MonkeyDev).

### How to Animate a Sword Slash — Moon Animator (Thundey)

<https://www.youtube.com/watch?v=KneO6y3FebM> · 24:36 · found by search, 2026-12-02 · auto captions

- 0:14–2:44: rig the weapon. Add a transparent Handle part at the grip, weld it to the sword with Animatable on, then Motor6D the Handle to the arm (arm first, then handle).
- 3:16–6:25: torso pass every 5 frames. Pull back at 5 and 10, cross the middle at 15 with the lower shoulder switched, reach the opposite side at 20, push further at 25, and bounce at 30–35.
- 9:42–11:15: the head keeps its eyes on the target and switches tilt when the torso switches.
- 11:35–15:56: sword arm. Highest at 15, on the target at the slash, and only slight drift in the follow-through. The free arm guards the face, then flies back.
- 16:21–20:10: legs. Feet stay on the ground except for one in-place transition step. Do not let a leg detach too far.
- 21:42–23:52: two-handed version. The off arm reaches the handle on the chest line without covering the face.
- Informs: sword, axe and other one- and two-handed swings.

### How to make WEAPON animations — Moon Animator (MonkeyDev)

<https://www.youtube.com/watch?v=UURYhAVph5g> · 11:29 · found by search, 2026-12-02 · auto captions

- 1:07–1:38: set the clip priority to Action for weapon attacks. Movement is for walks and jumps, and Idle is for idles.
- 2:10–3:52: a quick load, then a swing all the way down, with Quint easing on the keys.
- 3:52–4:45: save and export the rig's animation, publish it, and copy the asset ID.
- Informs: priority choice and a simple weapon swing.

## Idle

**Lessons:** start from a relaxed base pose: arms lowered and rotated until they look natural, and the legs slanted slightly into a stance (svetsducky). The breath pose pulls the arms and head slightly inward toward the chest. Copy the base keys to the loop end (frames 60–80) so the loop closes. Keep the feet planted and the torso moving smoothly. Put the arm and head keys a few frames ahead of the torso and legs so they overlap instead of moving in lockstep.

### How to Make the SMOOTHEST Idle Animation in 7 Minutes — Moon Animator 2 (svetsducky)

<https://www.youtube.com/watch?v=KYQyvdIvA_8> · 6:50 · found by search, 2026-12-02 · no captions; on-screen text read from storyboards

- Early on: the legs slant slightly, "like a cool stance". The arms are lowered and rotated until they look right.
- Middle: copy the keyframes and paste them at 60 or 80. In the middle pose, move the arms inward toward the chest, and the head too.
- Later: keep the feet in the same place and the torso moving smoothly. Move the arm and head keyframes ahead of the torso and legs. The creator uses the Phobos Rotation Plus plugin for rotation and motion paths.
- Informs: breathing idles and fighting-stance idles.

### How to Make a SMOOTH Idle Animation — Moon Animator (Gostem)

<https://www.youtube.com/watch?v=-CFN37xY_ow> · 1:56 · found by search, 2026-12-02 · no captions; the storyboards are blurred

- Listed for completeness. The storyboard resolution was too low to extract technique.

## Walk and run

**Lessons:** a walk needs only two key poses plus mirrors (doc7090):
- Step pose: lead leg forward, back leg behind, arms opposite to the legs, torso rotated to match the lead arm, head tilted up to face forward.
- Passing pose: the lead leg drives back and extends while the back leg comes up bent, the arms are at the sides, the torso is neutral and lifted, and the head stays straight.

Mirror-paste these at the half cycle. Then ease the torso's up-and-down like a ball bounce: slow out of contact, slow in at the top. Let the head and chest drag behind the hips (overlapping action). Lean into the weighted foot.

Smooth only long transitions, and keep strong key poses on short intervals. In editors that parent the legs to the torso, unparent the legs first so the feet stay put (Ravikz). For runs, raise the knees so the shin blocks offset clearly from the hips, and do not place both arms identically (svetsducky).

### Roblox Animation for Beginners — part 5 "Walk Cycles" (doc7090)

<https://www.youtube.com/watch?v=8onUX-PYjnc> · 4:07 · found by search, 2026-12-02 · auto captions

- 0:01–0:44: the two-pose walk, mirrored and looped.
- 0:44–1:37: easing explained with a bouncing ball (slow in, slow out).
- 1:37–2:51: give the torso bob ball-bounce easing, drag the head and chest behind the hips, and lean into the weighted foot.
- 3:22: smooth big intervals between steps and keep small intervals on the step pose itself.
- Informs: walk cycles, easing, overlapping action.

### How to ACTUALLY animate an R6 walk cycle — Eclipse Animator (Ravikz)

<https://www.youtube.com/watch?v=t4_1yLF0uSE> · 5:27 · found by search, 2026-12-02 · no captions; on-screen text read from storyboards

- Unparent both legs from the torso first. Mirror the arms and legs to each other. Mirror-paste the first half at the half-cycle point with Shift+Ctrl+V. Animate the arms after the legs. Bent knees are shown by offsetting the shin blocks.
- Informs: walk cycles in Eclipse Animator, leg independence.

### How to Make the SMOOTHEST Run Cycle in 3 Minutes — Moon Animator 2 (svetsducky)

<https://www.youtube.com/watch?v=pem4rYDOs6Q> · 2:42 · found by search, 2026-12-02 · no captions; on-screen text read from storyboards

- Pose one contact. Select all, press Ctrl+R to mirror, move to frame 20, then paste and mirror again. Then "adding realism": high knees with shin offsets, and the torso leaning into the run. "Try placing the arms not really in the same position" on both sides.
- Informs: run cycles in Moon Animator.

### Advanced R6 Walk Animation Tutorial — Blender timelapse (bopy)

<https://www.youtube.com/watch?v=hAUEJA7MrN8> · 7:31 · supplied by the user, 2026-12-03 · no captions; on-screen captions read from frames

- Blender 4.1, an R6 armature with IK foot targets, exported with the Rbx Animations add-on (7:15). A 60-frame cycle.
- 0:10–1:09: build order from the captions: torso tilt, contact pose through the foot targets, side-to-side shift (Torso X about ±0.08 at passing), up and down poses, passing pose.
- 0:56: torso keys every 7.5 frames (contact 0/30/60, down 7/37, passing 15/45, up 23/53), Bezier with auto-clamped handles; limbs keyed only at the contacts at first.
- 1:54: Copy Pose, then Paste X-Flipped Pose; the caption says to copy every change to the other side.
- 2:02, ~4:49: legs kicking forward too early are fixed by retiming. 3:16: too much torso rotation reads as waddling.
- 6:19: all keys duplicated into −60..0 and past 60 so the loop is continuous. 6:42: the torso motion path from behind is a figure-eight.
- Informs: Blender walk cycles, mirroring, loop seams.

## Jumps

**Lessons:** a jump has a start (crouch) pose, an airborne pose and a heavy landing pose with deep bent knees and the arms dropping. Gameplay jumps should skip or heavily shorten the anticipation crouch, because the player expects the jump to start on the press (Chesburbger).

### How to animate jumps — Moon Animator (Chesburbger)

<https://www.youtube.com/watch?v=F_W_gx9Pax8> · 2:54 · found by search, 2026-12-02 · no captions; on-screen text read from storyboards

- Key poses labeled "Start" and "Landing". The landing is worked over several frames with a deep crouch.
- On-screen note: in games, the anticipation part should be skipped or sped up.
- Informs: jump, fall and landing clips.

## Hit reactions and ragdolls

**Lessons:** for a knock-back, animate the travel separately from the tumble (Danker Doinker). Weld a second, smaller torso inside the rig. The rig's CFrame sets the direction of travel, the first torso sets the height or bounce, and the second torso drives a steady rotation. Then pose the loose limbs into ragdoll shapes that change at each rotation.

### How to animate "ragdolls" — Moon Animator (Danker Doinker)

<https://www.youtube.com/watch?v=50je7tTLuS0> · 1:32 · found by search, 2026-12-02 · auto captions

- 0:00–0:37: import a second R6 dummy and strip it to Torso, Humanoid and HumanoidRootPart. Scale it down inside the main rig, then Easy Weld its torso to the rig's torso with Animatable on, and delete the main rig's HumanoidRootPart.
- 0:37–1:02: the rig CFrame gives direction, the first torso gives height and bounce, and the last torso gives rotation in a consistent pattern.
- 1:02: re-pose the limbs at each rotation and hide the helper parts. The creator says it also works for R15.
- Informs: knock-backs, launches, death falls.

## Combat system showcases

**Lessons:** strikes are one or two in-betweens; loads and holds carry the weight. M1 chains alternate arms and torso twist at about 0.5 s per hit and end in one held finisher (knockback, launch or downslam). Blocks and parries are symmetric, held shapes. Dashes and jumps use flips, cartwheels and leans. At gameplay distance, hits read through effects timed to the contact frame. Cinematic beatdowns are authored camera sequences with fast cuts, camera roll and impact frames. The rules are in [R6 animation › Combat systems](r6-animation.md#combat-systems). The user supplied all of these on 2026-12-03; none has spoken narration, so observations come from sampled frames.

### A Universal Time: all beatdowns and ultimates (Mano Bird)

<https://www.youtube.com/watch?v=5u4fvxXrW8s> · 4:23 · one chapter per move · gameplay recording

- 0:09–0:12 (Gold Experience Requiem): an alternating straight-punch barrage seen over the shoulder, after four 0.25 s flash-cuts between the user and the stand in the same crouched, arms-wide pose.
- 0:23–0:27 (Star Platinum): barrage key with one arm fully horizontal, the other pulled to the chest and the torso turned about 45°; the camera orbits and re-cuts about every 0.5 s. 0:27–0:28: a suplex arc, then a slam with the stand's torso pitched 60–70° down into a crater.
- 2:37–2:54 (Star Platinum: The World): a head grab held about 3 s, a hat-tip pose held about 1.5 s, then a barrage that switches to a top-down camera, with 30–40° torso twist and crescent smear trails.
- 2:58–3:01 (The Hand): a pin held about 1.25 s, a red-silhouette impact frame, then its inverse on the next hit; the letterbox rolls about 20°.
- 3:41–3:54 (Sticky Fingers): zipper uppercut under a letterbox rolled 25–30°; the victim is launched skyward and reeled back; a stretched arm reaches a distant victim.
- Informs: barrages, stand placement, cinematic camera sequences, impact frames.

### A Universal Time: new stands showcase (Junkbott)

<https://www.youtube.com/watch?v=umtMPjZLyt0> · 3:36 · gameplay recording

- 2:42–2:46: a stand sweep sliding on one knee with a leg out. 2:46–2:50: an uppercut-like hit with a burst and a ring that flings the victim down the street.
- 2:45–2:58: the same Sticky Fingers shot order as the video above, which shows the camera sequence is authored.
- Throughout: the stand idles about 1.5 studs to the side and slightly behind the user at shoulder height.
- Informs: stand idle placement, wide-camera moves.

### Noob vs Pro heavy sword attack — Blender (RobloxArtSchool)

<https://www.youtube.com/shorts/wd-Q-FxtAI4> · 0:15

- 4.8–6.0 s (noob): upright, a flat chest-height sweep at even speed, no hold.
- 13.2–13.4 s (pro): deep crouch, torso pitched about 30° forward, the sword trailing low behind. 13.6–13.9: the torso twists while the sword drags. 14.0–14.1: peak at full height, torso arched back 15–20°, sword arm overhead, off arm thrown back about 45°. 14.2–14.3: one or two in-betweens. 14.4: contact with the blade planted in the floor and the torso folded about 45°, held to the end.
- The pro blocks key poses in the orthographic view that reads each one, then retimes.
- Informs: heavy weapon attacks, root height, counterweight arm.

### Updated High Quality R6 Combat Animation Pack — Moon Animator 2 (hydrazdev)

<https://www.youtube.com/watch?v=Hm0nGP9015I> · 2:52 · paid pack preview, debug-textured rig, no weapon models

- 1:05.9–1:07.1 (greatsword chop): both arms overhead and a step in, held 0.2–0.3 s; one in-between; contact with the torso folded 45–60° and the arms near the ground, held about 0.3 s.
- 1:10.8–1:12.2 (heavy slam): arms crossed and torso twisted about 45°, then arms overhead with one leg lifted, held about 0.3 s; one in-between; the torso folds 80–90° with the root dropped low and holds 0.6–0.7 s.
- A horizontal greatsword swing spins the torso 180° or more in about 0.4 s.
- 2:14 onward: rolls, parries, stagger, a splayed knockdown, crouch and slide.
- Informs: weapon chains, heavy timing, the scope of a combat animation set.

### Frigid Rush — Blender with Studio VFX (Hazaze)

<https://www.youtube.com/watch?v=2fwT64lFtao> · 0:20 · an earlier frame study of this clip is in the workspace wiki

- 0–0.9 s: a hunched crouch held toward the target. 0.9–1.7: a low spin of two turns with the legs kicking out. 1.8–2.2: the body flat and horizontal in the air with the legs split, under a slash line.
- 2.5–2.9: landing in a wide stance, held. 3.0–3.8: a grab, both bodies flipping together, a slam. 5.5: an uppercut launch with the arm held up while watching, about 0.6 s. 6.8: one white frame.
- Informs: hold, burst, hold rhythm; large root travel; paired grab animation.

### JJS-inspired battlegrounds combat system (AkanniDev)

<https://www.youtube.com/watch?v=j8gI5YgyWuM> · 0:50 · over-the-shoulder camera

- 6.5–7.8 s: M1 chain with a 2-frame wind-up and a 1-frame strike at 15 fps, alternating arms and torso twist, the root creeping forward.
- 7.2: neutral finisher, a lunge held at least 0.5 s while the target slides back 3–4 body lengths. 11.0: uppercut finisher with a ground ring and a vertical launch, the arm held up about 0.5 s. 14.4: downslam with a crouch over the target.
- Every hit flashes the target pink for 0.15–0.2 s while it barely moves.
- Informs: M1 chains, finisher variants, stun lock.

### Parry-Based Combat System — Roblox Studio (SKATER STUDIOS)

<https://www.youtube.com/watch?v=d3NkSxD58Js> · 5:29 · paid system preview

- 1:50.25: punch contact from the side: torso 20–30° forward and twisted about 30°, arm straight at shoulder height, rear leg extended. 0:51.5: a knee-height kick in the M1 chain.
- 0:51.75–0:53.5: parry: a flash, a ring of sparks, and the parried attacker's arms flung wide for about 0.5 s.
- 1:36.5, 3:35.75: block with the forearms crossed in front of the face. 3:36.25: guard break, a hunch with hanging arms for 0.25–0.5 s.
- 0:21.25–0:22.5: downslam: arms up in a wide V above the target, a vertical drop, a landing with the arms in a W.
- 0:32.0: uppercut launch with the rear leg straight back, then a jump after the target. 1:21.75: side dash tilted 45–70° with the legs scissored.
- Informs: block, parry, guard break, downslam, launcher.

### Advanced Combat and Dynamic Movement System (hydraz)

<https://www.youtube.com/watch?v=jIprs13u31A> · 1:15 · far, high camera

- 0:05–0:07.75: wall climb facing the wall with both arms raised and alternating, then a vault. 0:12.25–0:15.25: wall run sideways along the wall, then a kick-off with the legs trailing.
- 0:03.25: run with the torso 15–20° forward. 0:09.25–0:10.75: a face-down horizontal dive.
- 0:28.25: the last M1 hit throws the target back with a large radial burst. 0:42.5: a perfect block flashes the screen near black and white.
- Informs: wall movement, run lean, readability effects.

### Movement / Combat System Showcase (WhosLemony)

<https://www.youtube.com/watch?v=b2MJYbLhejE> · 2:49 · on-screen labels

- 0:15.5: cartwheel side dash. 0:20.25: backflip back dash. 0:22.5: a forward hop with a ground ring. Each dash is 0.3–0.5 s.
- 0:40–0:44: double jump: arms spread with one knee up, then a tucked front flip over a ring.
- 0:50.5–0:53: a 5-hit M1 string about 0.5 s per hit; the 5th knocks the target far away. 0:59–0:59.75: airslam into a crater.
- 1:51: block with crossed forearms; hits from behind still land. 2:15.0–2:15.5: critical guard break holds about 0.5 s, the clearest hit-stop in these references.
- Informs: dashes, double jump, M1 string length, guard break.

### How to sync VFX with your animations — Moon Animator (Hazaze)

<https://www.youtube.com/watch?v=RKX4zPPAsAA> · 6:50 · no narration; on-screen steps read from frames

- 0:32–1:03: tick Animation Events on the rig (Edit Item), double-click the Events track to add an event, and put preview code under Code Begin. Moon runs it when the scrubber crosses the event.
- 1:49: emitters carry `EmitCount` and `EmitDelay` attributes; the preview code emits every emitter in a folder.
- 2:42–3:20: a duplicated HumanoidRootPart holds dozens of named attachments (impact, kick hit, ground dash) as spawn points.
- 4:26–4:41: only the event name and parameter export. In game, listen with `GetMarkerReachedSignal` and play the effects on the client.
- Informs: VFX timing, marker naming, effect spawn points.


### Battleground Combat System (SKATER STUDIOS)

<https://www.youtube.com/watch?v=m3-0fIT9P9E> · 23 s · supplied by the user, 2026-12-03 · no narration, read from frames at 2 fps

- 0–7.5 s: an M1 chain on a dummy seen over the attacker's shoulder, the usual battlegrounds camera. Every hit lands from a wide stance with one leg forward and out, and the punching arm horizontal toward the dummy. The feet do not step between hits.
- Each contact is sold by a white burst or ring at the fist and a damage number on the dummy.
- Informs: M1 chains, the over-the-shoulder review camera for any attack.

### JoJo's Bizarre Adventure Roblox Studio kit (just7)

<https://www.youtube.com/watch?v=9M3yu9VKr_g> · 40 s · supplied by the user, 2026-12-03 · no narration, read from frames at 1.5 fps

- 0–9 s: the player's equip and idle animations with on-screen captions; the kit has three M1s.
- About 9 s onward: the stand appears beside and slightly behind the user. Its idle holds one straight leg swung forward high, about 50–60°, with the other hanging straight. To attack, it moves in front of the user and punches; its block crosses both arms into an X.
- Informs: stand idle placement, floating stand idle legs, stand attacks and block.

### JoJo stand giveaway (Mxyzz)

<https://www.youtube.com/watch?v=6c7oK9fChpk> · 1:30 · supplied by the user, 2026-12-03 · Japanese auto captions (barrage shouts only)

- Most sampled frames show the summon glow and effects. They give little evidence about limb poses, so no rule here depends on this clip.
- Informs: summon effects only.
## General technique

### How to make an Attack Animation in 4 Minutes — Blender (distovi)

<https://www.youtube.com/watch?v=bzS9B3-iVH0> · 3:51 · found by search, 2026-12-02 · auto captions

- 0:05–0:50: any attack is five stages: idle, anticipation, strike, follow-through, recovery. Pick each key pose as the most exaggerated frame of its stage.
- 1:21–1:53: hold the anticipation, then rotate the torso a little further toward the strike just before it. Copy the strike's end pose for the follow-through and rotate further in the swing direction.
- 1:53: if a limb spins the long way between keys in Blender, use Pose → Flip Quats (Alt+F).
- 2:27–3:32: for a heavy weapon, lean the body to the side while pulling. Keep the arc of a straight strike straight. Delay the arm slightly behind the torso to show weight.
- Informs: any attack authored in Blender.

### Roblox ANIMATION Guide #1 — Moon Animator (Nisky, 2026)

<https://www.youtube.com/watch?v=267aFypaeWU> · 12:07 · found by search, 2026-12-02 · auto captions

- 0:50–1:50: R cycles between move and rotate. The timeline defaults to 5 s at 60 fps; 24 fps gives a choppier look. Double-clicking the rig keys every part.
- 2:04–2:35: mirror-paste a pose with Ctrl+C, Ctrl+R, Ctrl+V.
- 2:56–3:26: animate the torso first. Onion skin (B) shows the previous pose.
- 4:05–5:38: move the whole body with the arm and over-exaggerate. Every action has a backward anticipation before it goes forward.
- 7:43–9:20: M smooths a middle keyframe. Keyframe 7 opens easing styles (linear by default).
- 9:24–11:37: export the rigs, save to Roblox to get an animation ID, and import keyframes onto another rig.
- Informs: Moon Animator basics, exporting, retargeting between rigs.

### How To Make Any Animation Smoother — Moon Animator (Mr. Squiggly)

<https://www.youtube.com/watch?v=V_eAgUjjX0A> · 0:18 · found by search, 2026-12-02 · auto captions

- Select the middle keyframe and press M to remove sharp turns.
- Informs: smoothing; combine with Shmolp's rule to smooth only widely spaced keys.

### Other candidates (not yet studied)

- [How to animate R6 smoothly](https://www.youtube.com/watch?v=0vjAiAR-YFk) (Charlotte, 12:41, no captions; needs frame study).
- ["One Inch Killer Punch" remake](https://www.youtube.com/watch?v=W5Lsdf_ofGk) (Mr. Squiggly, 0:48).
- [How to animate combos in 3 minutes](https://www.youtube.com/watch?v=7cMjUAtkB8k) (distovi, 3:21): studied since; its combo workflow is under Tools and pipeline in the [technique digest](r6-technique-digest.md#tools-and-pipeline).
- [Chesburbger idle tutorial](https://www.youtube.com/watch?v=7l1tT4GHN0w) (8:17) and [v-film-studio walking](https://www.youtube.com/watch?v=TMeQQYcB2Cg) (14:34): long tutorials to study next.
- Block and parry: search results were mostly paid packs, including a 50-animation pack that is almost all R15 ([BITS^2](https://www.youtube.com/watch?v=TyUVrPhJfIs)). No R6 block, parry or dash *tutorial* was found; the combat system showcases above show those moves in play, and the [technique digest](r6-technique-digest.md#stuns-defence-and-reactions) collects parry, block and stun timings from more showcases.
- Emotes: no usable R6 emote tutorial was found. One search result is an exploit script; do not use it. Emote and dance practice clips are summarised in the [technique digest](r6-technique-digest.md#idles-emotes-and-dance).
- Already archived in the workspace wiki: Janxt and LeftRight fighting animations.
