# VFX recipes and replication

Use this guide to build combat, ability and ambient effects in Roblox Studio and to make every player see them. It covers the instances that make up an effect, the emitter settings that shape it, a replication contract that keeps the server authoritative, and recipes for common effect families.

The recipes come from a study of 21 videos made on 2026-12-02: the tutorial *The RIGHT Way to Use VFX in Roblox* (Develuper), the *UNCUT ROBLOX VFX GUIDE: Emitter Shapes* (Narasuna), and frame samples from 19 showcases in the community [Roblox Studio VFX playlist](https://www.youtube.com/playlist?list=PLJVXSayzPbcCMHaklhj6EHypPuf3thM1v). The [source index](#source-index) lists each video. Showcases were sampled as 12 evenly spaced frames, so a recipe describes visible layers and timing, not the creator's exact property values. Property behavior was checked against the [ParticleEmitter reference](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter) on the same date.

## Choose the building blocks

An effect is a stack of layers. Pick the instance that matches each layer's job.

| Layer job | Instance | Typical use in the studied effects |
| --- | --- | --- |
| Soft volume: fire, smoke, mist, glow cores | `ParticleEmitter` | Aura flames, explosion smoke, frost mist |
| Directional streaks: sparks, speed lines, shards | `ParticleEmitter` with `Orientation = VelocityParallel` and a stretched `Squash` | Hit sparks, nebula streaks, blackhole inflow |
| Ribbons that follow motion | `Trail` between two attachments on a weapon or limb | Flame sword arcs, dash streaks |
| Straight or curved connections | `Beam` between two attachments | Lasers, lightning bolts, claw scratch lines, sky pillars |
| Solid shapes with a silhouette | `MeshPart` or `SpecialMesh` shells with `Neon` or a transparent texture, tweened in size and transparency | Crescent slashes, shockwave rings, explosion domes, ice crystals, sphere shells |
| Flat ground marks | `Decal` or a thin part with a texture, faded out | Scorch marks, magic circles, portal discs |
| Scene light | `PointLight` or `SpotLight` in the effect, tweened in `Brightness` | Impact flashes, aura underglow |
| Screen grade | `ColorCorrectionEffect`, `BloomEffect`, temporary `Lighting` changes | Whiteout flashes, transformation darkening |
| Character tint | `Highlight` | Silhouette flash on transformation or hit |

Build the effect from layers you can name. The strongest showcases had a core, a directional element, an impact accent, a ground contact and an aftermath, each visible for its own time window. See the [layering rules](animation-vfx-and-cinematics.md#step-3-assemble-effects-as-purposeful-layers) for the general method.

## Shape the emitter

Where the emitter lives decides where particles spawn. Parented to a `BasePart`, particles spawn within the part's bounds or shape. Parented to an `Attachment`, they spawn from the attachment's position. Use a part when the emission shape matters, and an attachment when the effect should start from one point such as a palm, a foot or a sword tip.

| Property | Effect | Studio use |
| --- | --- | --- |
| `Shape` | `Box`, `Sphere`, `Cylinder` or `Disc` | Pick the silhouette the particles should fill. The shape scales with the parent part, so a flattened part gives flat emission. |
| `ShapeStyle` | `Volume` fills the shape; `Surface` emits only from its surface | Use `Surface` for shells and rings, `Volume` for clouds. |
| `ShapeInOut` | Emit outward, inward or both | Inward emission pulls particles to the centre for charge-ups and blackholes. |
| `ShapePartial` | Cylinder: top radius proportion, 0 makes a cone. Disc: inner radius proportion, 1 emits only on the rim. Sphere: emission angle, 0.5 gives a half dome. | Cones for funnels and tornadoes, disc rims for rings, half spheres for ground domes. |
| `LockedToPart` | Active particles move with the emitter's parent | Enable on auras and anything carried by a moving character. |
| `VelocityInheritance` | Particles inherit some of the parent's velocity | Use 1 as a softer alternative to `LockedToPart` for trails behind a dash. |
| `Orientation` | `FacingCamera`, `FacingCameraWorldUp`, `VelocityParallel`, `VelocityPerpendicular` | Use `VelocityParallel` for streaks; `VelocityPerpendicular` for flat ground ripples. |
| `Squash` | Non-uniform scale over lifetime; positive values stretch vertically | Stretch sparks into needles. |
| `LightEmission` | 0 is normal blending, 1 is additive | Use 1 for energy, fire and lightning against dark or mid scenes. On pale maps and bright skies, additive layers stack to white: SyphoDev measured the share of near-white pixels in a capture fall from 44% to 15% when the bodies dropped to 0.35–0.55, while shrinking particles did not help. Keep the white core additive and the coloured body lower. Keep smoke near 0 so it can darken. |
| `LightInfluence` | 0 ignores scene light; 1 is fully lit | Set 0 for glowing effects so they still read at night. |
| `Brightness` | Scales emitted light when `LightInfluence` is 0 | Raise it for cores; check bloom before going higher. |
| `ZOffset` | Moves particles toward or away from the camera without resizing | Keep a core in front of its smoke. |
| `TimeScale` | 0 to 1 playback speed | Freeze or slow an effect for a hit stop. |
| `Emit(count)` | Emits a burst immediately | Use for impacts instead of toggling `Enabled`. |

The emitter-shape guide reports that the disc shape makes rings more simply than a hollow cylinder. Its description of disc `ShapePartial` is reversed: the documentation says 1 emits on the rim and 0 fills the disc.

For bursts, the tutorial lowers particle size and removes the slow fade-in, so the explosion appears at full strength on its first frame. Start the `Transparency` sequence opaque, fade it out, and keep the `Lifetime` short.

## Play baked frames with a flipbook

A `ParticleEmitter` can play an animated texture sheet, so effects built in another tool can be filmed frame by frame and played in Roblox.

- Set `FlipbookLayout` to `Grid2x2`, `Grid4x4` or `Grid8x8`, or to `Custom` with `FlipbookSizeX` and `FlipbookSizeY`. A 4×4 sheet holds 16 frames.
- Set `FlipbookMode`: `Loop` for auras and fire, `OneShot` for explosions and impacts, `PingPong` to play forward then back, `Random` to crossfade between frames in random order, for flicker and twinkle.
- `FlipbookFramerate` sets playback speed for looping modes. `OneShot` ignores it and spreads the frames evenly over the particle's `Lifetime`, so set `Lifetime` to frames ÷ fps: 16 frames at 30 fps is about 0.53 s. The video baked at 20 to 30 fps (aura 20, fire chunk 24, explosion 30). `FlipbookStartRandom` desynchronizes looping particles; `FlipbookBlendFrames` smooths between frames.
- A long one-shot can exceed one sheet. The video's 48-frame explosion used three 4×4 sheets played one after another; schedule each sheet's emitter to start as the previous one ends.
- Make loops seamless by blending the last frames into the first. Start a baked one-shot on its second frame if the first holds warm-up leftovers from the bake.
- **Clean transparency.** A camera cannot capture see-through pixels directly. Render each frame once on black and once on white; where the two differ shows how transparent each pixel is, which gives an alpha cutout that works on any background.
- Measure the played size in Studio. The video reports its aura came out twice the expected size with its feet under the floor; Roblox documents `Size` as the full width of the square texture, so verify against a reference part rather than assuming either.

## Organize effects in Studio

1. Build each effect in a test place in Edit mode. Prepare one rig per effect state, such as normal and transformed, so the layers can be judged side by side.
2. Group emitters into attachments by origin point. In the tutorial's transformation, a fire column comes from an attachment at the feet, small glows sit on the head, and the body fire is parented directly to every body part to cover the whole silhouette.
3. Tag each emitter with an attribute that says how it plays. The tutorial uses a `VFXType` attribute: `Loop` stays enabled while the state lasts, and `Explosion` is enabled for a short time and then disabled.
4. Move finished effects into `ReplicatedStorage` as templates. For a character effect, mirror the rig's hierarchy, for example `Template/LeftHand/PalmAttachment/Core`, so a script can copy each child to the matching body part.
5. Keep a separate invisible, anchored, non-colliding part template for effects that happen in the world, such as an impact point.
6. Add sounds next to the emitters they belong to, so the same helper can play both.

Follow the engineering skill's [Explorer organization guide](../../../rodex-engineering/references/architecture/guide.md) for where templates and scripts live.

## Authoring workflow from creator tutorials

These steps and values come from a second study on 2026-12-10 of creator tutorials and showcases (listed in the [source index](#source-index)). Values marked with a video time were read on screen or stated in the narration; treat them as starting points and tune them in the real camera.

### Make the texture

1. Author textures as pure white on transparent, so `Color` can tint one texture into many effects. Texture libraries cover most needs; the hour-long aura tutorial made no textures of its own.
2. In After Effects, a crescent slash is a white solid with an animated triangle mask, bent into an arc by a pre-comp with Polar Coordinates (Rect to Polar). Roughen Edges (Spiky) adds brushed edges, a black duplicate behind gives depth on bright backgrounds, and a Linear Wipe on an adjustment layer crops the tail. Render 16 frames and pack them into a 4×4 sheet for a [flipbook](#play-baked-frames-with-a-flipbook). Judge the alpha over a temporary grey solid and remove it before rendering.
3. In Blender, energy shells come from a subdivided sphere whose vertices are removed by a noise mask (Vertex Weight Edit driven by a Clouds texture, then a Mask modifier), twisted with Simple Deform. Stack a bright outer shell over a darker inner one.

### Assemble in Studio

- Anchor each layer group on its own `Attachment`. For a straight beam, put one attachment on each of two parts, so the end part can be moved freely.
- For a character aura, author a template rig: a transparent body part with attachments named by job (glow, ground, beams), with the ground on its own part so each emission box can be sized separately. Copy the template onto each character by part name, with every emitter disabled.
- Emitter plugins (VFX Forge, VFX Studio, Ros Particle Editor and similar) store count, delay and duration per emitter as attributes, give curve editors with easing presets, and resize, retime or recolour a whole effect at once. Retiming by 0.5 doubled lifetime and quartered rate in one step.
- Build in normal lighting, then judge in the dark scene the effect is meant for and in the real map. Disable and re-enable every emitter together before judging, so the layers play in sync.

### Emitter tricks

| Need | Setting | Source |
| --- | --- | --- |
| Steady glow with no flicker | `Lifetime` 1, `Rate` 2, `Transparency` 1→0→1: the two overlapping particles sum to a near-constant glow | Twist VFX 12:37 |
| A particle that stays put but keeps a velocity-based orientation | `Speed` 0.001, never 0; at 0, `VelocityPerpendicular` sprites vanish | Twist VFX 3:58; VoiceLessDev34 Part 2 6:04 |
| A textured slash with no mesh | Crescent texture, `Speed` 0.001, `SpreadAngle` 0, `Rotation` -360,360 and a `RotSpeed` that matches the drawn direction | VoiceLessDev34 Part 2 6:04; TerKungTH 23:31 |
| Flat ground ripple or circle | `Orientation` `VelocityPerpendicular`, `ZOffset` 0, emitter lifted just above the floor (a `ZOffset` pushes half the sprite underground) | Twist VFX 16:13 |
| Glow in front of the body, particles behind it | `ZOffset` 2–4 on body glows, -1 on limb emitters | Twist VFX 12:07, 38:20 |
| Fade a flat additive texture | With `LightEmission` 1, lower `Brightness` instead of editing curves; final values were 0.005–0.03. Place a layer at `Brightness` 10 to see it, then turn it down | Twist VFX 18:45 |
| Dark backing for contrast | Duplicate the layer with `LightEmission` 0 and `Color` black, beams included | TerKungTH 3:03 |
| Fast sparks and streaks | `Lifetime` 0.05–0.175 with `Speed` 100–600, `Squash` from about 3 to -3 | TerKungTH 8:07, 7:45 |
| Muzzle and hit flares | `Lifetime` 0.05–0.15, `Speed` 0, `LockedToPart`, `Size` 0→peak→0; stack a white star, a smaller black star and a wide streak | TerKungTH 4:47 |
| A random still frame per particle | Flipbook `Loop`, framerate near 0, `FlipbookStartRandom` | Twist VFX 30:10 |
| Upright streaks seen from the side | `Orientation` `FacingCameraWorldUp` | Twist VFX 31:11 |
| A ring that pops open and holds | `Size` curve easing out (exponential) from 0 to its final size | TerKungTH 9:23 |
| Spiral beam | `CurveSize0/1` 5–6, `Segments` 50, `FaceCamera`, `TextureMode` `Stretch`; duplicate with negated curve sizes for a double spiral. The texture must reach both edges or it bunches up | Twist VFX 22:30 |
| One emitter, two roles | `SpreadAngle` 15,15 makes a rising column; 100,100 makes a scattered cloud | VoiceLessDev34 Part 3 |
| Cheap whole-body glow | `Highlight` with `FillTransparency` 0.9 and `DepthMode` `Occluded`; its outline width is fixed | Twist VFX 37:35 |

Fade every particle in and out, by size or transparency; specs that pop in at full opacity read as mistakes. Randomize with min,max ranges (`Rotation` -360,360, `Lifetime`, `Speed`); uniform speed is the most common tell. Prefer `Disc` or `Sphere` shapes so the emission area does not read as a box. Keep `Rate` × `Lifetime` under about 50 live particles per emitter.

### Script the playback

- Keep timing data on the instances as attributes (`EmitCount`, `EmitDelay`, `EmitDuration`), so one generic player can run any effect. One tutorial loops over the emitters and emits each by its `EmitCount` attribute; another reuses `Rate` as the per-shot count with `emitter:Emit(emitter.Rate)`.
- Split an effect into a burst model, emitted once, and a linger model, enabled for a set time and then disabled. One enable loop covers `ParticleEmitter`, `Beam`, `Trail` and `PointLight`.
- Time a shot to an Animation Event marker (`GetMarkerReachedSignal`), not to input. Delay the impact emit (0.18 s after spawn in one tutorial) and the camera shake (0.7 s in another) so they land on contact.
- Spawn world effects at a marker `CFrame` and parent them to one effects folder for cleanup. Ground effects on a moving character go on a separate invisible part that follows the root with a fixed orientation, so rings stay flat.
- A crater is a ring of rocks placed at `360 / count` degree steps and tweened in over about 0.2 s. Thrown debris gets a short velocity kick (0.25 s in the tutorial, which used the deprecated `BodyVelocity`; use `ApplyImpulse` or `LinearVelocity` today), then falls under gravity.
- The [replication contract](#replicate-without-trusting-the-client) still applies: the server confirms the outcome, and clients play the effect.

### Design rules seen in the showcases

- Put the layering in the charge and keep the release simple. A short lull right before release makes the release hit harder.
- Make the hit point bigger than the muzzle and the beam.
- Pair bright layers with dark ones: black twins, dark-core starbursts, or non-emissive smoke after a bright burst.
- Give paired elements different silhouettes as well as different hues. A warm accent in a cool palette marks the big beats.
- Let the linger outlast the peak, and end on drifting sparkles or ground dressing rather than a cut.
- On a looping aura, animate the interior rather than the silhouette, and tie a floating element to the ground with a decal.

### Pacing and contrast patterns from channel showcases

The 2026-12-11 extension of the study covered four creator channels (plebarae, nyghtcorn, PidgeyDev, Smile_Dev), sampled frame by frame. Times are in each note's source video.

- **Telegraph, then payoff.** Show a readable wind-up the target can dodge: spikes and ground cracks for about 1.75 s before an eruption, floor rings 2–3 s before fire rises, red rings where projectiles will land, or a storm cloud held for several seconds before a big strike. Cut the telegraph layer on the release frame, so the change of state reads.
- **A beat of nothing before the burst.** Shrink the core to a dot, dim it for about 0.3 s, or drop the screen to near black one beat before release. Then overshoot: make the burst much larger than what remains after it.
- **Impact frames.** Hold one or two frames of a colour override at the peak: an inverted white field with a black subject, high-contrast black and white, or a black sky behind a white splash. Build them with `ColorCorrectionEffect` or a full-screen frame, and offer a reduced-flash setting.
- **Frame colour with neutral and dark layers.** Grey smoke, shockwave rings and ash in every effect of a kit; black, non-emissive shards around a glow; black smoke behind bright lightning; a black crescent trailing a bright slash.
- **Let colour mark the stages.** Colour over life on one slash (cool on release, hot at the peak, black at the end) reads as burning out. Swap the palette between charge and payoff, or between transformation stages. A monochrome base with colour only in prismatic fringes reads as premium; in a single-hue kit, give each move its own shape (cone, ring, pentagram, star).
- **Light the floor.** A coloured `PointLight` under an orb tints the ground and carries the colour story at a distance. Ripple rings and ground sigils anchor columns, geysers and bursts.
- **Let the camera help.** Close-ups and low angles make blocky rigs read large. A long close-up build can cut to a short wide release.
- **Leave aftermath.** Displaced floor tiles in a crater, ember craters that burn for seconds, or lifted ground slabs.

### Colour and value rules

- A gradient beats a flat colour. Start a focal burst at white and fall to the saturated hue along a curve, not a linear ramp. Pick a small palette of shades before building.
- Check the effect in grayscale. The brightest whites belong on the most important part; if everything is equally bright, nothing reads.
- Judge in the game's real lighting, since a dark baseplate flatters everything. Avoid washed-out colours and fully saturated 255-channel colours.
- Constrain randomness: bolts or shards that fly off in any direction look like mistakes.
- Pick one style and stay with it. Cartoony is chunky and snappy; stylized follows real timing with anticipation and follow-through; realistic is driven by physics and can turn muddy.

### More texture and mesh pipelines

- **Shockwave in After Effects.** A thin masked solid, then Turbulent Displace (evolution driven by time), then three Wave Warps at falling scale (heights 160, -76, 30; widths 32, 10, 3), Directional Blur, and Polar Coordinates (Rect to Polar), with a copy rotated -180°. Key the mask path over 16 frames and export as a 4×4 flipbook.
- **Flipbook export.** Render a PNG sequence with alpha, pack it into a square grid (4×4 for 16 frames), upload it, set `Texture` and the matching `FlipbookLayout`. Fade the last frames inside the texture itself. A new place must be published before an image can be uploaded.
- **Blender slash and tornado meshes.** A subdivided ring (or an extruded funnel) gets a vertex group, Vertex Weight Edit with a Clouds-texture falloff, a Mask modifier and Simple Deform Twist. Apply on a backup copy, trim to a crescent, and layer copies; for a tornado, join the layers and twist the whole stack once more. Export each layer as its own `MeshPart` so it can take its own colour, transparency and spin speed. Blender's Bloom does not carry over.
- **Lightning in Blender.** A thin subdivided strip displaced by Clouds noise at two or three scales, with the noise driven by an animated Empty and both ends pinned by a weight gradient. Roblox cannot import the modifier animation, so bake it to a flipbook, or rebuild the idea at runtime with random offsets on `Beam` attachments that shrink toward the ends.

### Small techniques worth reusing

- **Star flash.** Two thin shard meshes crossed at 90°, tweened over about 0.1 s from a wide sliver to a long needle. The tutorial adds a `Highlight` with `DepthMode` `AlwaysOnTop` and a negative `FillTransparency`, so the shards draw as a flat colour over everything. Rendered highlights are limited per client; reuse one rather than creating one per hit.
- **Surface-hugging trail.** Step from the caster toward the target and raycast down onto the surface at each step, then move a `Trail` and a spark emitter along those points, so the line climbs walls and ramps.
- **Bezier projectile.** Fly the head along a quadratic Bezier whose control point has a random sideways offset, with a long `Trail` body behind a small head.
- **Curved trail rig in Moon Animator.** Weld the trail part to a root part and key only the root's rotation, so the trail sweeps a clean arc.
- **Skill to tool.** Changing a key-press skill into a `Tool` changes only the client trigger (`Tool.Activated`, or keys accepted only while equipped and while no other move is active). Keep the same remote, and keep hit detection and damage on the server; the tutorial's client-side checks are not a security boundary. For new input code, prefer the Input Action System to `UserInputService.InputBegan`.
- **Two-layer fireball.** A flame emitter with `Speed` 0 and a black, non-emissive smoke emitter, with a higher `ZOffset` on the flame so it draws in front.

## Replicate without trusting the client

The tutorial's rule: the server decides whether something happens (validation, cooldowns, damage) and each client decides how it looks. An effect created by one client's `LocalScript` is visible only to that client, so the server must relay the event to the others.

1. The acting client plays the effect on its own character at once, from the animation event, so it feels responsive.
2. The client fires a `RemoteEvent` with the minimum needed, such as the aim position.
3. The server validates the request, then fires the event to every other player within a radius, passing the source player and the validated data.
4. Each receiving client builds its own copy of the effect from the templates.

The tutorial's server script checks only that the position is a `Vector3` and leaves cooldowns as a placeholder. Before shipping, add the checks a gameplay remote needs:

- Rate-limit each player. The reference [RateLimiter](../../../../roblox/src/shared/RateLimiter.luau) and [RemoteGuard](../../../../roblox/src/server/RemoteGuard.luau) modules show the pattern.
- Confirm the character exists and is alive, and that the player is allowed to use the ability in the current state.
- Reject non-finite positions and clamp the aim point to the ability's real range from the character.
- Keep damage and hit detection on the server. The relayed event is presentation only.
- Skip the source player when relaying, since that client already played the effect.

```lua
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Validate = require(ReplicatedStorage.Shared.Validate)

local blastEvent = ReplicatedStorage.Remotes.Blast
local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 0.5 })
local RELAY_RADIUS = 100
local MAX_RANGE = 150
local isPosition = Validate.vector3()

blastEvent.OnServerEvent:Connect(function(player: Player, target: unknown)
	if not isPosition(target) then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not limiter:consume(player) then
		return
	end
	local origin = (root :: BasePart).Position
	local offset = (target :: Vector3) - origin
	local aim = if offset.Magnitude > MAX_RANGE then origin + offset.Unit * MAX_RANGE else target :: Vector3
	for _, other in Players:GetPlayers() do
		local otherRoot = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if otherRoot and ((otherRoot :: BasePart).Position - origin).Magnitude <= RELAY_RADIUS then
			blastEvent:FireClient(other, player, aim)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	limiter:remove(player)
end)
```

The example assumes the reference `RateLimiter` and `Validate` modules are in `ReplicatedStorage.Shared`. The radius and range are example values; derive them from the ability and camera distance.

For persistent states such as a transformation, the server stores the current state and notifies other players only when it changes. Players who join or stream in later need the current state too, so send it when a character appears rather than relying on the original event.

## Play and clean up on the client

Write three small helpers and reuse them for every effect:

- **Emit all.** Loop over a container's descendants. Call `Emit` on emitters with an `EmitCount` attribute and play their sounds.
- **Place and clean up.** Clone the world template, set its `CFrame` before parenting it, emit, then remove it with `Debris:AddItem` after the longest particle lifetime.
- **Set state.** For `Loop` emitters, set `Enabled` to match the state. For one-off effects, call `Emit(count)` on burst layers and leave their `Rate` at 0; enable an emitter only for a layer that must stream for a set time, and disable it with `task.delay`. The tutorial enables and disables its `Explosion` emitters instead, which ties the particle count to frame timing and leaks particles if the delay is cancelled.

Copy character effects from the template once per character and skip parts that already have them. Disconnect per-frame connections, such as turning the character toward the aim point, when the animation ends, and set the stored connection back to `nil`.

Trigger effects from animation events (markers) so the visual lands on the right frame. If the timing looks wrong, move the event a few frames in the animation editor and overwrite the saved animation, so the asset ID stays the same.

## Build from a typed recipe

[`VFXKit`](../../../../roblox/src/shared/VFXKit.luau) is the reference module for one-off effects. A recipe is data: a name, a length tier and a list of layers, each with one of the eight [roles](#build-in-layers), a start time `at` in seconds and the properties of one instance. Its exported types (`VFXKit.Recipe`, `EmitterLayer`, `BeamLayer`, `LightLayer`, `EmitterProps`, `BeamProps`, `LightProps`) list every field an agent may set, with Roblox datatypes as values.

```luau
local VFXKit = require(ReplicatedStorage.Shared.VFXKit)

local impact: VFXKit.Recipe = {
	name = "PunchImpact",
	tier = "Basic",
	layers = {
		{ kind = "Light", name = "Flash", role = "Light", at = 0, duration = 0.06,
			props = { Brightness = 4, Range = 12, Color = Color3.fromRGB(255, 230, 180) } },
		{ kind = "Emitter", name = "Core", role = "Core", at = 0, mode = "Burst", count = 1,
			props = { Lifetime = NumberRange.new(0.1), Size = NumberSequence.new(3, 0), LightEmission = 1, ZOffset = 2 } },
		{ kind = "Emitter", name = "Sparks", role = "Debris", at = 0.02, mode = "Burst", count = 12,
			props = { Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(30, 45), Drag = 6,
				SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel } },
		{ kind = "Emitter", name = "Dust", role = "Contact", at = 0.05, mode = "Stream", duration = 0.15,
			props = { Rate = 60, Lifetime = NumberRange.new(0.3, 0.5), Shape = Enum.ParticleEmitterShape.Disc } },
	},
}
local handle = VFXKit.play(impact, hitCFrame, workspace.Effects, { reducedFlash = prefersReducedFlash })
```

- **Burst or Stream.** A `Burst` layer plays with `Emit(count)` and its `Rate` is forced to 0. A `Stream` layer needs `Rate` and a `duration`; it is enabled at `at` and disabled after `duration`. `Light` and `Beam` layers turn on at full strength and cut after `duration`, the "full then cut" timing from the layer table.
- **`VFXKit.validate`** reports every problem: missing or duplicate names, an unknown role or tier, a burst with no count or a non-zero `Rate`, a stream with no rate or duration, a layer that is invisible for its whole life (`Transparency` all 1 or `Size` all 0), `LightEmission` or `LightInfluence` outside 0–1, a missing `Lifetime` (the engine default is 5–10 s), a beam without both ends, a recipe longer than its tier (Basic 0.8 s, Skill 2 s, BigSkill 4 s, Ultimate 15 s, counting particle lifetimes) and more particles than `maxParticles` (400 by default).
- **`VFXKit.play`** builds the instances on an invisible anchored part, removes it with `Debris` after the last particle dies, skips `Light` layers when `reducedFlash` is set, and returns a handle whose `cancel()` stops pending layers and removes everything. Call it on each client from the relayed event; it creates presentation only.
- Checked in Studio on 2026-12-04: every typed property applies to a real `ParticleEmitter`, bursts stay at `Rate` 0, lights and streams switch on and off on schedule, and the effect removes itself. A fresh `ParticleEmitter` starts enabled with `Rate` 20, `Lifetime` 5–10 and `LightEmission` 0; `FlipbookBlendFrames` exists.
- To rebuild or remix an existing effect instead of writing a recipe, capture it with `VFXSpec`; see the [VFX template library](vfx-template-library.md).

## Build in layers

An effect made of one emitter reads as a flat picture. Build it from separate layers, each with one job, and give each its own emitter, beam or mesh so it can be timed and tuned alone. *Best AI method for VISUAL EFFECTS* builds its explosion from eight named layers (smoke, outer fire, inner fire, dome, tongues, black ink, specks and flash); the list below generalizes them.

| # | Layer | Job | Roblox build | Missing layer looks like |
| --- | --- | --- | --- | --- |
| 1 | **Peak or core** | The hottest, brightest point the eye lands on | Small `ParticleEmitter` or sphere mesh, white or pale yellow, `LightEmission` 1, highest `ZOffset` | A muddy middle with no focal point |
| 2 | **Form or body** | The main shape and silhouette | Larger emitter, dome or crescent mesh in the ability's hue | Sparks with no readable shape |
| 3 | **Dark twin or backdrop** | Contrast behind the bright layers | A slightly larger copy of the body in a dark tone, `LightEmission` 0, lower `ZOffset` | Washes out on bright maps and skies |
| 4 | **Motion or direction** | Shows where the energy goes | Tongues, streaks or `Beam`s with `Orientation` along velocity, `Trail`s | A static blob that could be pointing anywhere |
| 5 | **Contact with the world** | Ties the effect to the ground or target | Shock ring or scorch decal placed by raycast, dust from a `Disc` emitter at the floor, cracked or frozen surface | Floats above the map |
| 6 | **Debris and small details** | Scale and texture | Specks, sparks, rocks, leaves; small, fast, with `Drag` | Feels smooth and toy-like |
| 7 | **Tail that dissipates** | A clean exit | Smoke or embers that cool from the hue toward near black, break up at the edges and fade | Cuts off abruptly, or lingers as clutter |
| 8 | **Light** | Lights the scene around the effect | `PointLight` or `ColorCorrectionEffect` at full strength on the first frame, then cut, not faded | The effect looks pasted on |

**Timing.** Layers do not start together. Light and core arrive on frame one and leave first. Body and motion carry the middle. Contact lands with the hit. Debris and tail finish last. Let a layer's light cut sharply while its smoke fades slowly; the video's comparison labels a fade-in-and-out light "weak" and a full-then-cut light "hits hard".

**Color.** Use three flat tones per layer, lit from one side: a white or yellow core, the ability's hue in the middle, and a darker edge that cools toward black over the lifetime. Break the outer edge up with lumpy, hole-eaten textures so it dissolves like cloud instead of shrinking as a disc.

**Keep it alive.** A large shape that only scales looks like a sticker. Swap its texture or shape every few frames, or redraw its edge every frame, so it flickers instead of bouncing. Surround a big effect with sub-effects (rings, dust, wind lines, sparks) so it reads as three-dimensional from any angle.

**Check before calling it finished.** Play the effect at full speed against the real map and confirm each of the eight layers is present or left out on purpose. Then pause on the brightest frame and confirm the character or target is still readable.

## Recipes by effect family

Each recipe lists the layers seen in the sampled frames and how to build them. Colors are examples; take the palette from the game's art direction.

### Impact sparks

Seen in *Hit Effects* and *Molten Slashes*. A short radial burst of thin, bright shards, about half a second long, in two color variants for two damage types.

- `Emit` 10 to 20 particles from an attachment at the contact point, `Orientation = VelocityParallel`, positive `Squash`, high speed, high `Drag`, lifetime around 0.2 to 0.4 s.
- Add a small additive flash with one large particle lasting a few frames, and a `PointLight` flash.
- Play it only on confirmed contact, not on swing.

### Slashes and crescents

Seen in *Molten Slashes*, *Frigid Rush*, *Claw Slash*, *Hinokami V2* and *How to Make Slash VFX*.

- A crescent mesh with a gradient or scrolling texture, rotated to the swing plane, tweened from small to large while it fades. Check the shape from the game camera; a crescent seen edge-on disappears.
- A `Trail` on the weapon for the swing path.
- Embers or frost particles shed along the arc.
- For claw attacks, three thin `Beam` or mesh scratch lines in a fan, appearing together.
- *Hinokami V2* fills the screen with a white, outlined still on the final hit, a manga-style impact frame. Gate it behind the reduced-flash setting.

#### Beam slash, step by step

From *How to Make Slash VFX* (Twist VFX), a wind slash built from layered particles and curved beams, timed to a sword swing.

1. **Particle body.** In one attachment, stack three to six `ParticleEmitter`s with `Orientation` set to `VelocityPerpendicular`. Use `Lifetime` about 0.3, `Speed` 0.01 (at 0 the perpendicular particles disappear) and `LightInfluence` 0. Give each layer a different slash texture: a dark base, a brighter mid layer and a few small, nearly opaque highlights. Separate layers with tiny `ZOffset` steps such as 0.01; large offsets are only needed to draw over a character or the ground. With a short lifetime, `RotSpeed` must be well above 360 for the texture to turn visibly. Set `EmissionDirection` so the texture sweeps the right way (the property is not `EmitDirection`; the wrong name throws and aborts the whole builder script), and add a `Transparency` key that holds at 0 before fading, so the layer does not start fading at once. Store each emitter's count in an `EmitCount` attribute.
2. **Beam ring.** Put two attachments on opposite sides of the swing, then add a `Beam` between them. For a half circle, set `CurveSize0` and `CurveSize1` to about two-thirds of the distance between the attachments, with opposite signs when both attachments face the same way, then turn the attachments 90° so the curve stands out. Turn on `FaceCamera` so the ring reads from above. Raise `Segments` only on curved beams. Add several beams around the arc: thinner ones further from the main slash, a dark copy behind the bright one, and jagged textures with their ends cut off by `Transparency` keys. Store each beam's starting `Width0` and `Width1` as attributes. Keep all beam attachments on one invisible, anchored pivot part so the script can rotate the whole ring.
3. **Specks.** Add three to five small invisible parts along the arc. Emit star or dot particles from their back face, with `LockedToPart` on and a little `Acceleration` to curve them. Two quick brightness bumps in the `Transparency` sequence make them sparkle.
4. **Ground.** On the floor below, emit wind streaks with `LightEmission` 1, a `SpreadAngle` of about 25 and opposite rotations, plus one flat shockwave that grows on a linear size curve. Add faint smoke from a `Disc` shape. Neon wind meshes that grow and fade add a stylized ring; neon needs a high end transparency to vanish.
5. **Flash.** Tween a `Highlight` on the attacker from invisible to about 0.6 fill transparency and back, using a `Circular` easing style with `reverses` set to true. Add a very short impact particle (lifetime about 0.05) that grows while fading, and a second one that shrinks. If you can make out the flash's shape, it lasts too long.
6. **Debris.** Emit tiny rocks or single leaves from a cylinder's side (a ring), with speed about 100, `Drag` about 7 and slight negative `Acceleration` so they burst out and settle. Use fewer pieces than you expect.
7. **Weapon wind.** During the wind-up, grow beams along the blade from width 0 to their stored size in a quarter of a second, then turn them off when the slash covers the blade.

Trigger the play on the first frame or two of the swing, from an animation marker. Then sweep the ring:

```luau
--!strict
local TweenService = game:GetService("TweenService")

local WIDTH_SCALE = 1.25
local SWEEP_DEGREES = 175

local function playBeamSlash(pivot: BasePart, duration: number)
	local sweep = TweenInfo.new(duration, Enum.EasingStyle.Linear)
	for _, beam in pivot:GetDescendants() do
		if beam:IsA("Beam") then
			beam.Width0 = (beam:GetAttribute("Width0") :: number) * WIDTH_SCALE
			beam.Width1 = (beam:GetAttribute("Width1") :: number) * WIDTH_SCALE
			TweenService:Create(beam, sweep, { Width0 = 0, Width1 = 0 }):Play()
		end
	end
	TweenService:Create(pivot, sweep, {
		CFrame = pivot.CFrame * CFrame.Angles(0, math.rad(SWEEP_DEGREES), 0),
	}):Play()
end
```

The beams start wider than their stored size because they shrink from the first frame. A `CFrame` tween takes the shortest rotation, so a 180° target can turn the wrong way; stop just short, and chain a second tween for a longer sweep. The rotation must finish before the widths reach 0, or the end of the sweep is invisible. Call this on a fresh clone of the template each time, emit the particles with the shared emit-all helper, and remove the clone after the longest lifetime.

**Studio cautions from the tutorial.** Rotating a group of perpendicular-facing emitters by 180° can leave some of them flipped the wrong way; check each layer after a flip. Beams render badly where a curve overlaps itself, which is acceptable only because a slash plays in a fraction of a second. Scale the finished model as a whole, then shrink the ground layer back if it grows too large. Each extra beam costs frame time, so cut layers that are not visible at full speed.

The creator's own workflow relies on the ZonitoVisuals texture library and the VFX Suite emit and retime panels. Retiming an effect to half speed while tuning it, then restoring it, makes short layers readable. Rodex can build the same instance tree with code through Studio's MCP connection, but use textures the project owns or has permission to use.

### Explosions

Seen in *Megumin Explosion*, *Mesh Explosion*, *Molten Slashes* and *Best AI method for VISUAL EFFECTS*.

A worked example of the eight layers:

1. **Peak:** a white-hot dome or flash sprite at the center, full brightness on frame one.
2. **Body:** inner fire in yellow and outer fire in orange-red, expanding fast then slowing.
3. **Dark twin:** black ink behind the fire, slightly larger, so the blast reads on any sky.
4. **Motion:** tongues and starburst streaks thrown outward along their velocity.
5. **Contact:** a shock ring and scorch decal on the ground, with dust from a disc emitter.
6. **Debris:** specks, embers and small rocks with drag.
7. **Tail:** smoke that cools from orange to near black and breaks apart.
8. **Light:** a short whiteout through `ColorCorrectionEffect` brightness or a `PointLight`, cut rather than faded. Gate full-screen flashes behind the reduced-flash setting.

Add anticipation for big attacks: a small charge of sparks or an expanding ring, so players see it coming. *Megumin Explosion* adds stacked flat magic-circle rings above the target and a beam from the sky before the blast.

### Lightning and electric

Seen in *Thunder Dragon*, *Lightning Strike* (ZeroFX), *Thunderclap and Flash*.

- Jagged bolts made from short `Beam` segments with random offsets, replaced every few frames, or from flipbook bolt textures on particles.
- A vertical pillar from the sky with a bright sphere and electric decal at the base.
- Ground shockwave rings and cracked-rock debris parts.
- A dust trail along a dash path, made with low `LightEmission` smoke spawned along the route.
- Electric effects read best on dark or stormy scenes. *Thunder Dragon* uses a near-black environment so the purple bolts dominate.

#### Electrical strike starter

A melee strike with arcs, built as five layers with one job each. Evidence labels: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` a proposed starting value, tune it in Studio.

| Layer | Build | Starting value |
| --- | --- | --- |
| Anticipation | Sparse `ParticleEmitter` on the acting limb, short-lived, never covering the pose | Cancel on server denial |
| Direction | One `Beam` from the hand attachment to an endpoint attachment, `FaceCamera` on, narrow `Width0`/`Width1`, muted color | One main beam plus two short branches, 0.2 s from the server outcome time (Unverified) |
| Movement | `Trail` between two attachments across the limb, enabled only for the authored swing | `Lifetime` 0.12 with a simple fade (Unverified) |
| Confirmed contact | Disabled spark emitter fired with `Emit` at a server-chosen presentation point | `Emit(6)`, particle lifetime 0.15–0.3 s, fading at the end (Unverified) |
| Aftermath | Separate short emitter for small sparks and dust | Bounded count |

Block gets its own smaller cue; miss and rejection show no hit burst. Branches use their own endpoints; curve them with `CurveSize0`, `CurveSize1` and attachment orientation, or chain short beams for a jagged route. On late confirmation show only the remaining lifetime and skip a fully expired branch instead of restarting it.

Beam and trail pitfalls:

- **Carrier part.** Put the endpoint attachment on an invisible, anchored carrier with `CanCollide`, `CanTouch` and `CanQuery` all `false`, parented to an effect-owned container. Never move the real target to line up a beam.
- **Segments.** Each segment shows one transition, so a `Color` or `Transparency` sequence with n keypoints needs at least n−1 `Segments` to display correctly (Docs). Do not raise segments beyond that without a curve to resolve.
- **Transparency runs along the beam**, from attachment 0 to attachment 1, not over time (Docs). Tween or replace the sequence for a time fade. `Trail` and particle transparency vary over lifetime instead.
- **Missing texture.** An unset, invalid or not-yet-loaded `Texture` draws the beam as a solid line (Docs). Never let the texture alone carry gameplay meaning; test the unloaded state.
- **Cleanup.** On normal completion disable emission and let trail and particle tails expire before removing the carrier. On a hard cancel only, disable and call `Trail:Clear()` or `ParticleEmitter:Clear()`, which remove existing segments or particles at once (Docs), and only on instances owned by the cancelled action.
- **Reduced effects.** Keep one non-flashing directional cue and the confirmed-result accent; drop branches, full-screen flashes and shake.

Server validation decides the hit. A client endpoint, marker or beam end never grants damage. If the endpoint streams out or the target moves through a wall, use an explicit fallback position or skip the line.

### Ground cracks

A stomp or slam mark from a single slow particle, from a Studio tutorial (Unverified for all values):

1. Put an invisible, anchored, non-colliding carrier and an attachment at the impact point, with a `ParticleEmitter` under the attachment and an original transparent crack texture.
2. Set `Orientation` to `VelocityPerpendicular` so the flat image faces along its travel direction. Give it a tiny nonzero `Speed` (the tutorial went from 0.01 to 0.001) along the surface normal so it stays at the emission point.
3. Tune `Size` (about 3 in the tutorial) against the real camera, a `Lifetime` near 0.4 and a `Transparency` sequence that fades at the end, optionally fading in.
4. Keep `Enabled` off and fire one particle with `Emit(1)` from the accepted impact event.
5. Duplicate the emitter with a larger size or a different color for a second layer; add dust from a `Disc` emitter or a short shock ring only if the mark reads alone.

Placement caveats: raycast down for the hit position and normal and orient the carrier to the normal. `VelocityPerpendicular` follows the particle's direction, not the terrain, so check level ground, slopes, walls and moving platforms. Client raycasts miss geometry that has not streamed in; fall back or skip the mark. A particle image does not make a hole or physical debris, and cosmetic placement never decides gameplay. Keep the carrier alive until the particle finishes.

Sources: [Beam](https://create.roblox.com/docs/reference/engine/classes/Beam), [Trail](https://create.roblox.com/docs/reference/engine/classes/Trail), [ParticleEmitter](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter), [Particle emitters guide](https://create.roblox.com/docs/effects/particle-emitters), [Roblox VFX Ground Cracks Tutorial](https://www.youtube.com/watch?v=umopkB9uAuA&t=24s) (look at 01:05–02:35 for the emitter property panel).

### Beams and energy orbs

Seen in *Hollow Purple*, *Nebula Beam*, the tutorial's laser blast.

- A core orb: a bright additive particle or neon sphere with a transparent outer shell sphere for distortion.
- Crackling arcs around the orb.
- The beam itself: a `Beam` between the hand attachment and the impact part, or a moving projectile with a long smoke trail.
- *Hollow Purple* merges a red and a blue orb into a purple one, telling the ability's story through color.
- Impact: sparks, a flash, and debris chunks thrown outward.

### Auras and transformations

Seen in *Body Auras*, *Transformation Aura*, the tutorial's transformation.

- Flame particles parented directly to each body part with `LockedToPart` enabled, so the fire hugs the silhouette as the character moves.
- A changed color reads as a new power level; *Body Auras* swaps orange for violet on the same structure.
- Transformation moment: darken the scene with `Lighting` or `ColorCorrectionEffect`, flash the character to a solid color with a `Highlight`, fire a pillar to the sky, then leave ground debris and dust.
- Small accents on specific parts, such as eye glows, sell the change at close range.
- Split emitters into `Explosion` layers for the transformation moment and `Loop` layers for the lasting aura.

### Ice and crystal eruptions

Seen in *Ice Eruption*, *Frigid Rush*, *Dimension Door*.

- A thin light pillar on the target first, as a telegraph.
- Clusters of crystal meshes that scale up out of the ground with a quick overshoot, then shatter or fade.
- Cold mist and frost particles with low `LightEmission`, and a frost decal on the ground.

### Portals, vortices and blackholes

Seen in *Blackhole*, *Dimension Door*.

- Stacked flat discs or rings with spiral textures, each rotating at a different speed.
- Streak particles flowing inward, using `ShapeInOut = Inward` on a sphere or a negative speed.
- Debris pulled toward the centre.
- The *Blackhole* creator notes the effect hurt their frame rate. Measure particle counts and frame time on a low-end device before keeping one this dense.

### Holographic interfaces

Seen in *Futuristic Interface*.

- 3D panels built from `SurfaceGui` on thin parts or textured planes, glowing cyan, assembled around the character.
- Rotating ring circles and a glowing ground plate.
- Panels appear and close with quick scale tweens. This is a world effect; screen HUD layout belongs to the UI skill.

## Beat timing

Starting numbers for the beats of a hit or skill, from SyphoDev's measured corpus of anime-style effects (2026-12-04 review). Tune them in the real camera.

| Beat | Starting value |
| --- | --- |
| Effect length by tier | Basic hit 0.3–0.8 s, skill 0.8–2 s, big skill 2–4 s, ultimate 4–15 s |
| Slash | Wind-up 0.12–0.3 s, release 1–2 frames, sustain 0.2–0.3 s, residue 0.3–0.8 s |
| Anime charge | 0.4–1.0 s, released in 1–3 frames |
| Flash | `ColorCorrectionEffect` or light at full for 1–2 frames, then cut |
| Held whiteout | Brightness about 0.9 with a tint, held 0.3–1.6 s, only on ultimates |
| Dark beat before a payoff | Brightness −0.4 to −0.8 for 2–20 frames |
| Suck-in before release | Shrink 15–30% over 0.06–0.1 s, accelerating |
| Shock ring | Born at about 43% of its final radius, full size in 0.2 s, decelerating |
| Freeze on impact | 0.2–0.5 s on a heavy hit; keep gameplay combos moving |
| Point light per impact | One pulse of about 0.3 s, Brightness at most about 4 |

Give layers at least three different lifetimes, avoid more than three full-screen flashes per second, and keep a reduced-flash setting.

## Freeze a phase for review

To compare stills of a particle effect, emit, wait the exact age you want to see, then set `TimeScale = 0` on every emitter in it. The particles hold that phase for captures, and setting `TimeScale` back to 1 resumes them. This makes repeated captures of the same moment comparable.

## Composition and readability

- Pick a dominant hue for each ability and support it with white cores. Several showcases switch to a dark environment to make glowing effects pop; in a real game, test against the actual map and time of day.
- Keep the character readable. Effects that swallow the actor fail the [review checks](animation-vfx-and-cinematics.md#inspection-completion-and-handoff).
- An impact insert (a held graphic frame at contact) works as a two-tone silhouette of the real contact pose with a few directional strokes. Tie it to the confirmed outcome and a stated audience; it is not a global time stop. Check it with color, text and shake removed, and give reduced-flash players a non-flashing alternative (Unverified). [Impact Frames Showcase](https://www.youtube.com/watch?v=_n-Jv9EnRis&t=10s) shows the style at 00:10–00:25; do not trace its art.
- Heavy hits hide targets easily. A stack of 14 star particles at `Brightness` 10 plus large sparks hid the target for about 0.3 s; scaling stars to 0.7x size at `Brightness` 4, sparks to 0.65x at `Brightness` 3 and the flash to 0.5x kept it readable (Field note, single-client Studio Play, 2026-12-02).
- Give each beat its own moment: anticipation, release, impact and aftermath. The best samples show a short calm frame before the payoff.
- Use camera shake, screen flashes and whiteouts sparingly. Several samples go fully white for a frame or more, so provide a reduced-flash and reduced-motion setting.

## Performance budget

- Set a budget for active emitters, particles, beams, lights and sounds per effect and per scene.
- Prefer `Emit` bursts with short lifetimes over emitters left enabled.
- Remove or pool clones and clear trails before reuse.
- Lower density on low quality levels while keeping the silhouette and contact cues. Drive it from measured frame time with `VFXKit.play` options `density` and `lights`; see [adaptive quality](../../../rodex-engineering/references/performance.md#adaptive-quality).
- Measure on a representative low-end device. A dense effect that runs well in Studio on a desktop is not evidence of shipping performance.
- Particle emission drops at low graphics quality. At `QualityLevel` Level01 several aura emitters were nearly invisible while a `Highlight` outline still read (Field note, 2026-12-03). Pair always-on identity particles with a part or `Highlight` layer and preview at the lowest and highest Editor Quality Level.
- A client displays at most 255 `Highlight` instances at once, and a disabled `Highlight` still takes a slot (Docs). Destroy highlights you no longer need instead of disabling them.
- `Debris` holds at most 1,000 items; past that it destroys the oldest at once, so treat `AddItem` lifetime as a maximum (Docs). Pool frequent bursts rather than queueing every clone.
- Check Toolbox textures before use. Several VFX decals are dark opaque pixels rather than white on alpha: they pass on additive particles (`LightEmission` 1) but show as black discs in an `ImageLabel` and cannot be tinted (Field note). Test on a decal wall first; a `PreloadAsync` failure did not predict whether an ID rendered.

Sources: [Highlight](https://create.roblox.com/docs/reference/engine/classes/Highlight), [Debris](https://create.roblox.com/docs/reference/engine/classes/Debris), [Particle emitters guide](https://create.roblox.com/docs/effects/particle-emitters).

## Source index

Showcases were viewed as 12 evenly spaced frames each. Tutorial and guide content comes from their captions plus frames of the code and Studio panels. 3 of the playlist's 79 videos were hidden as unavailable; 57 visible showcases were not sampled. The 2026-12-11 channel rows were sampled frame by frame at 0.1–2 fps over the key moments.

| Video | Creator | What it shows |
| --- | --- | --- |
| [The RIGHT Way to Use VFX in Roblox](https://www.youtube.com/watch?v=rn7CLHjaaKM) | Develuper | Replication contract, laser blast, attribute-driven transformation |
| [UNCUT ROBLOX VFX GUIDE: Emitter Shapes](https://www.youtube.com/watch?v=uGA102EUxn4) | Narasuna | Box, cylinder, disc and sphere emission; cones and rings |
| [VFX SHOWCASE: Thunder Dragon](https://www.youtube.com/watch?v=pXqH8vOZ8X8) | Bread | Dark-scene lightning, flash frame, cracked ground |
| [Megumin Explosion - VFX Showcase](https://www.youtube.com/watch?v=c_6YHwMt2cU) | Mr. Cool | Magic circles, sky beam, bloom flash |
| [Molten Slashes](https://www.youtube.com/watch?v=dUfAel5oOpA) | Hazaze | Crescent slash, starburst, impact flash |
| [Hinokami V2](https://www.youtube.com/watch?v=DMfHaLUduTI) | Tze | Flame trails, embers, impact frame |
| [Frigid Rush](https://www.youtube.com/watch?v=2fwT64lFtao) | Hazaze | Ice crescents, ground shockwave rings |
| [Lightning Strike](https://www.youtube.com/watch?v=XQuQ5MKeEp4) | ZeroFX | Sky pillar, base sphere, ground decal |
| [Roblox Thunderclap And Flash Showcase](https://www.youtube.com/watch?v=FwtFz8izFOI) | Ampro | Dash dust trail, lightning streaks |
| [VFX SHOWCASE: Hollow Purple](https://www.youtube.com/watch?v=w7pKlhHHiFU) | Bread | Orb merge, shell sphere, debris |
| [Nebula Beam](https://www.youtube.com/watch?v=OSYo546NdFo) | X Shiro | Streak particles, charge ring |
| [Body Auras](https://www.youtube.com/watch?v=AX0jPNl6f98) | Yuruzuu | Silhouette-hugging flames, color swap |
| [Roblox Transformation Aura VFX](https://www.youtube.com/watch?v=mRFfqlSZCog) | Kaisel | Scene darkening, highlight flash, pillar |
| [Hit Effects](https://www.youtube.com/watch?v=Cg3nb6KGyZw) | Yuruzuu | Radial shard bursts |
| [Mesh Explosion VFX Showcase](https://www.youtube.com/watch?v=Mz7po1XWDSU) | Vxse | Charge, whiteout, dome mesh |
| [Blackhole](https://www.youtube.com/watch?v=24AjlPQBaIE) | coffee | Ring stack, inward streaks, frame-rate cost |
| [Futuristic Interface VFX](https://www.youtube.com/watch?v=iWFhI9WQjr0) | coffee | Holographic panels and rings |
| [2023 VFX Anime Skills](https://www.youtube.com/watch?v=so4kW6K0ae4) | ShafiDev | Shield sphere, fire and slash bursts |
| ['ICE ERUPTION'](https://www.youtube.com/watch?v=nOloysSOoGY) | DonutLee1 | Telegraph pillar, crystal clusters |
| [dimension door vfx](https://www.youtube.com/watch?v=2e6DKFFZbVg) | coffee | Crystal spawn, spiral portal disc |
| [Claw Slash VFX](https://www.youtube.com/watch?v=IuAK5xNAGjY) | MilkCup-VFX | Scratch lines, red sparks |
| [How to Make Slash VFX](https://www.youtube.com/watch?v=zlKdwujvP2A) | Twist VFX | Layered slash particles, beam ring, ground wind, highlight flash, debris |
| [Best AI method for VISUAL EFFECTS](https://www.youtube.com/watch?v=DKJsMwCeQRM) | YorusDevs | Eight-layer explosion, flat anime shading, flipbook baking, black-and-white alpha, timing |
| [How to ACTUALLY Use VFX in Roblox](https://www.youtube.com/watch?v=TkNZETIu0CM) | Develuper | Animation-marker timing, template rig copy, `Emit(Rate)`, negative LightEmission |
| [Roblox VFX Forge: The ULTIMATE Beginner Guide](https://www.youtube.com/watch?v=mz9wyhawm_c) | Zorgraxion | Per-emitter delay and duration attributes, retime and resize, delayed shake, debris as data |
| [How to Learn Roblox Aura VFX in 1 Hour](https://www.youtube.com/watch?v=u2o-wHKDlpw) | Twist VFX | Every emitter property, steady glow, Speed 0.001, ground decals, spiral beams, Highlight glow |
| [2025 Roblox VFX Scripting Tutorial](https://www.youtube.com/watch?v=XXCGWREKpo0) | MoldySugar | Burst and linger models, `EmitCount` attribute, crater ring, debris kick, two-frame screen flash |
| [How to make Energy Beam VFX](https://www.youtube.com/watch?v=HJoVSZfK2Dw) | TerKungTH | Three-layer beam, black twin layers, flares, lifetime-versus-speed rule, Squash streaks |
| [How to make VFX in Roblox Studio, Part 2](https://www.youtube.com/watch?v=IjeAJ_bJ0Lg) and [Part 3](https://www.youtube.com/watch?v=H_FLYCtkOns) | VoiceLessDev34 | Particle-only slash, per-limb aura attachments |
| [HOW TO Make Anime Particles In Roblox Studio](https://www.youtube.com/watch?v=1_5dpzFk3L8) | BlenderBuilder | Property glossary, white textures for tinting |
| [HOW TO Make Anime Moves In Blender](https://www.youtube.com/watch?v=3_TB6R_FeDE) | BlenderBuilder | Noise-masked, twisted mesh shells |
| [After Effects: Slash VFX Tutorial](https://www.youtube.com/watch?v=WCWH8AnEvbI) and [Export Flipbooks to Roblox Studio](https://www.youtube.com/watch?v=bwtqA4fIrFA) | plebarae | Polar-coordinates crescent, black backing, 4×4 flipbook export |
| [Lotus](https://www.youtube.com/watch?v=0aWTYOV8VtA), [Cruel Sun Aura](https://www.youtube.com/watch?v=DhiDD7S14pw), [天藍 Slashes](https://www.youtube.com/watch?v=gFvjPyOB7bY), [Reversal Red and Lapse Blue](https://www.youtube.com/watch?v=-dysy9ksDbI) | plebarae | Finisher anticipation, hot-rim aura, dark-core starbursts, paired silhouettes |
| [Yuta's Pure Love in ROBLOX](https://www.youtube.com/watch?v=QPLbLAwXNx4) | Pidgey | Charge-heavy beam, lull before release, sparkle-cloud ending |
| [Roblox VFX: Chromatic Opus](https://www.youtube.com/watch?v=V-zNBHnx1kY) | plebarae | Monochrome base with prismatic fringes |
| [After Effects: Shockwave VFX Tutorial](https://www.youtube.com/watch?v=Fp2jW8lDyeQ) | plebarae | Turbulent Displace and Wave Warp shockwave flipbook |
| [VFX Academy: How to Make Roblox VFX](https://www.youtube.com/watch?v=UimSdBlsDzo), [Moon Animator for Roblox VFX](https://www.youtube.com/watch?v=2J5n4xqUf3s), [Style Guide](https://www.youtube.com/watch?v=YMttPJbT4Lo), [Principles of Color](https://www.youtube.com/watch?v=cB1SlvVyqNE), [Improvement Workshop](https://www.youtube.com/watch?v=dUGpbcebHCA) | plebarae | Appearance properties, root-rotation trail rig, style choice, gradients and grayscale value, critiques |
| [Purgatory Eruption](https://www.youtube.com/watch?v=ITSnWBLF_fI), [Stellar Blaze](https://www.youtube.com/watch?v=ySBK89c2BxE), [Crimson Body](https://www.youtube.com/watch?v=zAImMP6iO4E), [Celestial Rain](https://www.youtube.com/watch?v=rLwXdIO5Yro), [Flame Pillar](https://www.youtube.com/watch?v=yvr5RPgiRGg), [Light Moveset](https://www.youtube.com/watch?v=5NqNGoV3a30) | nyghtcorn | Telegraphs, suck-in before a burst, palette acts, floor tint, mesh-core pillar, shape per move |
| [Comet Slash](https://www.youtube.com/watch?v=VJqi1GW3JXY), [Atomic Explosion](https://www.youtube.com/watch?v=1_0IiQ67uak), [Excalibur Morgan](https://www.youtube.com/watch?v=QTtSiu-RsNM), [Hollow Purple](https://www.youtube.com/watch?v=nyhwsHF5F8I), [RNG Aura](https://www.youtube.com/watch?v=cAFvbnOFpJA) | Pidgey | Colour over life, inverted impact frame, long build and short release, floor lights, black smoke behind lightning |
| [How to make star flash](https://www.youtube.com/watch?v=2QEKAKVnne4), [Skill script to tool version](https://www.youtube.com/watch?v=RuOwtf4z5q0), [Simple Ground Trail](https://www.youtube.com/watch?v=AZdDHw6XxUI), [Dragon Bezier](https://www.youtube.com/watch?v=mW4UAzbmglU) | Smile_Dev | Crossed-shard flash, tool triggers, surface-hugging trail, Bezier projectile |
| [VFX Pack 1](https://www.youtube.com/watch?v=Y_oU_Aa8ySI), [Pack 2](https://www.youtube.com/watch?v=c6qdrIIL2bQ), [Pack 3](https://www.youtube.com/watch?v=vw2VJnY1ZZY), [Fire](https://www.youtube.com/watch?v=6fs8ehZeok0), [Lightning](https://www.youtube.com/watch?v=WvIS-UEBV3A) and [Water](https://www.youtube.com/watch?v=7fqPMeEb-A0) movesets, [Cutscene showcase](https://www.youtube.com/watch?v=R6h2z5Yhf3E) | Smile_Dev | Landing rings, neutral smoke and ash, black shards, storm-cloud telegraph, impact-frame colour treatments |
| [Anime Sword Slash](https://www.youtube.com/watch?v=LObz5zCkcDQ), [Anime Tornado](https://www.youtube.com/watch?v=chOZWtuq-fY), [Anime Lightning Beam](https://www.youtube.com/watch?v=jb6kqizu01I), [Fireball VFX, Part 1](https://www.youtube.com/watch?v=KgiMcB_WWmA) | BlenderBuilder | Noise-masked slash and tornado meshes, pinned noise lightning, two-layer fireball |
| [SyphoDev Roblox skills](https://github.com/SyphoDev-yt/roblox-ai-skills) (repository, not a video) | SyphoDev | Beat and tier timings, LightEmission washout measurement, burst-versus-stream checks, phase-frozen capture |

These are links for study. Do not copy another creator's textures, meshes or scripts into a game without permission; the tutorial's scripts are offered for adaptation, and its description asks readers to adapt them to their own setup.
