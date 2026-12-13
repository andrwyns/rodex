# R15 rigs and the animation runtime

The R15 rig, how the engine plays and blends clips, the default Animate script, procedural layers, authoring and upload rules, cost, and acceptance checks. General motion craft (blocking, spacing, contact, timing, readability) is rig-independent and lives in [R6 animation](r6-animation.md#blocking-spacing-and-easing); this page covers what changes on R15 and in the engine.

**Ownership.** Art owns this page: rig choice consequences, authoring, playback, blending and procedural presentation. Engineering owns gameplay authority, character and NPC lifecycle, network ownership and action contracts ([actions and game feel](../../../rodex-engineering/references/production/actions-and-game-feel.md), [NPC guide](../../../rodex-engineering/references/npc/guide.md)). The tested track manager [`AnimationSlots`](../../../../roblox/src/shared/AnimationSlots.luau) is listed with engineering's [reference implementations](../../../rodex-engineering/references/reference-implementations.md). QA diagnoses failures that persist after the checks below.

Labels: unlabelled facts come from the Creator Docs source (commit f1ece7c, 2026-12-12; checked 2026-12-13). **(Unverified)** marks a technique or symptom the docs do not state.

## Choose R6 or R15

| Question | Points to R15 | Points to R6 |
| --- | --- | --- |
| Avatar identity | Players keep their Marketplace avatar; every body sold there has at least a standard R15 rig. | A shared blocky look is the art direction. |
| Motion | Elbows, knees, spine and feet; emotes, mocap and IK. | Rigid-limb readability, the [R6 library](r6-clip-library.md) and Rodex R6 tooling. |
| Business | The U.S. 18+ DevEx rate excludes any game where a player can spawn into or swap to an R6 avatar during active playtime, so platform-avatar games need **R15 Only**; its animations need elbow and knee bends, and R6 packs on an R15 rig do not qualify. | — |
| Existing game | A conversion budget exists ([official conversion guide](https://create.roblox.com/docs/characters/r6-only-to-r15-only)). | Heavy R6-name scripting, ragdolls and hitboxes would all need rework. |

New games default to **R15 Only** in Avatar Settings (options: R6 Only, R15 Only, R15 and R6). With **R15 and R6**, branch on `Humanoid.RigType` and keep the two paths separately testable. The avatar setting governs players, not NPCs: R6 NPCs keep working beside R15 players. `Workspace.AvatarUnificationMode` lets R15 avatars join an R6 experience through invisible R6-named adapter parts welded to the R15 parts.

## The R15 rig

Fifteen parts plus `HumanoidRootPart`: `Head`, `UpperTorso`, `LowerTorso`, and per side `UpperArm`, `LowerArm`, `Hand`, `UpperLeg`, `LowerLeg`, `Foot` (prefixed `Left`/`Right`). Each joint is parented to its child part (Part1):

| Joint | Part0 → Part1 (joint lives in Part1) | R6 equivalent |
| --- | --- | --- |
| `Root` | HumanoidRootPart → LowerTorso | `RootJoint` in HumanoidRootPart |
| `Waist` | LowerTorso → UpperTorso | none |
| `Neck` | UpperTorso → Head | `Neck` in Torso |
| `LeftShoulder` / `RightShoulder` | UpperTorso → UpperArm | `Left Shoulder` / `Right Shoulder` in Torso |
| `LeftElbow` / `RightElbow` | UpperArm → LowerArm | none |
| `LeftWrist` / `RightWrist` | LowerArm → Hand | none |
| `LeftHip` / `RightHip` | LowerTorso → UpperLeg | `Left Hip` / `Right Hip` in Torso |
| `LeftKnee` / `RightKnee` | UpperLeg → LowerLeg | none |
| `LeftAnkle` / `RightAnkle` | LowerLeg → Foot | none |

- **Rig attachments.** Both parts of a joint hold a matching `<Joint>RigAttachment` (for example `LeftElbowRigAttachment` in LeftUpperArm and LeftLowerArm). They define the skeleton that retargeting uses: never move them per frame.
- **Joint class.** With `StarterPlayer.AvatarJointUpgrade` enabled (the default for new experiences), R15 player characters spawn with `AnimationConstraint` joints instead of `Motor6D`s. `IsA("Motor6D")` is false on them, and `C0`, `C1`, `Part0` and `Part1` are read-only aliases of the attachments. Find joints with `FindFirstChildWhichIsA("AnimationConstraint")`, falling back to `Motor6D` for custom and older rigs. `IsKinematic = true` (default) behaves like a Motor6D; `false` drives the joint by force for ragdoll and physical motion.
- **Attachments for gear.** Grips move to `RightHand`/`LeftHand`, neck, collar and front/back attachments to `UpperTorso`, waist attachments to `LowerTorso`; head attachments stay on `Head`. Attach through `Accessory` and `Attachment` objects rather than manual welds.
- **Authoring differences.** R6's socket-cover rule does not apply: R15 limbs bend at real joints, so poses read through elbow and knee angles and foot contact. Shoulder, hip and neck frames can differ by 90° between rigs, so author or re-author key clips on a standard R15 rig rather than renaming R6 data. To turn engine clips or mocap into either rig, see [Mocap and retargeting](r6-mocap-and-retarget.md).
- **Advanced R15** adds up to 37 optional bones (spine, clavicles, fingers, toes). These need `HumanoidRigDescription` and, for hands, `DigitsRigDescription`.

### Body scale, Rthro and layered clothing

- **Scale values.** R15 rescales through `NumberValue`s inside the Humanoid: `BodyHeightScale`, `BodyWidthScale`, `BodyDepthScale`, `HeadScale`, `BodyProportionScale` and `BodyTypeScale`, applied while `Humanoid.AutomaticScalingEnabled` is true. `HumanoidDescription` `HeightScale`, `WidthScale`, `DepthScale`, `HeadScale`, `ProportionScale` and `BodyTypeScale` map to them through `Humanoid:ApplyDescriptionAsync()` (`ApplyDescription` is deprecated).
- **Rthro.** `BodyTypeScale` 0 is the standard R15 shape and 1 is taller and more slender; `ProportionScale` (wide 0 to narrow 1) has no effect while `BodyTypeScale` is 0. The Importer's R15 Rig Scale options give Normal (Rthro), Slender (Rthro Narrow) or Classic (Default) body scale. Classic avatars are about 5 studs tall; humanoid proportions about 6 to 6.5.
- **Game control.** Avatar Settings > Body offers Custom Scale (absolute height range) and Custom Build (limits on type, height, width, head and proportion). The **Consistent Gameplay** preset gives every avatar the same height and box collider; use gameplay colliders so reach does not follow the mesh.
- **Animation consequences.** One clip on many proportions can slide feet, intersect limbs, offset shoulders and hips, clip the camera and change interaction distance. Keep a validation set of body types, including extremes. Changing size or scale during play rebuilds the avatar's render cluster; avoid it in hot paths.
- **Layered clothing** is weighted to the R15 rig with inner and outer cages, so it deforms with every pose. Review clips with layered jackets, skirts and long hair for clipping at extreme poses. Spawning or modifying many layered-clothing characters is expensive.

## Runtime playback

**Where tracks come from.** Every playing clip is an `AnimationTrack` from `Animator:LoadAnimation(animation)`. The Animator sits under a `Humanoid`, or under an `AnimationController` for rigs without a Humanoid, and must be in the Workspace when you load. Each `LoadAnimation` call creates a **new** track, so keep the track or look it up with `Animator:GetTrackByAnimationId(id)` (returns the first match or nil). `Humanoid:LoadAnimation` and `AnimationController:LoadAnimation` are deprecated. Animation graphs (`AnimationGraphDefinition`, built in the Animation Graph Editor) load the same way and take inputs through `AnimationTrack:SetParameter`.

**Replication.**

| Rig | Start the track on | Seen by others? |
| --- | --- | --- |
| A player's character (Animator under its Humanoid or AnimationController) | That player's client | Yes: replicates to the server and other clients |
| Any other model (NPC, prop) | The server | Yes, only when loaded and started on the server |
| Any rig whose Animator was created locally | The local client | Never: the Animator must be created on the server to replicate |

Client-only NPC animation is a deliberate non-replicating choice (see Performance). Cosmetic triggers still follow the server-confirmed outcome; a marker never grants damage.

**Priority.** `Enum.AnimationPriority`, highest to lowest: `Action4`, `Action3`, `Action2`, `Action`, `Movement`, `Idle`, `Core`. `Core` has enum value 1000 but is the **lowest**; Roblox default animations and catalog bundles play at Core, and Idle through Action4 are for developers. Per joint, tracks are evaluated from high to low priority while the weight sum stays under 1; once it reaches 1, lower tracks are skipped for that joint. Same-priority tracks blend by weight. A Pose with weight 0 leaves the joint to lower tracks (measured on R6 in the [R6 engine facts](r6-animation.md#authoring-keyframes-with-luau); not re-measured on R15).

**Play, weight, speed.** `Play(fadeTime, weight, speed)` defaults to 0.1, 1, 1 and fades weight in from 0. `AdjustWeight(weight, fadeTime)` and `AdjustSpeed(speed)` change a playing track; speed 0 pauses and negative plays backwards. `Play` on a playing track restarts it. Set `TimePosition` only after `Play`. `Length` is 0 until the clip loads. Changing `Looped` takes effect at the end of the current loop. After `Stop`, call `Play` again before `AdjustWeight` works. `Stop(0)` can freeze joints whose `MaxVelocity` is 0; keep a short fade.

**Events and cleanup.** Use `GetMarkerReachedSignal(name)`; its handler receives the marker's parameter string. `KeyframeReached` is superseded. `Stopped` fires when the track finishes; `Ended` fires once its fade-out is done and the rig is unaffected. `Animator:GetPlayingAnimationTracks()` includes fading tracks. The docs state no per-Animator track cap; the cost to control is repeated `LoadAnimation`. Disconnect marker handlers when a slot changes clip; a cached track replayed later otherwise still fires old handlers.

**Preloading.** Load each track when the character spawns and treat `Length > 0` as loaded before relying on timing. Passing `Animation` instances to `ContentProvider:PreloadAsync` warms them during a loading screen (Unverified that it fetches clip data; the docs describe content links in general).

`AnimationSlots` enforces one track per slot: it caches one track per slot and animation ID, fades out the slot's previous track, adjusts instead of restarting a clip already playing, and ties marker handlers to the current play. The swing here is the client's attempt cue; the server still decides the hit.

```lua
--!strict
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnimationSlots = require(ReplicatedStorage.Shared.AnimationSlots)

local clips = ReplicatedStorage:WaitForChild("Animations")
local whoosh = ReplicatedStorage:WaitForChild("Sounds"):WaitForChild("Whoosh") :: Sound

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local slots = AnimationSlots.new(animator, { fadeTime = 0.12 })
	slots:play("Stance", clips:WaitForChild("CombatIdle") :: Animation, {
		priority = Enum.AnimationPriority.Idle,
		looped = true,
	})
	ContextActionService:BindAction("Swing", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			slots:play("Action", clips:WaitForChild("Swing") :: Animation, {
				priority = Enum.AnimationPriority.Action,
				restart = true,
				markers = {
					Whoosh = function()
						whoosh:Play()
					end,
				},
			})
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	humanoid.Died:Once(function()
		ContextActionService:UnbindAction("Swing")
		slots:destroy(0.2)
	end)
end

local player = Players.LocalPlayer
if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)
```

## Default Animate script and avatar animation settings

- **Game-wide settings.** Avatar Settings > Movement > **Animation Packs**: Player Choice (default; keeps the player's style pack), Standard R15 or Standard R6. **Animation Clips**: Player Choice or Custom Clips, which override individual default animations on top of the pack. Prefer these settings over scripts when they cover the need.
- **Per character.** The character's `Animate` script holds `Animation` values: `run.RunAnim`, `walk.WalkAnim`, `jump.JumpAnim`, `idle.Animation1` and `idle.Animation2`, `fall.FallAnim`, `swim.Swim`, `swimidle.SwimIdle`, `climb.ClimbAnim`. The documented pattern sets their `AnimationId` from a server script on `CharacterAppearanceLoaded`, after stopping the Animator's playing tracks. Each idle variant's `Weight` value sets how often it is chosen (weight / total).
- **Through HumanoidDescription.** `IdleAnimation`, `WalkAnimation`, `RunAnimation`, `JumpAnimation`, `FallAnimation`, `ClimbAnimation` and `SwimAnimation` take asset IDs applied with `ApplyDescriptionAsync`.
- **Authoring a replacement.** Rename the final keyframe `End` (case-sensitive) before publishing a clip that replaces a default. Defaults play at Core, so any developer priority overrides them per joint; leave unkeyed joints out of upper-body clips so the default walk keeps the legs.
- **Packs.** Catalog pack IDs are listed in the [Use animations](https://create.roblox.com/docs/animation/using#catalog-animations) reference. Marketplace packs must target a standard R15 rig, be original, use `CurveAnimation` clips of at most 10 s each, and loop every clip except Jump.

## Procedural layers

**Frame order.** `PreRender` → `PreAnimation` (adjust speed or priority here) → the Animator writes each joint's `Transform` → `PreSimulation` → `Transform` values are applied as a batch → physics → `PostSimulation` → `Heartbeat`. With `Workspace.UseFixedSimulation` enabled, the docs place offsets in `RunService:BindToSimulation()` callbacks, which run after the Animator writes the pose and before physics, at a fixed rate (default `Hz30`). Without it, use `PreSimulation`. Offsets written in `RenderStepped` or `Heartbeat` are overwritten or a frame late.

**Transform, not C0.** Multiply the offset in: `joint.Transform = offset * joint.Transform`. Keep the offset in a script variable, because the Animator overwrites `Transform` every step. Skip the write when `Animator.EvaluationThrottled` is true, or the offset stacks on the reused pose and drifts. On a rig with no Animator, assign `joint.Transform = offset` directly. `C0` applies immediately, is read-only on `AnimationConstraint`, and rewriting it per frame on an avatar is a documented performance cost. `Transform` does not replicate: replicate the input (aim angle, look target) as a server-validated attribute and let each client build the pose; read the local player's own input directly.

**IKControl.** Parent it to the Humanoid or AnimationController with an Animator, and set `Type`, `EndEffector`, `Target` and `ChainRoot` or it does nothing.

| Property | Behaviour |
| --- | --- |
| `Type` | `Transform` (full 6-DoF), `Position`, `Rotation`, `LookAt` (points an axis, forward by default, at the target) |
| `ChainRoot` → `EndEffector` | Every part between them is overridden. EndEffector may be a BasePart, Motor6D, Bone or Attachment; its pivot moves to the target. Avoid the character root as ChainRoot. |
| `Pole` | Optional bend target. When nil, standard arm (UpperArm → Hand) and leg (UpperLeg → Foot) chains bend sensibly; other chains may not. |
| `Weight` | 0–1, default 1. Weight 0 does not disable the solve; set `Enabled = false`. |
| `SmoothTime` | Default 0.05 s critically damped smoothing; 0 disables it. |
| `Priority` | Integer, default 0; higher values solve later and win. |
| `Offset`, `EndEffectorOffset` | Extra CFrames on the target and the effector, for example to choose the LookAt axis. |

`GetChainLength()` is the maximum reach; a farther target leaves the limb fully extended. Limit elbows with a `HingeConstraint` and wrists with a `BallSocketConstraint` on the existing rig attachments. Do not add `Transform` offsets to joints an IKControl drives: nothing can apply after the solve. If joint limits stop IK reaching its goal, turn off `LimitsEnabled` on that joint's `BallSocketConstraint`.

Recipes (Unverified tuning; check in Studio):

- **Look-at.** `LookAt`, ChainRoot `UpperTorso`, EndEffector `Head`, Weight 0.5–0.7, SmoothTime 0.1–0.2, Target an attachment on the point of interest. Fade `Weight` out when the target leaves a cone in front of the character.
- **Foot planting.** Per leg, `Position` or `Transform` with ChainRoot `UpperLeg`, EndEffector `Foot` (or a sole attachment), and a target attachment placed by a downward raycast from the animated foot. Blend Weight in only while that foot is planted in the clip, using markers or a curve, so swinging feet stay keyframed.
- **Velocity lean.** Roll the `Root` joint by the root-relative sideways velocity, clamped to a few degrees and smoothed:

```lua
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MAX_LEAN = math.rad(8)
local character = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local animator = humanoid:WaitForChild("Animator") :: Animator
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local joint = character:WaitForChild("LowerTorso"):WaitForChild("Root") :: AnimationConstraint
local lean = 0

RunService.PreSimulation:Connect(function(deltaTime: number)
	if animator.EvaluationThrottled then
		return
	end
	local velocity = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local target = math.clamp(-velocity.X / math.max(humanoid.WalkSpeed, 1), -1, 1) * MAX_LEAN
	lean += (target - lean) * math.min(deltaTime * 10, 1)
	joint.Transform = CFrame.Angles(0, 0, lean) * joint.Transform
end)
```

Cast to `Motor6D` instead on rigs without the joint upgrade, and check the roll sign in Studio.

## Authoring and import

- **Animation Editor.** Set priority and looping per clip; a looping clip does not interpolate from the last key back to the first, so copy the first keys to the end. Show the event track to add named markers with a parameter string. Saving stores a `KeyframeSequence` in ServerStorage for editing; games reference the **published** asset. Animation Capture can generate keys from webcam face recording or uploaded full-body video.
- **Curves.** Opening the Curve Editor converts the clip to a `CurveAnimation`; with the Euler default, quaternion keys are converted irreversibly. Choose Quaternions first when that matters. `CurveAnimation` stores one curve per channel under folders that mirror the joint hierarchy, can match partial or relative hierarchies, and can drive `FaceControls`. Preview unpublished clips with `AnimationClipProvider:RegisterAnimationClip()`; R6 previews via `KeyframeSequenceProvider` are covered in [R6 animation](r6-animation.md#authoring-keyframes-with-luau).
- **Custom characters.** Import with Rig Type **Custom** and run Adaptive Animation (Avatar tab): map at least the 15 standard joints into a `HumanoidRigDescription` and enforce a T-pose. The character can then play any R15 animation. Bone channels in `CurveAnimation` need trusted creator status for Marketplace upload.
- **Ownership and permission.** If the clip will run in a group-owned game, choose the group as **Creator** when publishing. The Asset Privacy setting does not cover Animations; each animation's Creator Dashboard **Permissions** page grants use to collaborators and to experiences by universe ID, and a game grant cannot be revoked. Your own assets always load in your own games. Without permission the asset cannot load in Studio, and Output shows a clickable error. Symptom (Unverified): the track never moves the rig, so the character keeps its default animation or holds its bind pose. Check the asset's creator against the game owner first.
- **Blender to R15.** Use the standard hierarchy Root → HumanoidRootNode → LowerTorso → UpperTorso and limbs with the exact names above. Root and LowerTorso sit at 0, 0, 0. Face +Z with Y up, freeze transforms, and export in I-, A- or T-pose. Skin with at most 4 influences per vertex and none on Root. Import FBX or glTF (both carry animation data) with Rig Type R15 and the intended Rig Scale. Then play the clip on a standard R15 rig and several bodies.

## Performance

- **Throttling.** Clients may throttle animation on remotely simulated models by camera visibility, frame rate and active animation count (`Workspace.ClientAnimatorThrottling`: Default, Disabled, Enabled). `Animator.PreferLodEnabled` (default true) allows distance- and budget-based LOD per Animator; set it false only for a few hero NPCs.
- **NPCs.** Server-played NPC animation is simulated on the server and replicated. With many NPCs, create their Animators on each client and play locally, which also lets you skip distant NPCs; nobody else sees those tracks, so drive them from replicated state. Static NPCs need only an `AnimationController`; moving NPCs can pair a custom mover with one. Pool NPCs that respawn often and spawn only near players.
- **Avatars.** Avoid repeated size changes and late hierarchy edits on live avatars. Attach extra parts outside the avatar model's hierarchy.
- **Budget evidence.** Count active Animators and playing tracks per client, and profile the client and server with the expected crowd on low-end devices. Lune specs do not measure engine cost.

## Acceptance criteria

A clip or system is done when all of these hold, recorded with device, rig and body set:

1. Plays on a standard R15 rig and on at least a short, a tall Rthro and a wide body; planted feet drift under 0.1 stud during contact and the head and neck track correctly (Unverified threshold; tune per game).
2. Each track has a stated priority and slot; with locomotion, idle and every overlay running together, no joint pops when a track starts or stops.
3. Seen from a second client: player-character tracks replicate; NPC tracks match the intended ownership model.
4. Markers fire once per play, and no handler outlives its character or slot.
5. Every published clip loads in the target universe from a fresh server, with no permission errors in Output.
6. Procedural layers skip throttled frames, write only `Transform`, and leave no residual offset when disabled.

| Failure | Likely cause | Check |
| --- | --- | --- |
| Foot sliding | Stride length and walk speed disagree; proportions differ from the authoring rig; IK weight on a swinging foot | Match the stride to `WalkSpeed` with `AdjustSpeed`; review on several bodies; gate foot IK by contact |
| Attack plays only on the arms, or not at all | A higher-priority track already holds the joints with weight sum ≥ 1, or the attack has weight-1 poses it does not need | List tracks with priorities and weights; leave unkeyed joints out of overlays |
| Default walk freezes under a custom idle | Idle keys the legs at weight 1 | Remove leg poses from the upper-body idle |
| Others cannot see an animation | Animator created on a client, NPC track started on a client, or the rig is not the player's character | Recheck the replication table; create Animators on the server |
| Default animation or bind pose instead of the clip | Permission or ownership failure, wrong `AnimationId`, or an R6 clip on R15 (`Torso` poses) | Output errors; creator vs game owner; clip pose names |
| Scripts break on new characters | Code looks for `Motor6D` or writes `C0` on upgraded rigs | Accept `AnimationConstraint`; write `Transform` |
| Lag spikes when an ability fires | `LoadAnimation` per use creates tracks | Cache tracks per slot (`AnimationSlots`) or use `GetTrackByAnimationId` |
| Procedural offset drifts | Offset applied on throttled frames or read back from `Transform` | Check `EvaluationThrottled`; keep the offset in a variable |

## Sources

[Use animations](https://create.roblox.com/docs/animation/using), [Animation Editor](https://create.roblox.com/docs/animation/editor), [animation events](https://create.roblox.com/docs/animation/events), [Curve Editor](https://create.roblox.com/docs/animation/curve-editor), [procedural animation](https://create.roblox.com/docs/animation/procedural-animation), [inverse kinematics](https://create.roblox.com/docs/animation/inverse-kinematics), [Animation Graph Editor](https://create.roblox.com/docs/animation/graph-editor), [animation capture](https://create.roblox.com/docs/animation/capture), [R6 Only to R15 Only](https://create.roblox.com/docs/characters/r6-only-to-r15-only), [Adaptive Animation](https://create.roblox.com/docs/characters/adaptive-animation), [character body specifications](https://create.roblox.com/docs/avatar/character-bodies/specifications), [animation packs](https://create.roblox.com/docs/avatar/animation-packs), [Avatar Settings](https://create.roblox.com/docs/studio/avatar-settings), [asset privacy](https://create.roblox.com/docs/projects/assets/privacy), [performance: improve](https://create.roblox.com/docs/performance-optimization/improve); classes [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator), [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack), [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), [Motor6D](https://create.roblox.com/docs/reference/engine/classes/Motor6D), [IKControl](https://create.roblox.com/docs/reference/engine/classes/IKControl), [AnimationController](https://create.roblox.com/docs/reference/engine/classes/AnimationController), [CurveAnimation](https://create.roblox.com/docs/reference/engine/classes/CurveAnimation), [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid), [HumanoidDescription](https://create.roblox.com/docs/reference/engine/classes/HumanoidDescription), [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService), [ContentProvider](https://create.roblox.com/docs/reference/engine/classes/ContentProvider); enums [AnimationPriority](https://create.roblox.com/docs/reference/engine/enums/AnimationPriority), [IKControlType](https://create.roblox.com/docs/reference/engine/enums/IKControlType).
