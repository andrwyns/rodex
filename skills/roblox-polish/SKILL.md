---
name: roblox-polish
 description: Use when Roblox player feedback needs VFX, particles, beams, trails, audio, camera, animation, lighting, cleanup, or cross-device feel improvements.
---

# Roblox Polish

## Boundaries

Do not use for layout or flow design as the primary UI task, runtime debugging, or unmeasured optimization.

Use this skill to make gameplay feel responsive and alive without hiding the real game state or spending unmeasured frame, memory, or network budget.

## Focus

- VFX: particles, beams, trails, impact bursts, hit flashes, pooling, and cleanup.
- Audio: layered one-shots, spatial placement, priority, ducking, repetition limits, and mobile-safe loudness.
- Camera and animation: anticipation, hit confirmation, restrained camera motion, cancelable tweens, and readable timing.
- Lighting and environment: contrast, color, atmosphere, and post-processing that support gameplay readability.
- Feedback: action → response → reward; pair sound, motion, color, and text so one missing channel does not hide important information.
- Accessibility: do not use color, camera motion, or audio as the only signal; provide readable UI and reduce-intensity options where motion is strong.

## Workflow

1. Name player action and desired feedback: anticipation, confirmation, impact, reward, warning, or failure.
2. Identify authoritative result and presentation event. Server decides damage, reward, purchase, inventory, and progression; client presents confirmed outcomes.
3. Choose exact asset and script placement. Keep shared cosmetic templates in `ReplicatedStorage/Assets/VFX` or `ReplicatedStorage/Assets/Audio`; keep playback in a client `LocalScript` such as `StarterPlayer/StarterPlayerScripts/CombatVfx.client.lua`.
4. Build one bounded effect: explicit lifetime, capped particle burst, one-shot audio, and cleanup. Use pooling for frequent effects instead of cloning indefinitely.
5. Test readability on desktop, touch, controller, narrow portrait, landscape, and low-end representative devices.
6. Measure client frame time, memory, effect count, sound count, and remote rate before and after high-frequency polish.

## Safe Defaults

- Cosmetic effects never decide damage, rewards, purchases, kill credit, inventory, or saved data.
- Client listens for a server-confirmed result through a small explicit `RemoteEvent`; never accept client-supplied damage or reward values as proof.
- Validate server-provided `Instance` references on the client before using them: check class, existence, and that the anchor is still in `Workspace`.
- Prefer an `Attachment` or `BasePart` anchor that already exists in the replicated world. If streaming can hide it, send a validated position or use a client-visible anchor contract instead of guessing.
- Keep effects bounded: cap `ParticleEmitter:Emit()` counts, avoid unbounded `Heartbeat` loops, clean temporary instances, and pool repeated bursts.
- Keep audio intentional: use a sound group or priority policy, avoid stacking identical one-shots, and test volume on phone speakers and headphones.
- Camera shake, blur, flash, and FOV changes must be brief, cancelable, and optional when they can cause discomfort.
- If an API member, Studio-only feature, or platform limit is uncertain, consult `skills/roblox-docs` and current official Creator Documentation before claiming it.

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

- Run `Test > Server & Clients` with at least one server and two clients; confirm cosmetics follow confirmed server outcomes only.
- Run Device Emulator for narrow portrait, notch, landscape, touch, and controller-supported flows.
- Confirm invalid or fake client damage/reward arguments cannot create a gameplay result or a trusted effect.
- Confirm missing/destroyed anchors, missing templates, respawn, streaming, and rapid repeated hits fail safely without errors.
- Check particle count, concurrent effect count, audio stacking, client frame time, memory, and remote frequency on a representative low-end device.
- Check that critical feedback still works with reduced sound, reduced camera motion, and color-vision limitations.

## Common Mistakes

- Playing a client effect before server confirmation, making a miss look like a hit.
- Letting client-sent target, damage, or reward data drive gameplay.
- Spawning a new emitter, sound, connection, or `Heartbeat` loop for every hit without cleanup or pooling.
- Using flashing color, loud audio, or camera shake as the only feedback channel.
- Testing only desktop Studio playtest and assuming mobile layout, audio, memory, and touch behavior match.

## Docs to Check

- [RemoteEvent](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent) for one-way server/client confirmation.
- [ParticleEmitter](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter) for bounded `Emit()` bursts and clearing behavior.
- [Debris](https://create.roblox.com/docs/reference/engine/classes/Debris) for non-yielding temporary-instance cleanup and lifetime limits.
- [Sound objects](https://create.roblox.com/docs/sound/objects) for spatial versus global playback choices.
- [Model](https://create.roblox.com/docs/reference/engine/classes/Model) for `PivotTo()` placement.
