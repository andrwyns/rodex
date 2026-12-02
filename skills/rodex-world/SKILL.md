---
name: rodex-world
description: Use when building or planning Roblox 3D spaces, including maps, terrain, rooms and interiors, traversal routes, collision geometry, props, level blockouts and environmental storytelling.
---

# Rodex World

Build around the player's route, genre identity and script/world contract.
Preserve existing meshes, terrain and models. Choose the final medium from the
brief; authored blocks can be finished art or a traversal blockout.

## References

- [World-building workflow](references/world-building/guide.md): spatial planning, traversal and scoped batches.
- [Room blueprint and manifest](references/world-building/references/room-blueprint.md): collision proxies, slope traversal, moving-door routes and script contracts.
- [World composition and assets](references/production/world-composition-and-assets.md): focal hierarchy, sourced-asset quarantine/adaptation, player-camera critique and handoff.
- [Current streaming, ownership and asset facts](../rodex-research/references/current-platform.md), relevant sections only.

## Workflow

1. Inspect the requested area, avatar scale, map conventions, player cameras,
   streaming and script consumers. Place new models in the matching [Workspace collection](../rodex-engineering/references/architecture/guide.md). Planning/review-only work produces a
   blueprint or findings without edits or changed test state.
2. Define area purpose/identity, route, bounds, focal and quiet regions,
   interaction IDs/classes/tags/typed attributes, collision rules and budget
   basis. Record restoration state and preserved geometry contracts.
3. Block out connected traversal first. Validate openings, joins, clearance,
   spawn safety, reach distances and exits with the actual avatar/controller.
4. Separate functional geometry, interactables, architecture and decoration.
   Dress purposeful clusters; preserve routes and subject visibility. Inspect
   player-camera scale and background competition before adding detail.
5. Isolate sourced candidates before activation. Inspect/remove unneeded code
   and interactions, retain selected art and provenance, adapt scale/pivot/
   materials, and test destination loading. Keep fallbacks at the failed asset.
6. Use scoped repeatable batches and stable IDs. Inspect partial results before
   retrying; preserve neighboring objects and shared global settings. Restore
   temporary preview/capture overrides and remove owned helpers.
7. Verify script references → objects and objects → owning handlers, then
   traverse connected areas. Compare local distribution and total device cost
   with the project's budget; counts alone prove neither readability nor cost.
8. Hand affected player views to art and critical-path gameplay to QA. Retest
   encounters after geometry changes. Keep measured routes, source contracts
   and unverified devices/performance separate.

## Boundaries

Engineering owns module structure and NPC behavior. Art owns lighting, effects,
audio and read-only scene composition review. QA owns gameplay verdicts.
For live operations, discover available Studio tools and scope before editing
or changing test state.

## Output

Blueprint or changed instance paths → identity and script/world contract →
asset/restoration record → budget basis and traversal/view evidence →
remaining checks. Distinguish plans, estimates and observed results.
