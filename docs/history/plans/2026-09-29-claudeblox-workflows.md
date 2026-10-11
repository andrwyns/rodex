# Claudeblox Workflows Implementation Plan

> **For agentic workers:** Use `superpowers:executing-plans` for inline execution. The user requested autonomous implementation; approval handoffs are superseded by that instruction. Fresh-context agents test skill application and review the final changes.

**Goal:** Add compatible Claudeblox workflows to the existing plugin and push them.

**Architecture:** Four focused skills with conditional references, composed by
the existing router. Extend existing specialist guidance at actual boundaries;
retain a guidance-only plugin with no new service or runtime dependency.

**Tech Stack:** Markdown, JSON plugin manifest, Python standard-library validator.

**Spec:** [Design](../specs/2026-09-29-claudeblox-workflows-design.md).

## Global Constraints

- Plugin version: `1.3.0`.
- Upstream revision: `8c40e4942de594979d0bc1230c55999a1e565887`.
- Keep changes within this submodule; preserve unrelated workspace edits.
- Preserve server authority, evidence limits, explicit release scope, and MIT attribution.
- No new runtime dependencies or assumptions that a Studio connection exists.

## Review Focus

- Missing Studio tools: provide project-specific instructions and report unrun checks.
- Retried world edits: use scoped IDs and reconcile existing objects before repeating.
- NPC target/path invalidation: bounded recovery and cleanup instead of stale callbacks.
- Stale gameplay state: refresh evidence and distinguish incomplete from failed.
- Structural-only QA: do not claim gameplay completion, device coverage, or publication.

## Task 1: Focused Skills

**Files:** Four new `skills/roblox-{world-building,npc,art-direction,playtesting}/SKILL.md`
files and their conditional references; `tests/skill_scenarios.md`.

**Consumes:** Upstream prompts, current toolkit baseline, official Roblox docs.
**Produces:** Four independently usable skill entrypoints and application contracts.

- [x] Run fresh-context baseline scenarios against the current toolkit; record gaps.
- [x] Write each skill and its reference, then exercise that skill before the next.
- [x] Test alternate genres, missing tooling, stale state, and ownership boundaries.

## Task 2: Integration and Release Metadata

**Files:** Router and references; architecture, automation, polish, release skills;
`README.md`, `SETUP.md`, `CHANGELOG.md`, `docs/skill-compatibility.md`,
`docs/claudeblox-adaptation.md`, `.codex-plugin/plugin.json`, third-party notice.

**Consumes:** Task 1 skills and evidence contracts.
**Produces:** Discoverable routes, explicit capabilities, source provenance, release metadata.

- [x] Route all new skills and define adjacent-skill boundaries.
- [x] Add project-sized production handoffs and Studio capability preflight.
- [x] Document adapted/excluded upstream behavior; retain MIT notice.
- [x] Run `python3 -m unittest discover -v` and `python3 scripts/validate_plugin.py`.

## Task 3: Review and Push

**Files:** `docs/claudeblox-verification.md`; final changes from Tasks 1–2.

**Consumes:** Completed diff and fresh-context scenario outputs.
**Produces:** Reviewable verification record and verified remote commit.

- [x] Run independent final review; address concrete findings and retest affected guidance.
- [x] Run full tests, structural validation, and `git diff --check`.
- [x] Commit toolkit changes, fast-forward `main`, and push `origin main`.
- [x] Confirm remote SHA equals local HEAD and report evidence limits.
