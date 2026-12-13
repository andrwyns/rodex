# Roblox World Building

Build around the player's route and the script/world contract. Room identity
and prop placement should support gameplay and fit the project's device budget.

## Topic scope

Use `rodex-engineering` for module boundaries and seeded tile assembly,
`rodex-art` for lighting mood, local lights, post-processing, audio or VFX,
and `rodex-art` for a finished-scene review. Preserve existing meshes,
terrain, and models; primitives are a blockout option. Planning-only requests
produce a blueprint without Studio edits.

Load the topic you need: [layout, scale and collision](../layout/guide.md),
[terrain](../terrain/guide.md), [environment baseline](../environment/guide.md),
[streaming-aware layout](../streaming/guide.md),
[procedural environments](../procedural/guide.md) and
[acceptance criteria](references/acceptance.md).

## Workflow

1. Inspect the map, avatar scale, terrain/streaming conventions, script
   consumers, and requested area. Before live work, read the
   [Studio capability contract](../../../rodex/references/studio-capabilities.md).
2. Create a [room blueprint](references/room-blueprint.md): purpose, identity,
   bounds/pivot, entrances, critical path, interaction IDs, object manifest,
   collision rules, project-specific budgets and acceptance criteria. Omit
   narrative when it adds no value to the game's genre or loop.
3. Measure the character's walk, jump and slope limits, then block out
   connected traversal first. Leave door openings in wall geometry;
   place required objects within the actual interaction range and avatar reach.
   Validate floor joins, ceiling clearance, spawn safety, and exit access.
4. Separate functional geometry, gameplay interactables, architectural detail,
   and decorative props using the project's existing organization. Keep
   infrastructure continuous across rooms. Dress deliberate focal clusters
   while preserving clear routes; optional props never grant progression.
5. Apply scoped, repeatable edit batches. Reconcile stable IDs after partial
   failure before retrying; preserve neighboring work and shared global settings.
6. Verify object classes, attribute types/values, tag consumers, collision, and
   actual traversal. Check both directions: script references → world objects
   and tagged objects → owning handlers. Compare local distribution and total
   cost against this project's budget.

## Output

Return the blueprint or changed instance paths, script/world contract,
measured or estimated budget, traversal evidence, and remaining checks.
Route to `rodex-qa` for critical-path gameplay verification. A built
hierarchy alone does not prove that a room is playable.

## Common Mistakes

- Placing a door inside a solid wall or a key beyond interaction reach.
- Retrying creation after a timeout without inspecting what already exists.
- Decorating every room equally instead of preserving focal hierarchy.
- Copying another game's tags, collision settings, or fixed part limits.
