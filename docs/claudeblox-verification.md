# Claudeblox Workflow Verification

Historical 1.3.0 verification record. Current 2.0 evidence is in
[Rodexbot verification](rodexbot-verification.md).

## Baseline

Base toolkit commit: `c1091643aea82c82d822c4f5c9839ed780f88914`.
Source revision: `8c40e4942de594979d0bc1230c55999a1e565887`.
Validation date: 2026-09-29.

Before implementation, all 11 Python tests and the structural validator passed.
A fresh-context read-only agent exercised the existing package using the
[application scenarios](../tests/skill_scenarios.md).

| Scenario | Baseline observation |
| --- | --- |
| World building | No room blueprint or partial-edit reconciliation contract; generic engineer route |
| NPC | Generic state/cleanup guidance, no perception/navigation/lifecycle workflow |
| Scene review | No composition rubric or scene-owner finding format |
| Gameplay QA | Reproduction guidance exists; no separate structural/gameplay evidence record |
| Integration | Existing routing works; capability preflight and release evidence freshness are absent |

Representative baseline findings: “No packaged NPC behavior/navigation
workflow” and “Package cannot produce systematic palette/focal/scale findings
or discover camera-capture capability.” These are missing reference workflows,
not claims that the agent lacks general engineering knowledge.

## Execution Ledger

- Task 1: World-building scenarios passed for partial edits/raycast targets
  and planning-only garden expansion with existing meshes.
- Task 1: NPC scenarios identified missing geometry freshness during pending
  path computation. Added navigation revisions and target-character identity;
  retest passed for door closure, target respawn, and owner despawn.
- Task 1: Art-direction scenarios passed for missing-image review and scoped
  capture. Retest added restoration read-back and inline-image output support.
- Task 1: Playtesting and integration scenarios passed. A clarity retest
  confirmed native-tool action/run/character bookkeeping, cancellation or
  quarantine on reset, and no replay of an unresolved mutation.
- Task 2: All 24 skill entrypoints are routed. Manifest version is `1.3.0`;
  full Python suite and structural validation passed after integration.
- Tasks 1–2: Complete. All focused application scenarios and integration
  routing passed; no game runtime execution is claimed.
- Task 3: Independent whole-change review found no blocking issues. Corrected
  its minor abbreviated-source-path finding and verified all 20 upstream paths.
- Task 3: Complete. Workflow commit
  `155348a11dd19781934ddb90ceae73a0b36191f3` was pushed to `origin/main` and
  confirmed with `git ls-remote`; local and remote SHAs matched.
- Push recovery: GitHub rejected the initial unpublished commit with `GH007`.
  Verified the account's existing GitHub noreply identity, amended that commit
  with a command-scoped identity override, and pushed successfully.
- Ruling: Use the clean submodule's feature branch in the named directory.
  Unrelated outer edits remain outside the deliverable; no worktree is needed.
- Ruling: Application scenarios test reference/technique guidance. Pressure-rule
  micro-benchmarks and text-matching unit tests would not demonstrate usefulness.

## Application Evidence

World-building test decisions included reconciling landed owned IDs before
retrying, preserving neighboring lighting, retaining raycast query targets,
and labeling traversal predictions unrun. The garden variation retained
existing meshes and produced a blueprint without narrative or Studio edits.

NPC retest traced revision `R1` → `R2` on door closure and discarded the old
result before movement. Character `C1` → `C2` invalidated old-target paths,
while owner despawn invalidated the generation and disconnected callbacks.
Friendly companion application retained its rig and omitted attack states.

Art-direction testing returned `INCOMPLETE` when screenshots were unavailable,
kept review queries non-mutating, and treated geometric obstruction as predicted
until a route was walked. Capture testing preserved earlier images, supported
explicit coordinates without camera markers, reported partial outputs, and
required restoration evidence. Inline images remain valid provider outputs;
file delivery is incomplete if specifically requested and unsupported.

Playtesting separated scoped structural `PASS`, unavailable execution
`NOT RUN`, stale/interrupted evidence `INCOMPLETE`, and observed mismatch
`FAIL`. Intended NPC death did not become an invented bug. Native action
`A1` for character `C1` remained unresolved across respawn to `C2`; its late
result could not prove new-character progression or justify a duplicate action.
All eight integration requests selected their focused primary skill, with
debugging precedence and publication boundaries preserved.

## Maintainer Checks

- `python3 -m unittest discover -v`: 11 tests passed.
- `python3 scripts/validate_plugin.py`: passed for 24 skills, routing,
  frontmatter, required sections, and local Markdown links.
- `git diff --cached --check`: passed.
- Upstream MIT notice matched the pinned source's `LICENSE` byte for byte.
- New entrypoints are 342–397 words each; detailed conditional contracts
  remain in linked references.
- Existing install command syntax checked with local `codex plugin marketplace
  add --help` and `codex plugin add --help`; no installation performed.

## Evidence Limits

No Roblox game is created, modified, or published by this plugin update.
Application tests exercise guidance with fresh-context agents; they are not
Studio runtime tests. Installed plugin caches and outer submodule pins are
outside this repository's update.
