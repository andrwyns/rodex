# Changelog

All notable changes to this plugin are recorded here. Skill names and routing behavior are part of the package interface.

## 2.3.0 — 2026-10-11

- Added tested Luau reference modules in a Rojo template (`roblox/`): validated and rate-limited remotes, session-locked player data, idempotent developer-product fulfillment, and NPC lifecycle. 54 Lune specs run in a deterministic simulated DataModel, and 21 seeded defects are all detected by `scripts/mutation_check.py`.
- Added executable QA: `scripts/qa.py` (StyLua, selene, strict `luau-analyze`, Lune specs, Rojo build and placement checks, mutation checks) with pinned tool versions; engine specs and an Open Cloud Luau-execution adapter (not yet run: needs credentials).
- Added a baseline-vs-treatment benchmark (`benchmark/`): 12 tasks with hidden behavioral checks, a weighted rubric, stored reference and naive solutions that validate the checks, a randomized multi-trial runner with Claude Code (flags checked) and Codex (unverified) adapters, paired bootstrap and sign-flip statistics, and blinded human review. No live agent comparison has been run.
- Added `docs/claims/claims.json` and `scripts/check_claims.py`: 31 API-, limit- and policy-sensitive claims with anchors, official sources, verification dates and drift and staleness checks. 17 were re-verified against the Creator Docs source on 2026-10-11.
- Sharpened all eight skill descriptions and the router table for routing (shop, camera and NPC splits). Added 40 routing scenarios and an evaluator (lexical proxy run; live model evaluation not yet run).
- Added Claude Code support (`.claude-plugin/plugin.json` and a single-plugin marketplace) reusing the same skills. The validator checks both manifests agree.
- Consolidated four prose verification records into `docs/history/verification-records.md` and moved historical plans and specs to `docs/history/`. Added `docs/VALIDATION.md`.
- Corrected the ProcessReceipt description: Roblox has no time-based retry after `NotProcessedYet`.

## 2.2.0 — 2026-10-03

- Integrated ten portable production guides into the existing eight roles, with selective routing for creative direction, ownership, actions, world composition, interfaces, motion/VFX, inspection, reference adaptation and validation.
- Added the complete 280-file Anime Bros audit, dated evidence reports and a provenance manifest without bundling game source or assets. Preserved authorship, binary inspection and historical-test limits.
- Strengthened authored player moments, actual-view critique, timing/request identity, temporary-state restoration and visibility-aware layout checks.
- Added supplemental workspace findings and farming lifecycle patterns; preserved existing growth and simulator UI coverage rather than duplicating it.
- Distinguished live, exported and saved revisions, including a later live-build handoff with no refreshed source mirrors.

## 2.1.0 — 2026-09-29

- Added a simulator UI reference from three user-supplied StarterGui screens, with complete typed records for 609 instances and 31 image asset mappings.
- Documented exact fonts, scaled strokes, gradients, hidden categories, layouts, duplicate-name nodes and the full trade animation source.
- Added five Studio screenshots and faithful-reproduction guidance; distinguished visual fixtures, inspected scripts and untested runtime behavior.
- Added archive integrity checks and a retrieval/application review for the UI skill.

## 2.0.0 — 2026-09-29

- Renamed the plugin to `rodexbot`; kept the existing GitHub repository and submodule path.
- Consolidated 24 skill entry points into eight roles with selective topic references and interface prompts.
- Preserved specialist coverage, added a complete migration table and bounded role/subagent handoff contracts inspired by Claudeblox.
- Added dated research covering 49 official documents, 18 DevForum topics, and observable UI examples from eight experiences.
- Corrected failed-load save eligibility, client interaction trust boundaries, script placement and analytics API assumptions.
- Added current platform navigation, optional community techniques, UI inventory/modal/focus recipes, and source freshness guidance.
- Generalized router validation to the manifest name and added identity/path tests; recorded structural and application verification separately from Studio runtime.

## 1.3.0 — 2026-09-29

- Added `roblox-world-building`, `roblox-npc`, `roblox-art-direction`, and `roblox-playtesting` with focused triggers and conditional references.
- Adapted Claudeblox room blueprints, environmental layers, NPC behavior, scene review, and structural/gameplay QA into harness-neutral guidance.
- Added Studio capability discovery, scoped edit recovery, production handoffs, and fresh release evidence without bundling a runtime or control bridge.
- Extended architecture, automation, polish, release, routing, and compatibility guidance.
- Recorded pinned upstream provenance, retained the MIT notice, and added fresh-context application scenarios and verification evidence.

## Prior maintenance

- Added explicit trigger boundaries to all packaged skills and adjacent-skill precedence to the router.
- Added compatibility guidance for remote validation, profile release, and connection cleanup.
- Clarified the plugin as manual-use guidance and kept local structural validation as optional maintainer tooling.
- Deferred hooks and slash-command metadata until the marketplace runtime exposes supported contracts.

## 1.2.0

- Added full Roblox development workflow coverage across design, implementation, debugging, polish, release, and live operations.
