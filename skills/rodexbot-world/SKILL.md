---
name: rodexbot-world
description: Use when planning or building Roblox maps, terrain, rooms, traversal geometry, interiors, architectural details, props, or environmental storytelling.
---

# Rodexbot World

Build spatially around the player's route and the script/world contract.
Preserve existing meshes, terrain and models; primitives are a blockout option.

## References

- [World-building workflow](references/world-building/guide.md).
- [Room blueprint and manifest](references/world-building/references/room-blueprint.md).
- [Current streaming, ownership and asset facts](../rodexbot-research/references/current-platform.md), relevant sections only.

## Workflow

1. Inspect the requested area, avatar scale, map conventions, streaming and
   script consumers. Planning-only work produces a blueprint without edits.
2. Define room purpose/identity, bounds, entrances, route, interaction IDs,
   classes, tags, typed attributes, collision rules and measured/estimated cost.
3. Block out connected traversal first. Validate actual openings, floor joins,
   ceiling clearance, spawn safety, reach distances and exit access.
4. Separate functional geometry, interactables, architecture and decorative
   props. Dress focal clusters while preserving routes and genre intent.
5. Use scoped repeatable batches and stable IDs. Inspect partial results before
   retrying; preserve neighboring objects and shared global settings.
6. Verify script references → objects and objects → owning handlers, then
   inspect actual traversal. Compare local distribution and total device cost
   with the project's budget, never a universal part count.
7. Hand view-based composition to art and critical-path gameplay to QA. Retest
   encounters after geometry changes; a hierarchy alone does not prove playability.

## Boundaries

Engineering owns module structure and NPC behavior. Art owns lighting, effects,
audio and read-only scene review. QA owns gameplay verdicts. For live operations,
discover available Studio tools and scope before editing or changing test state.

## Output

Blueprint or changed instance paths → script/world contract → budget basis →
traversal evidence → remaining checks. Distinguish plans, estimates and actual results.
