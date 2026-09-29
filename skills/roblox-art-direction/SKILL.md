---
name: roblox-art-direction
description: Use when reviewing a finished Roblox scene for palette, focal hierarchy, scale, negative space, route readability, atmospheric consistency, or planning and capturing showcase views.
---

# Roblox Art Direction

Review from the player's views against the area's intended mood and gameplay
purpose. Turn visual observations into specific findings for the owning workflow.

## Boundaries

Scene review is read-only: inspect and report without changing geometry,
materials, lighting, scripts, tags, camera settings, or gameplay. Use existing
views unless the user authorizes capture/view changes. Showcase capture is a
separate mode within the requested scope. Use `roblox-world-building` for
geometry/interiors, `roblox-polish` for presentation implementation,
`roblox-audit` for code risk, and `roblox-playtesting` for gameplay completion.

## Workflow

1. Identify genre, intended mood, room purpose, entry/gameplay views, and scope:
   full review or re-review of affected areas. Inspect the room blueprint and
   actual scene; do not impose horror conventions on other genres.
2. Read the [review and capture contract](references/review-and-capture.md)
   and [Studio capability contract](../roblox-dev-toolkit/references/studio-capabilities.md).
   Gather scoped instance data and available current screenshots. If images
   are missing, label view-dependent judgments unverified.
3. Evaluate palette roles, focal hierarchy, avatar/prop scale, intentional
   negative space, route/interaction readability, and atmospheric consistency.
   Include material/silhouette coherence and clutter where relevant.
4. Return evidence-backed findings with room/view, exact object path, expected
   intent, observed problem, player consequence, responsible workflow, and
   smallest correction. Separate progression/readability blockers from taste.
5. After authorized fixes, re-review affected views and connected sightlines.
   Report reviewed areas, unresolved findings, and unavailable evidence.

## Showcase Mode

Discover current capture capabilities and project camera markers; do not assume
`CameraPoints`, attributes, fixed folders, or helper scripts exist. For each
requested shot, record position, look target, FOV, place/build, and output path
or returned image reference.
Verify distinct framing and actual outputs; restore temporary camera/light
settings. Promotional images do not establish gameplay or release readiness.

## Common Mistakes

- Giving a visual pass from instance counts without observing the scene.
- Editing the map during a review-only request.
- Suggesting mood changes that hide objectives or contradict the genre.
- Reporting multiple shots without verifying their framing and outputs.
