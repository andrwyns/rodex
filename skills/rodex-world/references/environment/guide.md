# Environment baseline

Use this topic when a new map or area needs its sky, clouds, atmosphere and lighting style chosen before blockout review, or when you must judge what those choices cost. World sets a readable, measurable baseline; art then owns the mood. Room-level lights, ambient audio and effects belong to art's [environment pass](../../../rodex-art/references/polish/references/environment-pass.md).

Labels: (Docs) Creator Docs, verified 2026-12-13; (Unverified) technique or estimate not confirmed in Studio for this guide.

## Ownership

| Setting | World baseline | Art pass |
| --- | --- | --- |
| `Lighting.LightingStyle`, `PrioritizeLightingQuality`, `GlobalShadows` | Choose from the brief and device budget; record the reason | Reviews the look; asks world before changing because cost and readability move with it |
| `ClockTime`, `GeographicLatitude` | Pick a time that shows form and routes during blockout | Final time of day, day/night cycle feel |
| `Sky`, `Clouds`, `Workspace.GlobalWind` | Presence, skybox orientation toward landmarks, cloud cover, wind direction | Skybox art, cloud color and mood |
| `Atmosphere.Density`, `Offset` | Depth layering, horizon silhouette, softening distant edges | Fine tuning with color |
| `Atmosphere.Color`, `Haze`, `Glare`, `Decay`; `Ambient`, `OutdoorAmbient`, `ColorShift_*`, `Brightness`, `ExposureCompensation`, `Environment*Scale` | Leave neutral defaults | Owns |
| Post-processing (`BloomEffect`, `ColorCorrectionEffect`, `ColorGradingEffect`, `DepthOfFieldEffect`, `SunRaysEffect`, `BlurEffect`) | None; the world must read without them | Owns |
| `Light` instances, emissive props | Reserve mount points and power in the blueprint | Owns placement, color, shadows |
| Terrain water and grass appearance | Owns ([terrain](../terrain/guide.md)) | Reviews |

After the handoff, art is the single owner of shared global lighting. World changes to these properties then go through art, and every change records the old value so it can be restored.

## Lighting style

`Lighting.Technology` is deprecated, superseded by `LightingStyle` and `PrioritizeLightingQuality`; it is non-scriptable and only modifiable in Studio. Do not start new work from Future, ShadowMap or Voxel recipes. (Docs)

| Choice | Pick when | Watch |
| --- | --- | --- |
| `LightingStyle = Realistic` | Naturalistic scenes: horror, realistic shooters, exploration with strong light and shadow | `ShadowSoftness` applies only with Realistic. Dense shadow-casting lights cost the most. (Docs) |
| `LightingStyle = Soft` | Stylized, cartoon, simulator, obby, retro-Roblox looks | Flatter light; check that depth still reads from value contrast and atmosphere |
| `PrioritizeLightingQuality = true` | Lighting and shadows carry the art direction or gameplay (stealth, horror) | As quality drops, close-range shadows and shaders are kept and view distance scales down first. Soft with this on uses shadow maps rather than voxel lighting. (Docs) |
| `PrioritizeLightingQuality = false` | Long sightlines matter (open worlds, vehicles, snipers, landmarks) | View distance is kept and lighting quality scales down first. (Docs) |
| `GlobalShadows = false` | Rarely; a flat style that never needs indoor/outdoor separation | Without it, `OutdoorAmbient` does nothing and no shadows draw. (Docs) |

With `GlobalShadows` on, voxel lighting uses 4×4×4-stud lighting voxels, so objects need to be larger than that to show a realistic voxel shadow, and shadows are recalculated when parts move. (Docs)

## What lighting costs

| Cost | Evidence | Action |
| --- | --- | --- |
| Shadow casting | Many dense shadow-casting lights, or many small parts in shadow, cause performance issues. The engine degrades shadows with graphics quality, eventually disabling shadows altogether at quality levels below 4. (Docs) | Never let a route, hazard or objective read only through shadow. Turn off `Light.Shadows` where nothing needs a shadow, limit light range and angle, use fewer lights, disable lights out of range or per room. (Docs) |
| Small parts casting shadows | `BasePart.CastShadow` off on small or distant parts can improve performance but can cause shadow artifacts; Roblox recommends leaving it on in most situations. (Docs) | Turn it off only for measured hot spots and inspect the result. |
| Moving shadow casters | Shadows recalculate when parts move. (Docs) | Disable shadows on moving objects when possible. (Docs) |
| Where to look | MicroProfiler scopes `Perform/Scene/computeLightingPerform` (light grid and shadow updates), `LightGridCPU` (voxel light grid), `ShadowMapSystem` (shadow mapping), `Perform/Scene/RenderView` (rendering and post-processing). (Docs) | Capture the same camera path before and after each change on the low-end target. |

## Atmosphere, sky and clouds

- Fog properties are hidden when `Lighting` contains an `Atmosphere`. Use one system; Atmosphere is the current one. (Docs)
- `Atmosphere.Density` obscures objects and terrain and so also hides the skybox behind them. `Offset` raised gives a horizon silhouette; lowered, it blends distant objects into the sky for a seamless open world. A low offset can show the skybox through terrain, and a high one can leave distant objects too detailed. (Docs)
- `Haze` makes `Color` visible; `Glare` needs `Haze` above 0; `Decay` needs both. These are art's mood controls. (Docs)
- Use density and offset so the distance where the world thins out (streaming target radius, LOD meshes, map edge) sits inside haze rather than against a crisp sky. Check it at the player camera, not from Studio's free camera. (Unverified)
- `Clouds` render only when parented under `Workspace.Terrain`. `Cover` runs from 0 (sparse) to 1 (full); Lighting and Atmosphere also change cloud color. (Docs)
- `Workspace.GlobalWind` sets the direction and strength for terrain grass and dynamic clouds; particles follow it when `WindAffectsDrag` is on and `Drag` is above 0. (Docs)
- `Sky.CelestialBodiesShown` defaults to true; `SunAngularSize` defaults to 21 and is clamped to 0–60; `SkyboxOrientation` rotates the skybox. Point the bright part of the sky and the sun away from the main objective view if glare competes with it. (Docs; placement advice Unverified)

## Post-processing

Effects under `Lighting` show to every player; effects under the player's `Camera` show to that player only, which suits per-player states such as a menu blur. (Docs) Post-processing is art's tool. World checks that routes, edges, hazards and interactables stay readable with every post effect disabled and at low graphics quality, because effects may be absent or reduced on the player's device. (Unverified)

## Handoff to art

Hand over when the blockout traverses and the baseline is set:

1. Baseline values: `LightingStyle`, `PrioritizeLightingQuality`, `GlobalShadows`, `ClockTime`, `GeographicLatitude`, Atmosphere density and offset, sky, clouds, wind.
2. Reasons: genre, sightline needs, device budget, any gameplay that depends on light (stealth, darkness).
3. Light mount points and emissive surfaces from the blueprint.
4. Player-camera captures of spawn, the main route, the main landmark and the darkest playable area.
5. Measured baseline cost on the target device, using the scopes above.

Art reviews with its [art direction guide](../../../rodex-art/references/art-direction/guide.md) and implements mood with the [polish guide](../../../rodex-art/references/polish/guide.md).

Sources: [Lighting and effects](https://create.roblox.com/docs/environment), [Global lighting](https://create.roblox.com/docs/environment/lighting), [Lighting class](https://create.roblox.com/docs/reference/engine/classes/Lighting), [Atmosphere](https://create.roblox.com/docs/environment/atmosphere), [Dynamic clouds](https://create.roblox.com/docs/environment/clouds), [Sky](https://create.roblox.com/docs/reference/engine/classes/Sky), [Global wind](https://create.roblox.com/docs/environment/global-wind), [Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart).
