---
name: rodexbot
description: Use when a Roblox request spans several disciplines (for example design, code and UI together), when it is unclear which Rodexbot role owns it, or when planning a whole feature or game end to end. Not needed when one specialist role clearly fits.
---

# Rodexbot

Choose the smallest useful role and its relevant references. Inspect the
project and requested outcome before assigning ownership.

## Routing

| Request | Primary role |
| --- | --- |
| Current API, limit, policy, beta/deprecation or tool facts | `skills/rodexbot-research` |
| Concept, loop, progression, pricing, metrics, live events | `skills/rodexbot-design` |
| Setup, architecture, Luau, remotes, saves, receipts, NPC and camera/input code | `skills/rodexbot-engineering` |
| Maps, terrain, rooms, interiors, routes, collision and props | `skills/rodexbot-world` |
| HUD, inventory, shop screens, modals, layouts, touch/gamepad navigation | `skills/rodexbot-ui` |
| Scene review, lighting, VFX, sound, animation, camera shake/framing | `skills/rodexbot-art` |
| Observed bug, exploit audit, profiling, automated tests, playtests, release | `skills/rodexbot-qa` |

Common splits: a shop needs design (what and at what price), UI (the screen)
and engineering (receipts and grants); "camera" is art when it is feel or
framing and engineering when it is control code; "NPC" is engineering for
behavior and world for placement.

## Behavior

1. Establish scope, project paths, acceptance and state ownership. Use one
   primary role; add another only for a concrete handoff or evidence need.
2. Diagnose observed failures through QA before implementation or a rewrite.
   Read-only scene review belongs to art. Spatial geometry belongs to world;
   module structure and NPC decisions belong to engineering.
3. Resolve server authority, validation and save eligibility as shared contracts.
   For new games or substantial presentation work, use [game development](references/production/game-development.md):
   establish genre-specific identity, finish an authored representative moment,
   inspect the player view and refine scoped mismatches. A functional generic draft
   does not complete a requested artistic target. Measure before optimization.
4. For larger builds, use the [production workflow](references/production-workflow.md)
   and [role handoff](references/role-handoff.md). Stage dependent topics rather
   than skipping required decisions to satisfy an arbitrary loading cap.
5. Before live edits/tests, read the [Studio capability contract](references/studio-capabilities.md).
   Discover actual tool schemas, place, mode and execution side; none are assumed installed.
   Use [build, inspect, refine](references/production/build-inspect-refine.md) for
   bounded preview helpers and [reference adaptation](references/production/reference-adaptation.md)
   for comparison work. Reconcile the newest live/export version before restoring a mirror.
6. Work inline by default. When user/project authorization and harness support
   permit subagents, assign disjoint bounded tasks, read their results and verify
   each handoff. A skill's interface metadata does not create an agent runtime.
7. Separate structural, gameplay, visual, device and release evidence. Finish at
   acceptance or a concrete blocker; preserve context for remaining work.

## Boundaries

Use a specialist directly when it clearly owns the task. This coordinator does
not replace its topic contracts. Preserve existing conventions and unrelated work.
A planning/review task does not grant edits, uploads, publication or messaging.
Apply existing authorization to the exact action and target.

## Output

Recommendation → ownership/placement → implementation or bounded handoffs →
verification actually run → remaining risks. Keep explanations plain and concise.
