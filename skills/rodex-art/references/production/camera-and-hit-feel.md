# Camera and hit feel

Use this guide for client feedback on combat and movement: camera shake, FOV kicks, hit-stop, hit markers and directional damage indicators. Two tested modules implement it: [`CameraFeel`](../../../../roblox/src/shared/CameraFeel.luau) and [`HitFeedback`](../../../../roblox/src/shared/HitFeedback.luau). Feedback reports outcomes the server already decided. See [Polish](../polish/guide.md) for the confirmation contract and [Combat audio](combat-audio.md) for the sound side of the same events.

Evidence labels: `(Docs)` stated by Creator Docs; `(Tested)` covered by the Lune specs in `roblox/tests/unit/CameraFeel.spec.luau`, which simulate the engine; `(Unverified)` design guidance or a proposed starting value. Tune it in Studio before you rely on it.

## Which feedback for which event

| Event | Feedback | Starting values (Unverified) |
| --- | --- | --- |
| Attack input (attempt) | Animation and whoosh only. No camera motion, so a miss never feels like a hit | none |
| Confirmed hit, attacker | Hit marker, hit-stop on the attacker's local tracks, small shake | Stop 0.04–0.08 s at speed 0–0.1; trauma 0.2–0.3 |
| Confirmed heavy hit or finisher | The same, plus a short FOV kick | Trauma 0.4–0.5; kick 2–4° |
| Taking damage | Directional indicator, shake scaled by damage | `HitFeedback.trauma(damage, maxHealth)` |
| Dash or sprint start | FOV kick | 4–8° |
| Hard landing | Shake | Trauma 0.1–0.3 |

Pair every camera cue with sound, a marker or a color change. Shake must never be the only signal.

## Camera shake

`CameraFeel` uses a trauma model. Each event adds trauma, capped at 1, and trauma falls linearly by `decay` per second (default 1.5, so full trauma lasts about 0.67 s). The shake amount is trauma² × intensity, so small hits stay subtle and big ones stand out (Tested).

Six noise channels drive the offset: three positional axes and pitch, yaw and roll. Each channel samples `math.noise` at its own fractional seed. `math.noise` returns 0 when every coordinate is an integer, repeats every 256 units and can leave −1..1 (Docs), so seeds are fractional, the phase wraps at 256 and each sample is clamped to −1..1. The caps are separate and apply per axis: `maxOffset` studs for position (default 0.25) and `maxAngle` degrees for rotation (default 2) (Tested). Time comes from `os.clock`, which counts elapsed seconds from an arbitrary baseline (Docs). Each frame step is clamped to `maxStep` (0.1 s), so a hitch does not skip the shake (Tested).

### Apply the offset once per frame

`BindToRenderStep` binds a function to `PreRender`. It can only be called on the client, lower priorities run sooner, and two bindings with the same priority run in random order (Docs). The default camera controls run at priority 200, and you must pass `Enum.RenderPriority.Camera.Value`, not the enum item (Docs). The default camera scripts also set `Camera.CFrame`; with `CameraType` set to `Scriptable` they stop moving the camera (Docs).

`CameraFeel` binds two steps around the camera update:

1. Restore, at `Enum.RenderPriority.Camera.Value - 1`. It puts back the base `CFrame` and `FieldOfView` from the previous frame, but only if the camera still holds exactly what `CameraFeel` wrote. A cutscene that moved the camera in between keeps its value (Tested).
2. Apply, at `Enum.RenderPriority.Camera.Value + 1`. It reads whatever the camera scripts produced this frame and writes base × offset. It writes nothing when trauma and kick are both zero (Tested).

Camera code that reads `Camera.CFrame` before or during the camera update never sees the offset, so offsets cannot accumulate. In the specs, a stand-in camera script that rotates from the current `CFrame` every frame ends exactly where it would have without any shake (Tested). The real `PlayerModule` reading `Camera.CFrame` is not documented; check it in Studio (Unverified). Your own camera writers should run at or before `Enum.RenderPriority.Camera`. A script that sets `camera.CFrame = camera.CFrame * x` in `Heartbeat` would absorb the offset.

```lua
local CameraFeel = require(game:GetService("ReplicatedStorage").Shared.CameraFeel)

local feel = CameraFeel.new({ maxOffset = 0.2, maxAngle = 1.5 })
feel:addTrauma(0.3)
```

Call `feel:destroy()` when the owner goes away. It unbinds both steps, restores the camera at once and ends any hit-stop (Tested).

## FOV kick

`FieldOfView` is clamped between 1 and 120 degrees and defaults to 70. Very low or very high values can disorient players (Docs). `kickFov(degrees)` adds to an offset capped at `maxFovKick` (default 8). A critically damped spring (`fovFrequency` 20, `fovDamping` 1) brings it back. In the specs it settles in about 0.8 s without dipping below the base FOV (Tested). The result is clamped to 1–120. The kick sits on top of the current FOV, so a sprint tween or zoom can keep owning the base value.

## Hit-stop

`CameraFeel` never changes engine time. `hitStop(duration, speed)` calls your `onTimeScale(speed)` hook once, then calls it with 1 when the stop ends. Overlapping stops keep the lowest speed. A chain of stops never runs longer than `maxHitStop` (default 0.12 s) from the first one, so a fast combo cannot freeze animation (Tested).

`CameraFeel.trackScaler(getTracks)` builds a hook that slows animation tracks. It remembers each track's own speed and restores it, and repeated stops do not compound (Tested). `AdjustSpeed(0)` pauses a track (Docs). `Animator:GetPlayingAnimationTracks()` also returns tracks that are still fading out (Docs).

```lua
local Players = game:GetService("Players")

local feel = CameraFeel.new({
	onTimeScale = CameraFeel.trackScaler(function()
		local character = Players.LocalPlayer.Character
		local animator = character and character:FindFirstChildWhichIsA("Animator", true)
		return if animator then animator:GetPlayingAnimationTracks() else {}
	end),
})
feel:hitStop(0.06, 0.05)
```

Animations that a player's client starts on their own character replicate to the server and other clients (Docs). Check in Studio whether a speed change made during hit-stop shows on other clients before you slow the local character (Unverified). Hit-stop still runs under reduced motion because it does not move the camera. To turn it off, leave out `onTimeScale`.

## Hit markers and damage direction

- `HitFeedback.marker(age, duration, reducedMotion)` returns a scale and a transparency. The marker pops from 1.5× to 1× over the first 40% of its life and fades over the last half. With reduced motion it does not pop (Tested).
- `HitFeedback.indicatorAngle(camera.CFrame, sourcePosition)` returns degrees clockwise from screen-up: 0 ahead, 90 right, −90 left, ±180 behind. Height is ignored. A top-down camera uses its up vector, and a source directly above or below returns `nil`, so show a non-directional flash instead (Tested). Use the angle as the `Rotation` of an arrow centered on the screen. That positive `Rotation` turns clockwise is not stated in the reference; check it in Studio (Unverified).
- `HitFeedback.trauma(damage, maxHealth, gain)` maps damage to trauma: by default, a hit for half the health gives full trauma. Invalid values give 0 (Tested).

## Reduced motion and player settings

`GuiService.ReducedMotionEnabled` maps to the **Reduce Motion** toggle in the Roblox and in-experience Settings menus. It means the player wants motion effects and animations reduced or removed (Docs). Scripts can only read it. The accessibility guide applies it to UI tweens. Applying it to camera shake and FOV kicks is this guide's choice (Unverified). Neither `GuiService` nor `UserGameSettings` lists a separate camera-shake preference (checked 2026-12-13), so offer your own setting and pass it to `setIntensity(0..1)`.

`CameraFeel` reads the preference every frame. While it is on, or while intensity is 0, new trauma and kicks are ignored. Turning it on mid-shake discards the trauma, and the camera is back at its base on the next frame (Tested). Inject `reducedMotion` to combine the engine flag with your own setting.

## Budgets

- All rendering waits until render-step code finishes. The task scheduler guidance reserves the render step for work such as camera movement (Docs). While a shake is active, `CameraFeel` samples six noise channels and writes `CFrame` and `FieldOfView` once per frame. When idle it only reads the clock. Its device cost has not been measured (Unverified).
- `CameraFeel` does not follow [`QualityGovernor`](../../../../roblox/src/shared/QualityGovernor.luau) tiers. The shake costs little, and tying motion strength to frame time would make the feel change between devices (Unverified). Use the governor for particle and light budgets instead.
- Keep a single `CameraFeel` per client. Two instances share the same priorities, and because tied bindings run in random order, one can restore before the other and leave an offset behind.

## What the specs cover and what needs Studio

The specs check render-step priorities and unbinding, linear decay, the frame-rate-independent and hitch-clamped step, per-axis caps, trauma² scaling, intensity scaling, the FOV spring and clamps, reduced motion turned on mid-shake, exact return to base under a moving camera script, the hit-stop cap and track restoration, and cleanup on destroy. Mutants in `roblox/tests/mutations.json` confirm that the specs fail when these rules break.

Check these in Studio: how the shake feels and reads with the default camera in third and first person, and against `Scriptable` cutscenes; whether the positional offset pushes the camera into walls after camera occlusion runs; touch, controller and VR, where head rotation is not reflected in `Camera.CFrame` and `Camera:GetRenderCFrame()` gives the rendered frame (Docs); hit-stop replication; arrow rotation direction; and frame cost on a low-end phone.

Sources: [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService#BindToRenderStep), [RenderPriority](https://create.roblox.com/docs/reference/engine/enums/RenderPriority), [Task scheduler](https://create.roblox.com/docs/performance-optimization/microprofiler/task-scheduler), [Camera](https://create.roblox.com/docs/reference/engine/classes/Camera), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService#ReducedMotionEnabled), [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility#reduced-motion), [math](https://create.roblox.com/docs/reference/engine/libraries/math), [os](https://create.roblox.com/docs/reference/engine/libraries/os), [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack#AdjustSpeed), [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator).
