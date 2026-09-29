# Environmental Presentation Pass

Read the room blueprint, existing presentation owners, gameplay route, and
available device budget. Before live operations, use the
[Studio capability contract](../../roblox-dev-toolkit/references/studio-capabilities.md).
Scope extensions to the assigned areas and preserve existing shared settings.

## Layered Pass

- **Audio:** Choose an intentional base layer, environmental detail, and
  motivated spatial sources. Silence can be deliberate. Match the game's
  existing audio system, asset permissions, sound groups, and priority policy;
  avoid competing loops and verify coverage room by room.
- **VFX:** Place effects at actual sources such as vents, machinery, or light
  shafts. Validate attachment endpoints and streaming behavior. Cap active
  emitters and effect concurrency using measured project budgets, not fixed
  totals copied from another game.
- **Lighting:** Preserve the existing global stack and modify owned effects
  rather than duplicating them. Use motivated local sources and a coherent
  palette. Verify current lighting settings through `roblox-docs` and
  [official lighting guidance](https://create.roblox.com/docs/environment/lighting);
  do not copy old `Lighting.Technology` recipes. Keep objectives, hazards,
  platform edges, prompts, and exits readable under supported quality levels.

Set one owner for shared global lighting/mix changes. Record relevant old
values and restore temporary edit/capture overrides. A new room should not
silently relight or remix existing rooms.

## Verification and Handoff

Review from entry and gameplay views after the layers are assembled. Compare
coverage and cost both globally and per area: totals can hide one overloaded
room and another unintentionally empty room. Test sound/effect loading, repeated
transitions, streaming, reduced motion/audio, low graphics quality, and the
representative mobile device. Recheck functional interactions after changes.

Return changed paths/settings, before/after views or measurements, known asset
limits, and unrun checks. `roblox-art-direction` reviews visual coherence;
`roblox-playtesting` verifies the player route still works.
