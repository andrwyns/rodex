# World composition and asset integration

Use this guide for a Roblox environment of any genre. Choose the scene language from the player's activity, project brief, and references. The source example happens to use an anime street and shrine; those motifs, its platform layout, and its budgets are project choices.

This guide extracts observable production decisions from the archived files. It does not describe private reasoning. See [the reviewed files and evidence limits](../../../../docs/research/anime-bros/REVIVAL_AND_ULTIMATES_REVIEW.md).

## Inputs and decisions

Before changing the scene, collect:

- The correct project/place, local instructions, runtime architecture, scene hierarchy, and owners.
- Player scale, traversal paths, interaction distances, collision surfaces, spawn and recovery areas, and camera behavior.
- A short brief stating the intended feeling, primary player focus, visual hierarchy, palette, and reference characteristics.
- Existing reusable assets and their recorded provenance, plus the devices and quality settings to inspect.
- A baseline view from the player camera and a restoration point for any owned scene objects you will replace.

Turn the brief into decisions a teammate can implement and inspect:

| Decision | Record |
| --- | --- |
| Where attention belongs | Main player subject, immediate objective, secondary context, quiet background |
| What must stay stable | Geometry and interaction contracts, authority boundaries, established asset names |
| What may change | Owned decoration, materials, lighting, framing, effects, subject to the brief |
| How each addition earns its place | Context, navigation, storytelling, scale, or contrast it contributes |
| How it will be judged | Required views, player task, device, comparison criteria, owner |

If a beautiful addition obscures the player's task, revise its scale, position, value, saturation, lighting, or camera relationship. Avoid solving every problem by adding more detail.

**Source example — preserve the gameplay contract.** The revival separated scenery ownership from collision coordinates in `revival/PLAN.md:10–14`. Its builder changed platform materials/colors while adding noncolliding decoration (`revival/world/build-world.luau:16–19,147–159`). The historical geometry comparison is recorded in `revival/world/provenance.json:112–122`; the builder's intention alone would not prove preservation.

## Production sequence

1. **Identify and capture the baseline.** Confirm the target place and mode. Record important transforms, dimensions, interaction flags, camera settings, and relevant scene ownership. Back up the objects being replaced. A script export does not back up models, terrain, animation assets, or the complete place.
2. **Establish large shapes and hierarchy.** Work first on route, silhouette, subject scale, foreground/background separation, and light/dark structure. Inspect from playable cameras before refining small details.
3. **Give details context.** Place signs, wear, props, and effects where their purpose makes sense. Connect surfaces and underside details to the structure rather than distributing decoration uniformly.
4. **Evaluate sourced candidates in isolation.** Compare their silhouette, material, scale, loading, and behavior with the brief. Inspect their contents before activating them.
5. **Adapt accepted assets to the scene.** Sanitize them, grade their materials, adjust scale and pivot, remove irrelevant behavior, and retain a provenance record.
6. **Check the destination.** Asset insertion success is separate from mesh, texture, particle, and sound loading in the target place. Record failed content and apply a narrow fallback to the failed element.
7. **Inspect actual player views.** Use normal player height, movement, camera behavior, other relevant actors, UI, and device aspect ratios. A free-camera showcase can supplement this inspection.
8. **Fix the largest visible mismatch and recheck.** Match the correction to its owner: shared asset, world, camera, UI, animation, or effect. Restore temporary capture settings and record the final scene state.

**Source example — narrow fallback.** A vending model's mesh did not load. The revival substituted an authored cabinet, display, cans, and sign (`revival/world/build-world.luau:113–120`; `revival/world/provenance.json:46–54`). It did not replace the entire environment because one prop failed.

**Source example — context and restraint.** Distant city facades, damaged rails, rubble, vehicles, and plausible signs supported the scene's story (`revival/world/build-world.luau:45–56,102–112,121–146`). Later background grading reduced competition with the fighters (`revival/world/provenance.json:163–171`). These are examples of composition choices, not required prop categories.

## Source assets, quarantine, and adaptation

Treat an imported model as a candidate package whose contents need inspection. Keep it outside active gameplay until reviewed.

- Record asset ID, creator when known, imported descendants, selected content IDs, destination, changes, sanitation, load result, and rejected candidates. Record missing attribution or unresolved usage permissions as unknown.
- Inspect source scripts as inert text. Remove or disable unwanted scripts before parenting an import into active services. Audit unexplained dependencies or dynamic loading; do not execute them merely to discover what they do.
- Remove unneeded sounds, prompts, click handlers, constraints, collision, touch, and query participation according to the asset's intended role. Preserve required interaction deliberately.
- For static decoration, turn off imported emitters/lights that conflict with the scene. For runtime effects, keep sanitized templates inactive and emit under an owned controller.
- Retain only the content needed by the feature. Test loading in the destination, with typed instances or an equivalent supported method.
- Preserve enough provenance and backups for restoration before clearing temporary import folders. A list of asset IDs cannot reconstruct every adaptation or the complete place.

**Source example — inspect before use.** The revival removed 33 imported VFX source containers before harvesting templates (`revival/TOOLBOX.md:9–15`). The retained `revival/toolbox-vfx-source-audit.json:1` includes an indirect metadata-to-module-loading chain. That justified isolation and removal; the archive does not establish the author's intent. The audit is source data, not code to run.

**Source example — selected layers.** The ultimate pass recorded the adopted meshes, particles, sounds, creators, and template destinations (`ultimate-push/effects/PROVENANCE.md:7–24`; `ultimate-push/effects/ARENA_ADOPTION.json:1–100`). Its installer sanitizes imported source containers before active parenting and retains selected art (`ultimate-push/effects/install-toolbox-layers.luau:21–45`). The earlier `install-assets.luau` covers only its initial assets; it is not a complete installer for the final scene.

## Import specifications and asset permissions

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen in a real project; (Unverified) pipeline observation not confirmed in Studio.

| Check | Rule |
| --- | --- |
| Triangles | One mesh cannot exceed 20,000 triangles. The limit is a ceiling, not a target; avatar bodies and accessories have their own budgets. (Docs) |
| Skinning | A vertex takes at most 4 bone or joint influences; the Root bone gets none. (Docs) |
| Bones | Freeze every bone or joint at scale 1, 1, 1 and rotation 0, 0, 0 before export. (Docs) |
| Materials | One material per mesh object. Put glass or glowing parts on their own mesh. (Docs) |
| Textures | Up to 4096×4096. Guidance: 256 for about 5×5-stud objects, 512 for 10×10, 1024 for 20×20. (Docs) |
| Custom rigs | A rig without a `Humanoid` plays animations through an `AnimationController` with a child `Animator`. A Roblox `Bone` is a kind of `Attachment`, so effects can parent to bones. (Docs) |
| Alpha and emission | Studio did not pick up FBX alpha or emission in one pipeline; set Transparency, Glass or Neon material after import. Export one animation action per FBX. (Unverified) |
| Faces | FACS face controls are documented for avatar dynamic heads; a world creature can use plain skinned face bones. (Unverified) |

Importer checks, in order:

1. Use `.fbx` or `.gltf` for rigs, animation, PBR textures and multi-mesh hierarchies; `.obj` is geometry only. A glTF import nests a Model per mesh with one MeshPart per primitive, where FBX puts the MeshPart directly in the top-level Model. (Docs)
2. Set Scale Unit, forward axis and up axis in the inspector; read every warning before importing. Imported parts are unanchored and keep their file pivots by default. (Docs)
3. After import, confirm scale against a player character, orientation, pivot, material and texture assignment, and that parts meant to stay separate did. Export success alone is not a correct Studio asset.
4. For a rig, check rest pose, bone hierarchy, deformation and ground contact. Some imported rigs weld visible meshes to the root and keep Motor6Ds on a hidden skeleton, so poses move nothing visible; repoint the visible parts and remove extra root welds. (Field note)
5. Use a simple collision proxy where render geometry is detailed.

Asset privacy:

- Restricted assets load only in games granted permission; a missing grant shows a clickable error in Output and the asset is invisible or silent at runtime. A model working for its creator in Studio does not prove it loads in another game. (Docs)
- The Asset Privacy setting changes the creation default for Images, Decals and Meshes only; Audio, Video, Models, MeshParts, Animations and Packages keep their own defaults. Without it, those three types are created as Open Use. (Docs)
- Open Use cannot be changed back to Restricted, and a game's permission to a restricted asset cannot be revoked. Treat both as permanent sharing decisions that need the owner's approval. (Docs)

Toolbox candidates:

- Count scripts right after insertion, before Play; see the [audit guide](../../../rodex-qa/references/audit/guide.md#player-text-targets-and-imports).
- Check VFX textures on a decal wall before GUI use, and confirm loading by sight; see the [VFX performance budget](../../../rodex-art/references/production/vfx-recipes.md#performance-budget).

Terrain voxel writes (`Terrain:FillBlock`, `FillRegion`, `WriteVoxels`) are heavy. Chunk generated terrain across frames and measure memory and server frame time on the target device class. (Unverified)

Sources: [Modeling specifications](https://create.roblox.com/docs/art/modeling/specifications), [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications), [Importer](https://create.roblox.com/docs/studio/importer), [Using animations](https://create.roblox.com/docs/animation/using), [Bone](https://create.roblox.com/docs/reference/engine/classes/Bone), [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy), `memory_workspace/wiki/roblox/91-shared-references/reference/assets-modeling-animation.md`, `memory_workspace/wiki/roblox/05-models-and-materials/roblox-character-family-workflow.md`, `memory_workspace/wiki/roblox/91-shared-references/reference/procedural-generation.md`.

## Effects belong to the presentation and gameplay contract

Decide what an effect communicates: anticipation, impact, movement, state, danger, reward, or environmental atmosphere. Specify its owner, trigger, origin, duration, cleanup, and fallback.

- Keep server decisions about gameplay separate from client presentation.
- Share authoritative timing when presentation must align with gameplay. Handle late delivery, interruption, phase exit, actor removal, and repeated activation.
- Follow the correct actor or world point. Avoid moving a cosmetic copy away from the real interaction without an explicit presentation requirement.
- Give each transient object and sound a clear owner. Bound simultaneous instances, bursts, and lifetime; check cancellation as well as natural expiry.
- Avoid duplicate presentation from old and new systems. Retarget effects deliberately during actor handoff.
- Preserve access to needed controls and legibility of the main subject. Apply supported user preferences through the integration path, then test them.

**Source example — avoid replaying the move.** In the later, separate R15 place, a passive anticipation double followed the real caster, then handed visibility and camera back at the server execution deadline. Effects continued through the actual attack (`ultimate-push/README.md:9–13`; `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau:230–283,393–461`). Manual Gojo cinematic geometry was hidden when the authoritative projectile took over (`ultimate-push/VALIDATION.md:20`). This is an integration pattern, not a mandate for every feature to use a double or cinematic.

## Critique and completion

Use a finding format that makes the next action concrete:

> View and player task → observed mismatch → player consequence → responsible owner → smallest correction → recheck view.

Check readability and hierarchy before polish: subject visibility, route/interaction clarity, foreground obstruction, background competition, silhouette and pose, typography and controls, then surface detail and atmosphere. Compare against reference characteristics that are actually visible. Do not substitute instance counts for a visual verdict.

**Source example — correct the shared cause.** The revival critic identified Gojo's skin color, bright spectators, detached action feedback, pose, and subtitle placement (`revival/QA-art.md:13–21`). The correction pass improved these, but Purple bloom, a conspicuous background figure, small phone text, and reference parity remained unresolved (`revival/QA-art.md:35–51`; `revival/VALIDATION.md:49–52`). A cleared correction scope was narrower than complete visual approval.

Completion requires a scene that supports the brief and player task in inspected views, preserves agreed interaction contracts, has load outcomes/fallbacks recorded, and leaves temporary capture/test objects restored or removed. Record what was actually reviewed and what remains open. Structural counts and successful preloads do not establish sustained performance.

## Handoff

Deliver the brief and scene ownership map; changed paths; asset manifest and unknowns; restoration point and geometry comparison; before/after player-camera views with capture context; resolved critique findings; unresolved device, audio, performance, and reference questions; and the exact source/place/save state.

Use [validation and handoff](../../../rodex-qa/references/production/validation-and-handoff.md) for evidence types and completion gates. Apply the pack's [creative direction and player experience](../../../rodex-design/references/production/creative-direction.md) and [main development workflow](../../../rodex/references/production/game-development.md), deriving the visual language from the project.