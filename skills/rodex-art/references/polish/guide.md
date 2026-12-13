# Roblox Polish

## Topic scope

Do not use for layout or flow design as the primary UI task, runtime debugging, or unmeasured optimization.

Use this topic to make gameplay feel responsive and alive without hiding the real game state or spending unmeasured frame, memory, or network budget.

## Focus

- VFX: particles, beams, trails, impact bursts, hit flashes, pooling, and cleanup.
- Audio: layered one-shots, spatial placement, priority, ducking, repetition limits, and mobile-safe loudness.
- Camera and animation: anticipation, hit confirmation, restrained camera motion, cancelable tweens, and readable timing.
- Scripted avatar animation: `Animator` playback, `AnimationTrack` blending, priorities, speeds, markers, replication, and custom-rig diagnosis.
- Lighting and environment: contrast, color, atmosphere, and post-processing that support gameplay readability.
- Feedback: action → response → reward; pair sound, motion, color, and text so one missing channel does not hide important information.
- Accessibility: do not use color, camera motion, or audio as the only signal; provide readable UI and reduce-intensity options where motion is strong.

## Workflow

1. Name player action and desired feedback: anticipation, confirmation, impact, reward, warning, or failure.
2. Identify attempt cues separately from confirmed results. Server decides damage, reward, purchase, inventory and progression; client presentation follows the existing action and confirmation contracts.
3. Inspect and reuse the project's asset containers and playback owner. Paths such as `ReplicatedStorage/Assets/VFX`, `ReplicatedStorage/Assets/Audio` and a client `CombatVfx.client.lua` are example placements, not required architecture. A fishing, racing or exploration project should keep its own names and existing modules.
4. Build one bounded effect: explicit lifetime, capped particle burst, one-shot audio, and cleanup. Use pooling for frequent effects instead of cloning indefinitely.
5. Test readability on desktop, touch, controller, narrow portrait, landscape, and low-end representative devices.
6. Measure client frame time, memory, effect count, sound count, and remote rate before and after high-frequency polish.

For emitter settings, effect recipes and showing client-built effects to other
players, read the [VFX recipes](../production/vfx-recipes.md).

For the overall soundscape (audio system choice, mix buses, music, spatial,
UI and ambience sound, permissions and accessibility), read
[Game audio](../production/game-audio.md).

For combat sound (cue sheets, outcome-driven triggers, the `AudioPlayer` graph,
scheduling against the mixer clock, punch layering and mix checks), read
[Combat audio](../production/combat-audio.md).

For camera shake, FOV kicks, hit-stop, hit markers and damage direction, read
[Camera and hit feel](../production/camera-and-hit-feel.md).

For room-wide lighting, ambient audio, or environmental effects, read the
[environment pass](references/environment-pass.md). Geometry/interiors belong
to `rodex-world`, which also sets the baseline lighting style, sky, clouds and
atmosphere distance before handing them over ([environment baseline](../../../rodex-world/references/environment/guide.md));
read-only composition findings belong to `rodex-art`.

## Scripted avatar animation

- Load animations through an `Animator` that is already inside a `Workspace` model. Reuse an existing track when possible; repeated `Animator:LoadAnimation()` calls create new tracks and can add unnecessary work.
- Use `AnimationTrack:Play(fadeTime, weight, speed)`, `AdjustWeight()`, `AdjustSpeed()`, and `Stop(fadeTime)` to create controlled transitions. Set `AnimationTrack.Priority` deliberately so locomotion, attacks, emotes, and overlays blend instead of fighting over the same joints.
- Put impact, footstep, whoosh, and contact timing in animation markers. Connect `GetMarkerReachedSignal()` for presentation events, and disconnect or replace connections when the owning character or track is destroyed.
- Do not let a marker or client animation decide damage, rewards, inventory, or hit confirmation. The server validates and applies gameplay; the client uses confirmed results for VFX and sound.
- For player characters, the `Animator` must be created on the server and replicated before client playback can replicate correctly. For non-player models, load and start tracks from the server when other clients must see the animation.
- Avoid deprecated `AnimationController:LoadAnimation()` and `Humanoid:LoadAnimation()` paths; use an `Animator` directly. `AnimationController` can still host an `Animator` for non-Humanoid models.
- For a short procedural pose with no uploaded clip, write `Motor6D.Transform` in `RunService.PreSimulation`. The Animator writes `Transform` before `PreSimulation`, so the script's value wins for that frame. Replicate the trigger, such as an attribute holding the clip name and server start time, and let each client pose locally.
- Before blaming timing, confirm the clip's rig: `KeyframeSequenceProvider:GetKeyframeSequenceAsync` returns pose names, where `Torso` means R6 and `UpperTorso` means R15. Imported rigs may also weld visible parts to the root and keep their joints on a hidden skeleton; a part welded to both a limb and the root freezes that joint.
- An empty `GetKeyframeSequenceAsync` result is not proof of an empty clip: for two creator-owned clips uploaded in 2020 it returned 0 children and no error, while `AnimationClipProvider:GetAnimationClipAsync` returned the full sequences (Field note, 2026-12-03). That call returned the same instance on every call in the session, so editing it changed later results; `:Clone()` it before editing and record original values first (Field note).
- To publish a clip without the Studio editor, the Open Cloud Assets API accepts `Animation` assets as `.rbxm` or `.rbxmx` with content type `model/x-rbxm`, and warns that files edited outside Studio might not upload or work (Docs). An `.rbxmx` holding one `KeyframeSequence` uploaded, was approved within about 5 s of polling the operation, and reloaded poses differed by at most 0.07° (Field note, 2026-12-04). Binary `.rbxm`, group creators and minimum key scopes were not tested.

Evidence labels in this list: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced. Sources: [Assets API usage](https://create.roblox.com/docs/cloud/guides/usage-assets), [AnimationClipProvider](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider), [KeyframeSequenceProvider](https://create.roblox.com/docs/reference/engine/classes/KeyframeSequenceProvider).

```lua
local function playAttack(animator, animation)
	local track = animator:GetTrackByAnimationId(animation.AnimationId)
	if not track then
		track = animator:LoadAnimation(animation)
	end

	track.Priority = Enum.AnimationPriority.Action
	track:Play(0.1, 1, 1)
	return track
end

local attackTrack = playAttack(animator, attackAnimation)
local impactConnection = attackTrack:GetMarkerReachedSignal("Whoosh"):Connect(function()
	-- Attempt cue only. Confirmed contact feedback uses the server result.
	playSwingVfx()
end)

attackTrack.Stopped:Once(function()
	impactConnection:Disconnect()
end)
```

Run one tween per property at a time. When two tweens animate the same property, Roblox cancels the earlier one; a tween with a `DelayTime` cancelled an earlier fade as soon as it was played, during its delay. Start the second tween later with `task.delay` instead.

For R6 walk and run cycles, including how to pose rigid limbs without opening the sockets, follow [R6 animation](../production/r6-animation.md). For R15 rigs, priorities and blending, replication, the default Animate script, IK and procedural offsets, follow [R15 and animation runtime](../production/r15-and-animation-runtime.md).

If the same joint bends incorrectly in every clip, inspect the rig before retuning animation timing: verify rig type, bone or `Motor6D` hierarchy, joint orientation, rest pose, attachment alignment, skinning weights, and scale. If only one clip fails, inspect its imported keyframes and source rig. Test a known-good animation in Animation Editor and Avatar Setup before changing scripts. Use Adaptive Animation when custom body proportions need retargeting.

## Safe Defaults

- Cosmetic effects never decide damage, rewards, purchases, kill credit, inventory, or saved data.
- Receive confirmed outcomes through the project's existing validated event/replication contract; a small explicit `RemoteEvent` is one option, not a required new dependency. Never accept client-supplied damage or reward values as proof.
- Validate server-provided `Instance` references on the client before using them: check class, existence, and that the anchor is still in `Workspace`.
- Prefer an `Attachment` or `BasePart` anchor that already exists in the replicated world. If streaming can hide it, send a validated position or use a client-visible anchor contract instead of guessing.
- Keep effects bounded: cap `ParticleEmitter:Emit()` counts, avoid unbounded `Heartbeat` loops, clean temporary instances, and pool repeated bursts.
- Keep audio intentional: use a sound group or priority policy, avoid stacking identical one-shots, and test volume on phone speakers and headphones. Broadcast cue IDs, never asset IDs; see [Combat audio](../production/combat-audio.md#synchronize-to-the-action-clock).
- Camera shake, blur, flash, and FOV changes must be brief, cancelable, and optional when they can cause discomfort.
- If an API member, Studio-only feature, or platform limit is uncertain, consult `skills/rodex-research` and current official Creator Documentation before claiming it.

## Example: Confirmed client cosmetic effect

Assumptions:

- `ReplicatedStorage/Remotes/ImpactConfirmed` is a `RemoteEvent` visible to server and clients.
- Server fires it only after it validates an attack and applies the intended gameplay result.
- `ReplicatedStorage/Assets/VFX/HitImpact` is a `Model` containing `ParticleEmitter` and/or `Sound` descendants.
- Server passes an `Attachment` or `BasePart` that is replicated and located in `Workspace`.
- The client does not choose the target, damage, reward, or hit position.

Server-side confirmation shape:

```lua
-- ServerScriptService/CombatServer.server.lua
-- Only after server validation and damage/reward mutation succeed:
impactConfirmed:FireClient(player, impactAnchor)
```

Client playback:

```lua
-- StarterPlayer/StarterPlayerScripts/CombatVfx.client.lua
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local impactConfirmed = remotes:WaitForChild("ImpactConfirmed")
local impactTemplate = ReplicatedStorage
	:WaitForChild("Assets")
	:WaitForChild("VFX")
	:WaitForChild("HitImpact")

local MAX_LIFETIME = 2
local MAX_PARTICLES_PER_EMITTER = 64

local function getAnchorCFrame(anchor)
	if typeof(anchor) ~= "Instance" or not anchor:IsDescendantOf(workspace) then
		return nil
	end

	if anchor:IsA("Attachment") then
		return anchor.WorldCFrame
	end

	if anchor:IsA("BasePart") then
		return anchor.CFrame
	end

	return nil
end

impactConfirmed.OnClientEvent:Connect(function(anchor)
	local anchorCFrame = getAnchorCFrame(anchor)

	if not anchorCFrame or not impactTemplate:IsA("Model") then
		return
	end

	local effect = impactTemplate:Clone()
	effect:PivotTo(anchorCFrame)
	effect.Parent = workspace

	for _, descendant in ipairs(effect:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			local requestedBurst = tonumber(descendant:GetAttribute("BurstCount")) or 12
			local burstCount = math.clamp(requestedBurst, 1, MAX_PARTICLES_PER_EMITTER)
			descendant:Emit(burstCount)
		elseif descendant:IsA("Sound") then
			descendant:Play()
		end
	end

	Debris:AddItem(effect, MAX_LIFETIME)
end)
```

This is a low-frequency, easy-to-understand pattern. For repeated combat bursts, keep a small client-side pool of pre-cloned effects, reset emitters/sounds between uses, cap concurrent instances, and return unused effects to the pool instead of cloning every hit.

## Output

For polish guidance, return:

1. Desired player feedback and timing: anticipation, confirmation, impact, reward, or warning.
2. Exact asset/container placement and client/server ownership.
3. Smallest effect implementation with bounded lifetime and cleanup.
4. Mobile, controller, accessibility, and performance constraints.
5. Test path and measurement before/after.
6. Remaining risks, including unverified Studio behavior or missing asset conventions.

## Verification

- Play locomotion, attack, emote, and overlay tracks together; verify priorities, fade times, weights, speeds, and interruption behavior.
- Confirm marker-driven VFX and audio line up with the animation without making the gameplay result client-authoritative.
- Test player and NPC animation replication with `Test > Server & Clients`, respawn, join/leave, and missing or delayed `Animator` instances.
- For custom rigs, compare a known-good animation, inspect deformation at each joint, then retest after rig or weight changes.
- Run the applicable server/client test setup; confirm contact/reward feedback follows authoritative outcomes while attempt cues follow the declared action timeline. Record the actual client count and covered network cases.
- Run the Device Simulator (a Studio beta; see [UI device checks](../../../rodex-ui/references/interface-patterns.md)) for narrow portrait, notch, landscape, touch, and controller-supported flows.
- Confirm invalid or fake client damage/reward arguments cannot create a gameplay result or a trusted effect.
- Confirm missing/destroyed anchors, missing templates, respawn, streaming, and rapid repeated hits fail safely without errors.
- Check particle count, concurrent effect count, audio stacking, client frame time, memory, and remote frequency on a representative low-end device.
- Check that critical feedback still works with reduced sound, reduced camera motion, and color-vision limitations.

## Common Mistakes

- Playing confirmed-hit feedback before server confirmation, making a miss look like a hit.
- Letting client-sent target, damage, or reward data drive gameplay.
- Spawning a new emitter, sound, connection, or `Heartbeat` loop for every hit without cleanup or pooling.
- Using flashing color, loud audio, or camera shake as the only feedback channel.
- Testing only desktop Studio playtest and assuming mobile layout, audio, memory, and touch behavior match.

## Docs to Check

- [Animation in Roblox](https://create.roblox.com/docs/animation) for rigs, Animation Editor, inverse kinematics, and animation events.
- [Use animations](https://create.roblox.com/docs/animation/using) for the supported scripted playback path.
- [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator) for loading, reusing, and replicating `AnimationTrack` objects.
- [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack) for playback, blending, priority, speed, and lifecycle members.
- [Animation events](https://create.roblox.com/docs/animation/events) for marker-driven script timing.
- [Rigging and skinning](https://create.roblox.com/docs/art/modeling/rigging) for bone structure and deformation fundamentals.
- [Avatar Setup](https://create.roblox.com/docs/avatar-setup) for validating custom bodies and animations.
- [Adaptive Animation](https://create.roblox.com/docs/characters/adaptive-animation) for remapping custom rigs with different proportions.
- [RemoteEvent](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent) for one-way server/client confirmation.
- [ParticleEmitter](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter) for bounded `Emit()` bursts and clearing behavior.
- [Debris](https://create.roblox.com/docs/reference/engine/classes/Debris) for non-yielding temporary-instance cleanup and lifetime limits.
- [Sound objects](https://create.roblox.com/docs/sound/objects) for spatial versus global playback choices.
- [Model](https://create.roblox.com/docs/reference/engine/classes/Model) for `PivotTo()` placement.
