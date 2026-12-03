# R6 reference library

Video references for R6 combat and movement animation. Read the entries for the move you are about to author, study the listed timestamps, and pose against them. The observations are the transferable part; exact timings belong to each creator's clip.

Timestamps come from sampled frames and are accurate to about 0.1 s. These are third-party videos. Link to them and describe what they show; do not redistribute frames or re-upload the clips.

## How to study a reference

1. Open the video and pause it on each phase. Short-form videos can be sampled by seeking the page's `video` element and drawing frames onto a canvas to build a contact sheet in the browser. Crop to the character so the limb blocks are readable.
2. For each key pose, mark shoulder → block top → fist and hip → block top → foot, as in the [two-segment model](r6-animation.md#the-two-segment-model). Note where each block top sits relative to its socket.
3. Record the phase order, the rough frame spacing, the torso turn and lean, and what the non-striking limbs do.
4. Add the entry below. Keep observations specific: which limb, which direction, which phase.

## Adding a reference

Add one section per video, newest last, with: link, creator handle, tool shown, what the clip covers, timestamped observations, and the moves it informs. If the user supplies references, record that they did and the date.

## Lessons across the library

These recur across the references below. Apply them to every strike before tuning details.

1. **Four core poses.** Idle, wind-up, hit and recoil (doc7090). Make each a strong, distinct silhouette before adding in-betweens. For game use, end each hit back in idle so clips chain into combos.
2. **Load slower than you strike.** The load builds in stages, often with a final extra pull. Then comes a brief pause, fully loaded, before the strike. The strike itself is a few frames (MonkeyDev, `@_unfold`).
3. **Hit pose: tip the torso hard.** Push the torso almost all the way to the side and lean it forward. Let the punching limb visibly detach from the side of the torso. This pose feels wrong while posing it, but it reads (Shmolp, Nullscript).
4. **Feet stay planted; keep a triangle.** Keep the feet in the same spot through the whole strike and keep a triangle between the legs so the pose looks balanced. Stepping into a punch is a beginner habit, not the default (Shmolp). In Moon Animator, onion skin or marker spheres welded under the feet help hold them in place (WhatatoadFilms).
5. **Long, slow follow-through.** After the fast impact, slow down. The fist face stays put as if pressed against a wall while the torso keeps drifting and compresses. Then the fist un-tilts as it is pulled back (Shmolp).
6. **Dip before idle.** Drop the torso slightly below idle height on the way back, so the body rises into the idle pose (Shmolp).
7. **The head leads.** The head turns to face the target during the load and does not follow the torso rigidly (MonkeyDev, Shmolp).

## Punches

### Cross punch — Moon Animator 2 (`@acertaincreatorwesley`)

<https://www.youtube.com/shorts/X1SlPWUjW3k> · 5.8 s · supplied by the user, 2026-12-02

- 0.00 s: ready stance. Both forearm blocks are horizontal in front of the chest, crossing slightly. The legs are bent, with the shin blocks below and in front of the hips.
- 0.45 s: load. The torso turns away from the target and the striking arm pulls back behind the guard.
- 0.67–0.80 s: impact. The torso turns side-on to the target, and the striking forearm reaches horizontally along the target line well past the shoulder. The rear leg extends.
- 1.0 s onward: the clip repeats the punch from other angles with impact VFX.
- Informs: cross punch, heavy punch, guard stance.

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

1. **Ready position** (about 17–23 s). The forearm blocks cross horizontally in front of the torso. Leg blocks are posed as shins with clear knee offsets.
2. **Pull back the punch** (about 24 s).
3. **Hold torso; pull back the arm according to velocity** (about 26 s). The arm's pull-back distance follows how fast the punch will be.
4. **Anticipation** (about 28 s).
5. **Hold position: rotate the torso on the spot, keep the limbs fairly still** (about 30 s).
6. **Hold torso, release the punch** (about 32 s).
7. **Bounce and recoil, created from velocity** (about 34 s). The arm bounces back after full extension, then settles.

- 5–8 s: grey rig showing leg blocks as shins. One block is near horizontal under a raised knee, the other planted. This is a clear example of block tops leaving the hip socket.
- Informs: any punch, anticipation and recoil timing, R6 implied-joint posing.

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
- Informs: hit pose, follow-through, return to idle.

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

### Other candidates (not yet studied)

- [How to animate R6 smoothly](https://www.youtube.com/watch?v=0vjAiAR-YFk) (Charlotte, 12:41, no captions; needs frame study).
- ["One Inch Killer Punch" remake](https://www.youtube.com/watch?v=W5Lsdf_ofGk) (Mr. Squiggly, 0:48).
- [How to animate combos in 3 minutes](https://www.youtube.com/watch?v=7cMjUAtkB8k) (distovi, 3:21).
- Already archived in the workspace wiki: Janxt and LeftRight fighting animations.
