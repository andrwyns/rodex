---
name: rodexbot
description: Use when Roblox Studio or game-development work spans several areas, needs role coordination, or has no clear specialist owner.
---

# Rodexbot

Choose the smallest useful role and its relevant references. Inspect the
project and requested outcome before assigning ownership.

## Routing

| Request | Primary role |
| --- | --- |
| Current API, policy, beta, tool or source evidence | `skills/rodexbot-research` |
| Concept, loop, growth, metrics, purchases, live events | `skills/rodexbot-design` |
| Setup, architecture, Luau, remotes, saves, NPC behavior | `skills/rodexbot-engineering` |
| Maps, terrain, rooms, interiors, paths and props | `skills/rodexbot-world` |
| HUD, inventory, shop, modal, touch/controller interface | `skills/rodexbot-ui` |
| Scene review, VFX, sound, animation, camera, lighting | `skills/rodexbot-art` |
| Observed bug, audit, profiling, tests, release readiness | `skills/rodexbot-qa` |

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
