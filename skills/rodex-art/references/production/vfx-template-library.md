# VFX template library

Rebuild, study and remix particle effects as data. [`VFXSpec`](../../../../roblox/src/shared/VFXSpec.luau) captures any effect tree in Studio as JSON and builds it back anywhere. [`vfx-templates/`](vfx-templates/catalog.md) holds 83 templates and a 55-part flipbook library captured from a creator VFX pack inspected in Studio on 2026-12-11, with every texture replaced by a named slot. Use this page to find a layer recipe, rebuild an effect with your own textures, or capture another pack the same way.

## Contents

| File | Use |
| --- | --- |
| [`vfx-templates/catalog.md`](vfx-templates/catalog.md) | Start here. One section per template, one line per emitter: texture slot, flipbook, rate, lifetime, size range, speed, orientation, LightEmission (LE), brightness, ZOffset, colour. |
| `vfx-templates/index.json` | Group, slug, original name and file of each template. |
| `vfx-templates/templates/<group>/<slug>.json` | One `VFXSpec` node tree per effect. Groups: `vfx-pack` (4), `big` (5), `anime` (36), `heads` (6), `beams` (3), `auras` (5 R6 rigs), `loose` (24), and `flipbooks/flipbook-library.json`. |
| `vfx-templates/slots.json` | The 252 texture, mesh and sound slot names the templates use. |
| `vfx-templates/remix/eclipse-rift.json` | An original effect composed from pack layers (see [Remix](#remix-a-new-effect)). |
| [`scripts/vfx_template_catalog.py`](../../../../scripts/vfx_template_catalog.py) | Splits a pack export into these files. |

## Spec format

A node is `{ class, name, props?, children? }`. Only properties that differ from a fresh `Instance.new` of the class are stored, so a missing key means the engine default (a fresh `ParticleEmitter` has `Rate` 20 and `Lifetime` 5–10). Values:

| Form | Type |
| --- | --- |
| number, boolean, string | as is (numbers rounded to 3 decimals) |
| `{ "c3": [r, g, b] }` | Color3, 0–255 |
| `{ "v3": [x, y, z] }`, `{ "v2": [x, y] }` | Vector3, Vector2 |
| `{ "cf": [12 numbers] }` | CFrame components; a BasePart's CFrame is relative to the root |
| `{ "nr": [min, max] }` | NumberRange |
| `{ "ns": [[time, value, envelope], ...] }` | NumberSequence |
| `{ "cs": [[time, r, g, b], ...] }` | ColorSequence |
| `{ "e": "ParticleOrientation.VelocityPerpendicular" }` | Enum item |
| `{ "ref": [i, j, ...] }` | Instance reference: child indices from the root (Beam and Trail attachments, Weld and Motor6D parts) |
| `"asset:<slot>"` | Content id looked up in the build's asset map |

`VFXSpec.classes` lists the properties read for each class: ParticleEmitter, Beam, Trail, Attachment, Part, MeshPart, SpecialMesh, Decal, Texture, Weld, Motor6D, Snap, WeldConstraint, PointLight, SpotLight, SurfaceLight, Highlight, Sound, Model and Folder. Other classes keep their name and children only.

## Build a template

```luau
local HttpService = game:GetService("HttpService")
local VFXSpec = require(ReplicatedStorage.Shared.VFXSpec)

local spec: VFXSpec.Node = HttpService:JSONDecode(templateJson)
local fx = VFXSpec.build(spec, workspace.Effects, {
	at = hitCFrame,
	assets = {
		["anime/slash-01/slash1"] = "rbxassetid://<your slash sheet>",
	},
	enabled = false,
})
VFXSpec.emit(fx)
```

- `at` places the root part; every part CFrame in the spec is relative to it.
- `assets` maps slot names to content ids you own. An unmapped slot builds with an empty texture, so the layer is invisible until you supply one. Keep each slot's flipbook layout: a `Grid4x4` slot needs a 4×4 sheet.
- `enabled = false` builds the effect dormant for scripted bursts; leave it unset to keep each emitter's own `Enabled`.
- `VFXSpec.emit(root, count?)` calls `Emit` on every emitter with `count`, else the emitter's `EmitCount` attribute, else `max(1, round(Rate / 10))`.
- `VFXSpec.assets(spec)` lists the content ids a captured spec uses, for preloading or for an asset-rights check.
- From an agent with Studio access, paste the template JSON into `execute_luau` inside a `[==[ ... ]==]` long string. Plain `[[ ... ]]` breaks, because the JSON contains `]]`.
- `VFXSpec` builds instances only. Replication, timing and cleanup follow [VFX recipes](vfx-recipes.md#replicate-without-trusting-the-client): build on each client from a relayed event, never on the server for every hit.

(Measured) In Studio on 2026-12-11, `capture → build → capture` over the whole pack gave 0 differences across 941 instances with all 21 beams relinked, and three templates built from these files (a beam column, a projectile with a trail, a slash) gave 0 differences with their beams and trail linked.

## Capture another pack

1. Load `VFXSpec` in Studio and run `HttpService:JSONEncode(VFXSpec.capture(workspace.MyPack))`.
2. Get the JSON out of Studio. The Studio Assistant blocks HTTP to localhost unless it is allowlisted, so return it in chunks of about 90,000 characters from `execute_luau` (a single result was cut at about 100,000 characters in testing) and join them on disk.
3. Run `python3 -I scripts/vfx_template_catalog.py pack.json out/ --slots --asset-map private/assets.json`. Each Model child of the pack becomes a group and each of its children with an emitter, beam or trail becomes a template; loose emitters, flipbook parts and decal swatches are sorted separately. Templates are re-rooted to the origin and their references rewritten to point inside the file. `--slots` replaces content ids with slot names; `--asset-map` writes the slot-to-id map to a path you keep private. `--self-test` checks the CFrame and reference rewriting.
4. Respect the pack's licence. Publish slot-only output unless you own the textures.

## Patterns in the captured pack

(Measured) Counts over all 281 emitters, read from the capture.

- **Particles barely move.** 212 emitters (75%) have `Speed` 0 or at most 0.1. Shape comes from the texture, the size curve and spin. `Speed` 0.001 gives `VelocityPerpendicular` a direction without moving the particle.
- **Orientation follows the job.** `FacingCamera` 180, `VelocityPerpendicular` 81 (rings, portals, shockwaves and slashes flat to the emission axis, usually with `EmissionDirection` Front), `VelocityParallel` 19 (shards and streaks stretched along their flight).
- **Flipbooks are one-shot.** 131 emitters use a flipbook and 129 of those are `OneShot` (`Grid4x4` 106, `Grid8x8` 18, `Grid2x2` 5), so the sheet plays once over each particle's lifetime.
- **Additive light with dark partners.** `LightEmission` 1 on 122 emitters, 0 on 71. The purple explosion pairs bright layers with black twins (same texture, size and speed, black colour, `LightEmission` 0) so each burst keeps an outline on any background.
- **Negative LightEmission.** 45 emitters store a negative `LightEmission` (-5 on 33), mostly on slash, crack and smoke layers. The engine accepts and keeps these values; whether they darken the background was not measured (Unverified). `VFXKit.validate` rejects `LightEmission` outside 0–1, so use `VFXSpec` for these layers.
- **Short lives.** 108 emitters live at most 0.7 s and 35 at most 0.3 s. Only 28 live longer than 1.5 s, mostly smoke.
- **ZOffset sets layer order.** 111 emitters set it: positive values pull flashes and sparks forward, negative values push aura flames behind the body (-1 on limbs, -2 on head and torso).
- **LockedToPart on attached effects.** 133 emitters lock particles to the part, so rings, auras and charge cores follow a moving owner.
- **Spin.** `Rotation` ±360 on 128 emitters and ±1000 on 54; 25 spin faster than 300°/s.
- **Fades.** 117 of the 226 effect emitters (the flipbook library excluded) fade in from transparency 1 and out to 1. Size curves that start at 0 (62) are bursts that pop open.
- **Bloom.** `Brightness` 5 on 75 emitters and 10 on 21, paired with `LightEmission` 1.

## Archetypes

| Archetype | Template | Layer recipe |
| --- | --- | --- |
| Radial impact | `vfx-pack/f`, `vfx-pack/explosion` | flash (size 0→35, life 0.15, LE 1) + crescent flipbook flat to the axis + `VelocityParallel` shards (speed 30–250) + black twins + ground ring |
| Slash | `anime/slash-01`, `anime/fire-slash-01` | one `Grid4x4` OneShot slash sheet, life 0.2–0.3, `VelocityPerpendicular`, speed 0.001–0.01, `LockedToPart`, rate 50 |
| Portal or charge | `anime/portal-01`, `anime/charge-01` | black disc core + coloured outline (`RotSpeed` 1000) + shrinking inhale ring (size 5.5→2) |
| Shield break | `anime/shield-break-01` | shockwave flipbook (size 0→5.4) + two spec layers (rate 100–150, speed 10–15) |
| Aura | `auras/fire-aura-01` | one emitter per R6 limb, flipbook flame, size 1.1, LE 0.5, ZOffset -1 or -2, `LockedToPart` |
| Beam column | `beams/waterfall-01` | four stacked Beams between two attachments (`TextureSpeed` 1.5, widths 1.5–3.5) + cloud puffs at both ends |
| Projectile | `vfx-pack/projectile` | Trail between two attachments + two OneShot smoke flipbooks + two crossed sparks (`Rotation` 0 and 90, `Squash` -1) |
| Big explosion | `big/explosion-01` | three `Grid4x4` fire sheets at 30 fps + dark smoke (life 2–4) + 250/s specks at `Brightness` 500 |

## Remix a new effect

`vfx-templates/remix/eclipse-rift.json` is an effect the pack does not contain, built from its layers:

| Layer | Texture slot | Change from the source |
| --- | --- | --- |
| Core | `anime/charge-01/core1` | black, grows 3→4.5, `RotSpeed` 800 |
| Rim | `anime/portal-01/portaloutline` | magenta (255, 45, 85), size 5, spins the other way (-1000) |
| Inhale | `anime/portal-01/portalsuck` | gold to magenta, shrinks 10→4.5 |
| DarkSlashes | `anime/slashes-01/slashes1` | size 8, ZOffset -0.5, LE -5 |
| Embers + EmbersShadow | `anime/shield-break-01/specs` | magenta-to-gold sparks with a black twin |

To make the next one:

1. Pick an archetype and read its layers in the catalog.
2. Copy the template and change one axis at a time: colour, size curve, spin direction, lifetime, ZOffset order.
3. Swap texture slots between templates, keeping each slot's flipbook layout.
4. Add a black twin when the effect must read on bright and dark backgrounds.
5. Build it, run [`VFXKit`-style checks](vfx-recipes.md#build-from-a-typed-recipe) by eye (length, particle count, invisible layers), and judge it in Play mode.

## Capture pitfalls

- (Measured) In Edit mode, `screen_capture` shows particles at spawn age, so a layer whose `Transparency` curve starts at 1 is invisible in the still. For a still, flatten those curves temporarily; judge timing in Play mode.
- (Measured) Burst layers (`Rate` 0) and OneShot flipbooks need `Emit` shortly before a capture.
- (Measured) Emitters far from the live Studio camera did not render in a capture until the camera itself was moved near them; setting only the capture's camera position was not enough.
