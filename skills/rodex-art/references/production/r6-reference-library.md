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
