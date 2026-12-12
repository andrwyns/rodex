# R6 clip catalog

Twenty-nine R6 clips from the user's approved movement set (`r6_movement_set.blend`, 60 fps), stored as [`R6Clip`](../../../../../roblox/src/shared/R6Clip.luau) key-pose specs. How to load, edit and extend them: [R6 clip library](../r6-clip-library.md). Angle and offset meanings: [R6 animation](../r6-animation.md#authoring-keyframes-with-luau).

Every value below is read from the spec files. "Lean" is Torso `forward`, "drop" and "push" are Torso `offset` Y and Z in studs (−Z is forward), and frame numbers (`f12`) are the key names in each file, at 60 fps. Each sheet shows the clip rebuilt from its spec in Blender at eight even steps.

| Clip | Priority | Looped | Length | Keys | Max / mean error |
| --- | --- | --- | --- | --- | --- |
| [Idle](#idle) | Idle | yes | 2.50 s | 14 | 0.3° / 0.05° |
| [Walk](#walk) | Movement | yes | 1.00 s | 53 | 0.1° / 0.04° |
| [WalkV4](#walkv4) | Movement | yes | 1.25 s | 35 | 2.8° / 0.17° |
| [Run](#run) | Movement | yes | 0.67 s | 21 | 2.8° / 0.40° |
| [Jump](#jump) | Action | no | 1.60 s | 25 | 2.2° / 0.28° |
| [Float](#float) | Idle | yes | 2.00 s | 17 | 0.2° / 0.03° |
| [Block](#block) | Action | yes | 1.50 s | 11 | 0.1° / 0.04° |
| [CombatIdle](#combatidle) | Idle | yes | 1.60 s | 5 | 1.1° / 0.47° |
| [DashForward](#dashforward) | Action | no | 0.90 s | 39 | 0.2° / 0.03° |
| [DashBack](#dashback) | Action | no | 0.90 s | 33 | 0.3° / 0.03° |
| [DashLeft](#dashleft) | Action | no | 0.90 s | 34 | 0.1° / 0.04° |
| [DashRight](#dashright) | Action | no | 0.90 s | 34 | 0.1° / 0.04° |
| [HitHead](#hithead) | Action2 | no | 0.90 s | 31 | 0.1° / 0.03° |
| [HitSide](#hitside) | Action2 | no | 0.90 s | 33 | 0.2° / 0.03° |
| [HitGut](#hitgut) | Action2 | no | 1.10 s | 42 | 0.1° / 0.03° |
| [GuardBreak](#guardbreak) | Action2 | no | 1.80 s | 21 | 2.5° / 0.34° |
| [LightCombo](#lightcombo) | Action | no | 1.50 s | 60 | 1.3° / 0.13° |
| [HeavyCross](#heavycross) | Action | no | 1.30 s | 21 | 2.9° / 0.40° |
| [HeavyPunch](#heavypunch) | Action | no | 1.87 s | 32 | 2.5° / 0.34° |
| [CombatWalk](#combatwalk) | Movement | yes | 1.00 s | 13 | 2.2° / 0.24° |
| [CombatSprint](#combatsprint) | Movement | yes | 0.67 s | 21 | 2.7° / 0.23° |
| [RunOutro](#runoutro) | Action | no | 1.15 s | 20 | 2.5° / 0.32° |
| [Punch](#punch) | Action | no | 0.70 s | 13 | 1.6° / 0.31° |
| [Uppercut](#uppercut) | Action | no | 0.80 s | 16 | 2.3° / 0.36° |
| [Kick](#kick) | Action | no | 0.97 s | 27 | 2.2° / 0.21° |
| [SwordSwing](#swordswing) | Action | no | 1.50 s | 29 | 1.5° / 0.18° |
| [SwordSpinSlash](#swordspinslash) | Action | no | 1.40 s | 41 | 1.9° / 0.21° |
| [ClashA](#clasha-and-clashb) | Action | yes | 2.20 s | 29 | 1.6° / 0.21° |
| [ClashB](#clasha-and-clashb) | Action | yes | 2.20 s | 29 | 1.6° / 0.21° |

Error is the largest and the mean turn of a joint (the Motor6D transform) between the spec, as Roblox interpolates it, and the Blender source, over every part and frame. Joint positions stay within 0.05 studs. In world space, where torso and limb errors add up, parts stay within 3.3° and 0.074 studs. ClashA, ClashB and the two sword clips were fitted to 2° and 0.035 studs per joint to stay inside that world bound. Every spec sets `intendedOffsets`: the clips shift limbs toward their joints (implied elbows and knees, see [Tucked limbs](../r6-animation.md#tucked-limbs-implied-knees-and-elbows)).

The combat clips share one stance. CombatIdle's first pose is the first and last pose of LightCombo, HeavyCross, GuardBreak and ClashA, so they chain without a blend. Punch and Uppercut share a second stance with the left foot forward (left leg 21°). CombatWalk and CombatSprint carry the guard while moving. RunOutro ends on the relaxed stance. The dashes and hits start and end on a relaxed stance (lean 3°, arms 6° forward and out) that is close to, but not equal to, Idle.

## Locomotion

### Idle

![Idle](sheets/Idle.jpg)

A near-still breathing loop. The torso sinks 0.04 studs by f58 (1 s) and rises back by f134. The arms drift from 6° to 8° back and 1° out while it sinks. Legs stand slightly apart (`out` 4–5°) with the left leg 2° further back. Nothing else moves.

Reuse: a 2.5 s cycle with one slow dip reads as alive without drawing the eye. Keep amplitudes this small under a Movement-priority walk.

### Walk

![Walk](sheets/Walk.jpg)

A 1 s cycle with contacts at f0 and f30. Legs swing between 27° forward and 11° back. Arms counter-swing ±26–30°. The torso leans 6–9° and twists ±14° toward the forward leg, and the head counter-turns ±11° so the face stays forward. The body is lowest (drop −0.18) at f7–f9 and f37–f39, just after each contact, and highest (−0.07) at the passing poses f23 and f53. The source was keyed almost every frame, so every segment is Linear.

Reuse: twist the torso with the stride and counter-turn the head by about 80% of it. Put the lowest point a few frames after contact.

### WalkV4

![WalkV4](sheets/WalkV4.jpg)

A slower, looser walk (1.25 s). The back leg trails further (to −39°) than the front leg reaches (25°). Arms hang wide (`out` 11–12°) and barely swing (±8°). The torso twists ±16° with the head countering it fully, the bob is only ±0.06 studs, and the body pushes 0.1 studs back at each contact (f6, f57).

Reuse: a relaxed or tired walk comes from wide, quiet arms and a long trailing leg rather than from a bigger bob.

### Run

![Run](sheets/Run.jpg)

A 0.67 s cycle keyed every 5 frames in Blender. Lean 20–29°, highest just after contact (f5, f25), where the body also drops 0.38 studs. The arms pump hard: the forward arm rises to 124° (fist at face height) and the back arm reaches −40° and 35° out. Legs swing about ±45°, both turned −19° to −20° `out` at the extremes. The torso twists ±28° and the head counter-turns ±25° and tilts up 22° against the lean so the eyes stay level. The fit needed 12 breakdowns: the Blender curves arc between the 5-frame keys, and a Linear or CubicV2 segment between them would cut each arc short.

Reuse: for anime-style sprinting, raise the front arm high and keep the head level against a 25° lean. When authoring from scratch, key every 2–3 frames or add breakdowns on fast arm arcs.

### Jump

![Jump](sheets/Jump.jpg)

A full in-place jump.

1. Anticipation, f0–f8: drop 0.25 and lean 10° (CubicV2 In).
2. Takeoff, f12–f20: the torso rises 1.6 studs as the arms open to 31–37° out.
3. Apex at f31 (0.52 s): torso 2.42 studs up, arms 60–68° out, legs nearly straight.
4. Fall, f38–f50: the arms come forward.
5. Landing, f53–f56: drop 0.74, lean 40°, arms 90° forward to absorb.
6. Recovery and settle: f61–f78, then flat to f96.

The rise is in the animation, not the physics. Under a Humanoid jump, use it for a showcase or a scripted leap, or strip the Torso Y offsets from f12 to f50 and let the physics carry the body.

### Float

![Float](sheets/Float.jpg)

A hover loop for stands or floating characters. The torso sits 1.04 studs up and bobs to 1.23 at f62 (2 s cycle). The lean breathes from 4° to 7°. Arms rest 12–18° forward and 16–20° out. The right leg hangs 12° forward and the left leg drifts from −1° to 6°, so the legs never mirror.

Reuse: keep the bob under 0.2 studs and offset the two legs so a floating pose does not look pinned.

### CombatWalk

![CombatWalk](sheets/CombatWalk.jpg)

A 1 s walk that keeps the CombatIdle guard. The arms barely move (right 130–135°, left 116–122°). The legs swing between 29° forward and 18° back, the bladed torso sways its turn between −18° and −4° with the stride, and the head counters it. The bob is only 0.13 studs. Every Blender key (each 5 frames) stayed a Linear key; no breakdowns were needed.

Reuse: a guarded walk is the combat idle's upper body on a small walk. Move the arms and torso no more than the idle does.

### CombatSprint

![CombatSprint](sheets/CombatSprint.jpg)

A 0.67 s sprint, the same cycle length as Run, with the guard held high (right arm 141–152°, left 127–139°) instead of pumping. The legs swing to about ±50°, the lean runs 15–24°, and the body drops 0.36 studs just after each contact (f5, f25). The torso keeps the bladed stance, so its turn swings unevenly (−23° to +2°) with a tilt from −12° to +6°, and the head counters both. Like Run it was keyed every 5 frames and needed 12 breakdowns.

### RunOutro

![RunOutro](sheets/RunOutro.jpg)

A run-to-stop transition, from mid-stride of Run to the relaxed stance.

1. Two shortening strides, f0–f20, with the lean held at 18–20° and drops of 0.35–0.39.
2. Brake, f22–f28: the lean flips to −10° (body back) and the arms come forward to 28–36° for balance, and the right leg plants ahead (20°) while the left swings back to −33°.
3. Absorb at f38: lean 10° and a 0.35 drop.
4. Stand from f54 (0.9 s).

Reuse: a stop reads from the backward lean of the brake step and the dip after it. Play it at Action over the run when the input stops.

## Stances and guards

### Block

![Block](sheets/Block.jpg)

A held cross-arm guard. Both arms point up and forward (168° and 172°) and cross in front of the face. The head tucks 10°, the torso leans 12° and turns 10° to the right, and the legs stand in a staggered stance (right 5°, left 19°, both 9° out). The only motion is a breath: drop from −0.17 to −0.28 and lean to 15° at f45, then back.

### CombatIdle

![CombatIdle](sheets/CombatIdle.jpg)

A boxing guard with a bounce. The right fist sits in front of the face (132° forward, 24° in) and the left forward of it (116°). The torso is bladed 11° to the right with a 5° lean, the head turns 8° back toward the target, and the legs split (right −11°, left −15°, both turned out). Two bounces per loop: down 0.06 studs and 4° more twist at f23, back at f48, then a variant at f73 with the hands up 3–5° more. Only five keys, all Linear.

Reuse: five keys are enough for a combat idle. Vary the second half so the loop does not read as a metronome.

## Dashes

The four dashes share one timing. They hit the pose within 6 frames, hold it while the dash travels (to about f25), overshoot the other way around f35–f38, and settle by f54. The clips keep the root in place, so gameplay code supplies the dash distance. DashLeft and DashRight are exact mirrors (see [mirroring](../r6-clip-library.md#mirror-a-clip)).

### DashForward

![DashForward](sheets/DashForward.jpg)

Lean to 36° and drop 0.52 by f22. Both arms sweep back to −70° (16–18° out), the right knee drives up to 58°, and the left leg trails to −10°. The head tips up 22° to keep looking ahead. On release the lean overshoots to −6° at f38 while the arms swing forward to 30°.

### DashBack

![DashBack](sheets/DashBack.jpg)

Lean back to −20° with the head tipped forward 14°, and arms thrown forward and out (50°, 34° out) for balance. The legs stay almost straight. The recovery overshoots to an 18° forward lean at f38.

### DashLeft

![DashLeft](sheets/DashLeft.jpg)

Tilt 26° toward the left with a 7° turn. The right arm flings out to 64° and the left to 28°. The left leg steps out 15° and forward 17°. The recovery overshoots to a 10° tilt the other way at f36.

### DashRight

![DashRight](sheets/DashRight.jpg)

DashLeft mirrored: tilt −26°, left arm out 64°, right leg out 15°.

## Hit reactions

All three snap into the hit within 2–4 frames, then recover over about 0.3–0.5 s, and end with a small foot reset near f48–f54. Play them at Action2 so they override an attack in progress.

### HitHead

![HitHead](sheets/HitHead.jpg)

The head snaps back 36° and the torso 16° by f4 (0.07 s), and the torso is pushed back 0.25 studs. The arms fling out 28–30°, and the left leg slides back to −16°. The pose holds near peak for a few frames, then recovers through a 7° forward overshoot at f19–f21. The left foot resets at f48–f54.

### HitSide

![HitSide](sheets/HitSide.jpg)

A hit from the right. By f4 the torso tilts 19° toward the left, turns 13° right and drops 0.12, and the head turns 24° to the right. The right arm flies out to 42°, and the left leg steps out 25° to catch the weight. Recovery overshoots to a 4° tilt the other way at f19–f22.

### HitGut

![HitGut](sheets/HitGut.jpg)

A double-over. By f4 the torso leans 40° forward, drops 0.55 and is pushed back 0.35 studs. The arms come in to 50° forward and 20° in (clutching), and both legs swing 51–52° forward so the feet stay under the body as the hips go back. It holds near peak until f12, stays bent to about f21, and is upright by f39. The left leg steps back to −11° on the way out (f41).

### GuardBreak

![GuardBreak](sheets/GuardBreak.jpg)

The defender's guard gets knocked open. From CombatIdle the hands rise into a tighter guard (144° and 138°) by f8 and hold to f19. At f20–f22 the arms are thrown down to about 108° and 28° out, then to 19–32° by f29. The torso rocks back to −10°, and both legs swing back (−28°). The body then sags open (lean 13°, drop 0.21 at f39) and stays stunned, arms low and out, from f56 to f74. It recovers into CombatIdle by f92 (CubicV2 In from f74). The stun window is about 0.9 s.

## Attacks

### LightCombo

![LightCombo](sheets/LightCombo.jpg)

Four alternating punches from CombatIdle, about 0.3 s apart:

1. Right jab at f12: arm to 156°, torso turned −36°, head countering 28°.
2. Left at f22: arm to 135°, torso swung to +30°.
3. Right again at f41: 154°.
4. Left at f55: 144°.

Each strike lands in 4–5 frames. The front leg (left) steps 17–32° forward through the combo, and the lean grows to 18°. It returns to the guard by f70.

Reuse: drive each punch with the torso swing, about 65° between strikes. The arm only adds the last 20–40°.

### HeavyCross

![HeavyCross](sheets/HeavyCross.jpg)

One loaded right cross. Wind-up from f0 to f16 (CubicV2 In): the torso turns to −41° and leans 18°, the right arm chambers down to 74–95° by the hip, and the left extends to 133°. The strike, f20–f26: the torso whips from −33° to +36° (+50° at f31) while the right arm drives to 118° and 26° out. The left arm pulls back to 69°, and the right leg pivots out (−13°). It holds the extension to about f38, then returns to the guard from f51 to f62. The fit added 10 breakdowns around the whip.

### HeavyPunch

![HeavyPunch](sheets/HeavyPunch.jpg)

A big lunging straight punch with the left arm, from neutral.

1. Long wind-up, f0–f46 (0.77 s): the torso coils to −76° turn, 35° lean and −25° tilt, and crouches 0.5. The right arm rises as a guard (99°), the left arm pulls back and across (75°, out −67°), and the legs spread (out 28–56°).
2. Strike in 6 frames, f46–f52: the torso uncoils from −76° to +41° and lunges 1.41 studs forward, and the left arm thrusts out.
3. Hold to f74.
4. Recovery, f80–f102.

The lunge sets the rear leg up to 1.6 studs off the hip, so this clip uses `slide` on that leg and needs the 2-stud limb limit. The strike frames reach 4,900°/s on the left arm, which is why the fit added breakdowns at f5–f28 and f56–f99.

Reuse: a heavy reads as heavy from the contrast, a 0.77 s coil against a 0.1 s release. Keep both.

### Punch

![Punch](sheets/Punch.jpg)

A quick left punch from the left-foot-forward stance. The torso loads from −12° to −24° (further right) by f6–f9 (CubicV2 Out), then whips to +29° at f12 as the left arm drives to 136–139° and 33–35° in. It holds to f15, eases back through f20–f28 and is home at f36 (0.6 s). The strike takes 3 frames (f9–f12).

### Uppercut

![Uppercut](sheets/Uppercut.jpg)

A right uppercut from the same stance as Punch.

1. Dip, f6–f9: the body drops 0.28 and leans 13°, the torso turns −26°, and the right fist drops to the hip (90°, 36° in).
2. Rise in 4 frames, f9–f13: the body comes up (to +0.05) and leans back 3°, and the torso turns to +30–35°. The right arm swings up to 148–152°, the fist above the head.
3. Hold to f19.
4. Return by f42.

Reuse: an uppercut is a dip and a rise. The drop before it matters as much as the arm.

### Kick

![Kick](sheets/Kick.jpg)

A right side kick from its own stance (right arm guarding at 121°, left arm out 53°).

1. Turn and chamber, f7–f16: the torso turns 70–76° to the left and leans back 14–16°. The right knee comes up to 33–37° forward and 27–32° out, and the body moves 0.44 studs forward.
2. Extend, f19–f27 (CubicV2 Out into the hold): the torso turns 87–90° and leans back 33–37°. The right leg is out 81–83° (sideways at hip height), and the left leg turns out to 33–37° to pivot.
3. Retract along the same path: f34 mirrors f13 and f41 mirrors f7.
4. Back at the start pose by f48.

16 breakdowns were needed. The leg and arms arc between keys 4–7 frames apart.

### SwordSwing

![SwordSwing](sheets/SwordSwing.jpg)

A one-handed overhead diagonal cut with a sword in the right hand (see [weapon grip](#weapon-grip)). It starts standing tall (body 0.15 studs up) with the arm raised to 146° and the blade vertical.

1. Wind-up, f0–f28: the torso turns −58° and tilts 15°, the arm lifts to 172–174°, and the head counters 47–49° to keep watching.
2. Cut, f28–f35 (7 frames): the torso whips to +30°, leans 32°, drops from +0.15 to −0.15 and lunges 0.5 studs forward. The arm swings from 174° to 22°, peaking at 2,000°/s, and the left arm throws back (−40°, 30° out) to counter.
3. Follow-through hold with the blade low, f35–f52.
4. Recovery, f52–f80 (CubicV2 In).

### SwordSpinSlash

![SwordSpinSlash](sheets/SwordSpinSlash.jpg)

A spinning horizontal slash with the same sword grip.

1. Low ready pose, arm 39°.
2. Wind-up, f10–f18: the torso turns −47° and tilts −23°.
3. Spin, f18–f36 (0.3 s): the torso turns left through −29° at f18, 53° at f22, 154° at f26, −106° (254°) at f30, −10° (350°) at f34 and 32° (392°) at f36, keyed in steps under 170°. From the wind-up at f15 to the slash's end at f42 that is 459° in all. The body pushes 0.78 studs forward mid-spin.
4. Slash, f36–f42: the arm sweeps from 83° to 23° and 38° out, and the left arm flings out to 69°.
5. Hold to f48, recover by f72.

The spin needed 26 breakdowns.

Reuse: a full turn must be keyed in steps under 170°, or the interpolation goes the short way back.

### Weapon grip

Both sword clips weld a sword to the Right Arm with no rotation, its origin 1.25 studs below the arm's centre (`CFrame.new(0, -1.25, 0)` from the arm). The sword model is 0.3 × 1.5 × 6.45 studs, with the blade along the arm's −Z: 5.9 studs ahead of the grip and 0.55 behind it, with the 1.5-stud crossguard height along the arm. Rebuild it as a `Motor6D` or `Weld` with `Part0 = Right Arm` and `C0 = CFrame.new(0, -1.25, 0)`, with the blade built along −Z.

## Paired

### ClashA and ClashB

![ClashA](sheets/ClashA.jpg)

A looped two-fighter clash. ClashA and ClashB are the same animation. Pair them by placing the second character 5.96 studs in front of the first, 0.86 studs to the side, turned 180°, as the Blender scene does, so their fists meet halfway.

1. From CombatIdle, both load right (−26°) at f8 and strike with the left arm into each other at f12 (left arm 133°, torso +27°).
2. Lock, f12–f60: they strain, pulsing 2–3° more lean and 0.04–0.06 studs lower at f28 and f51.
3. Break at f60–f64: each is thrown back. Lean −6°, 0.52 studs back, arms knocked down from the guard.
4. They slide back to 1.29–1.33 studs by f73, recover the guard by f100, and walk back to the start (f100–f118) so the loop closes.

The knockback is in the Torso offset, so the HumanoidRootPart stays put. Move the roots in code for a gameplay clash and strip the 1.33-stud slide.

