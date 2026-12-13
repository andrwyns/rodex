---
name: rodex
description: Use when a Roblox request spans several disciplines (design, code, UI, world, art, testing) or no single Rodex role clearly owns it, including whole-feature or whole-game planning.
---

# Rodex

Choose the smallest useful role and its relevant references. Inspect the
project and requested outcome before assigning ownership.

## Routing

| Request | Primary role |
| --- | --- |
| Current API, limit, policy, beta/deprecation or tool facts | `skills/rodex-research` |
| Concept, loop, progression, pricing, metrics and analytics events (economy, funnels, experiments), live events | `skills/rodex-design` |
| Explorer and Workspace organization, service placement, shared modules, setup, architecture, Luau, remotes, saves, inventory, trades, equipment, receipts, hitboxes and lag compensation, projectiles, movement anti-cheat, physics, rounds and matchmaking, NPC and camera/input code, performance fixes (streaming, replication cost, pooling, adaptive quality) | `skills/rodex-engineering` |
| Maps, terrain and water, rooms, interiors, routes and scale metrics, collision, props and procedural scattering, streaming-aware layout and world budgets, environment baseline (lighting style, sky, clouds, atmosphere distance, wind) | `skills/rodex-world` |
| HUD, inventory screens, shop screens, modals, layouts, touch/gamepad navigation | `skills/rodex-ui` |
| Scene review, lighting mood, local lights and post-processing, VFX, game audio (mix, music, spatial, UI, ambience, combat cues), animation (including R6 techniques, an R6 clip library, mocap retargeting, R15 rigs and animation playback), cinematics, camera shake/framing, hit feedback (hit-stop, hit markers, damage direction) | `skills/rodex-art` |
| Observed bug, exploit audit, profiling and performance budgets, automated tests, playtests, release | `skills/rodex-qa` |

Common splits: a shop needs design (what and at what price), UI (the screen)
and engineering (receipts and grants); "camera" is art when it is feel or
framing and engineering when it is control code; "NPC" is engineering for
behavior and world for placement; "lag" is QA until a capture names the
bottleneck, then engineering fixes it; "lighting" is world when it is the baseline
style, sky and atmosphere set during blockout and art when it is mood, color,
local lights or post-processing.

## Behavior

1. Establish scope, project paths, acceptance and state ownership. Use one
   primary role; add another only for a concrete handoff or evidence need.
   Follow the [Explorer organization workflow](../rodex-engineering/references/architecture/guide.md)
   when adding or moving game content. For new GUIs, [author the visual tree by hand in Studio Edit](../rodex-ui/references/ui/guide.md#author-a-screen-in-studio).
   Use scripted GUI construction only when the user explicitly requests it.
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
