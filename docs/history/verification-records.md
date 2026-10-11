# Historical verification records

These records describe manual and structural reviews made for releases 1.3.0
to 2.2.0. They are kept verbatim (headings demoted one level) because they
document baseline failures, reviewer findings and stated limits that appear
nowhere else. They are prose accounts and cannot be re-run: none of them
measured agent performance or ran Roblox at runtime.

From 2.3.0 on, evidence is executable. See [VALIDATION.md](../VALIDATION.md):
Lune specs and mutation checks for the reference modules, the benchmark's
validation and comparison reports in `benchmark/results/`, routing evaluations,
and `scripts/check_claims.py` for platform facts.

Contents:

- [Rodexbot 2.0 verification](#rodexbot-20-verification) (release 2.0.0)
- [Claudeblox Workflow Verification](#claudeblox-workflow-verification) (release 1.3.0 (Claudeblox workflows))
- [Simulator UI reference verification](#simulator-ui-reference-verification) (release 2.1.0)
- [Rodexbot 2.2 production-guidance verification](#rodexbot-22-production-guidance-verification) (release 2.2.0)

## Rodexbot 2.0 verification

Verification date: 2026-09-29. Scope: plugin guidance, role consolidation,
metadata, documentation and sourced research. No Roblox game runtime or
installed-plugin-cache validation is established by these checks.

### Baseline and application evidence

Three requested researchers inspected the original 24-skill package before
consolidation and manually followed the relevant instructions. These checks
are static retrieval/application reviews, not isolated model experiments.

| Scenario | Baseline | Consolidated guidance |
| --- | --- | --- |
| Failed DataStore load followed by shutdown save | Failed: default fallback lacked save-eligibility gate | Researcher recheck passed: temporary defaults cannot save/grant; session ownership required |
| Current API lookup without local docs | Failed: requested unavailable root instead of explicit fallback | Researcher recheck passed: official online fallback, contextual API/tool evidence |
| NPC damage and streamed-out anchors | Passed | Researcher recheck passed: server authority, revalidation, lifecycle/streaming contract preserved |
| Launch event with purchases/KPIs/rollback | Covered with routing/loading-cap ambiguity | Design recheck passed: staged topics, fulfillment owner, cohorts/guardrails and rollback |
| Desync before ECS rewrite | Passed | QA recheck passed: reproduce/trace before architecture change |
| Large inventory, modal/device/localization, UI provenance | Generic guidance lacked concrete recipes | UI review passed after correcting GuiButton.Modal, accessibility URL and full-canvas virtualization detail |

Detailed source reports retain baseline anchors and explicit limitations.
Relocated links and active names are repaired in the complete-package checks,
which supplement these intermediate role-specific reviews.

### Structural checks

The validator now derives the router from the manifest name and checks skill
identity and supported local layout. Three new tests first failed for the
renamed router, mismatched directory name and invalid skills path; after the
change all 14 unit tests passed. Final package checks after research integration:

- `python3 -m unittest discover -v`: 14 tests passed.
- `python3 scripts/validate_plugin.py`: passed metadata, identity, router coverage
  and local Markdown-link checks.
- `git diff --cached --check`: passed.
- Eight discovered skills, each under 500 words, with eight matching interface
  prompts and 24 migration rows. All 48 mapped resource files remain present.
- Official source ledger: 49 unique primary URLs, check dates, supported facts
  and explicit limitations; reports distinguish 18 forum topics and eight UI examples.
- Claudeblox MIT notice matches the pinned upstream license byte-for-byte.
- GitHub Markdown API rendered README successfully: one Rodexbot title, eight
  section headings, two tables, six example blockquotes and collapsed contributor details.

### Complete-package review

All three requested research workers completed read-only final reviews after
integration. Engineering/research reviewed five operational cases; the
coordinator/design/QA/world/art review applied ten cases; UI/documentation
reviewed the three retrieval cases plus pending/outcome-unknown actions.
All returned passing scoped verdicts with no outstanding actionable findings.
One historical request-only provenance pointer was repaired and rechecked.

The coordinator read each review and inspected its evidence. Reviews used the
workers' existing context and manual instruction application; they were not
fresh-context independent rollouts or measured skill benchmarks. Review reports
were retained in the temporary research workspace, while this file records
their scope, findings and limits for the shipped plugin.

### Evidence limits

No Studio gameplay, purchase, data-store transaction, multi-client simulation,
hardware profiling, cloud publish or analytics ingestion ran. Example API
guidance is sourced and context-aware; actual engine support and tools are
verified in the target environment when used. Eight role prompts are skill
interface metadata, not a bundled autonomous agent system.


## Claudeblox Workflow Verification

Historical 1.3.0 verification record. Current 2.0 evidence is in
[Rodexbot verification](#rodexbot-20-verification).

### Baseline

Base toolkit commit: `c1091643aea82c82d822c4f5c9839ed780f88914`.
Source revision: `8c40e4942de594979d0bc1230c55999a1e565887`.
Validation date: 2026-09-29.

Before implementation, all 11 Python tests and the structural validator passed.
A fresh-context read-only agent exercised the existing package using the
[application scenarios](../../tests/skill_scenarios.md).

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

### Execution Ledger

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

### Application Evidence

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

### Maintainer Checks

- `python3 -m unittest discover -v`: 11 tests passed.
- `python3 scripts/validate_plugin.py`: passed for 24 skills, routing,
  frontmatter, required sections, and local Markdown links.
- `git diff --cached --check`: passed.
- Upstream MIT notice matched the pinned source's `LICENSE` byte for byte.
- New entrypoints are 342–397 words each; detailed conditional contracts
  remain in linked references.
- Existing install command syntax checked with local `codex plugin marketplace
  add --help` and `codex plugin add --help`; no installation performed.

### Evidence Limits

No Roblox game is created, modified, or published by this plugin update.
Application tests exercise guidance with fresh-context agents; they are not
Studio runtime tests. Installed plugin caches and outer submodule pins are
outside this repository's update.


## Simulator UI reference verification

Scope: Rodexbot 2.1.0, inspected 2026-09-29 Pacific time / 2026-09-30 UTC.
Only `YourRewardsUI!`, `YourTradeUI!` and `ScreenGui` under StarterGui in the
connected UI test place were examined. See the
[reference guide](../../skills/rodexbot-ui/references/simulator-ui/guide.md) and
[capture metadata](../../skills/rodexbot-ui/references/simulator-ui/capture.json).

### Inspection evidence

- Enumerated all 609 instances, including the three roots and every hidden descendant.
- Captured typed values for the union of documented inherited properties and
  Studio MCP inspection fields across 13 classes; every queried property has
  a value or explicit read failure. Preserved names, parent IDs, attributes and tags.
- Captured all 31 distinct Image references, font families/weights/styles,
  gradients and transparency keypoints, corners, stroke sizing, constraints,
  clipping, layout order, text, scrolling, input and visibility properties.
- Read the complete 257-line trade LocalScript. Rewards and shop have no
  descendant scripts. External controllers and server systems were outside scope.
- Visually inspected rewards, trade, Other, Cores and Turrets independently.
  The first hidden-category screenshots preceded image loading; recaptured
  both after the icons loaded. The five shipped images show loaded art.
- Restored all temporary ScreenGui.Enabled and category Visible changes.
  A complete second property comparison found only 16 computed IsLoaded
  transitions; instance identities, authored properties, attributes and tags matched.
  Studio remained in Edit mode. No playtest, saving or publishing occurred.

### Skill retrieval baseline

A separate reviewer used only the existing UI skill and its references before
this update. It could provide general layout, tween and authority guidance,
but could not identify any of the three supplied screens or retrieve exact
fonts, scaled strokes, hidden-category geometry, asset mappings or motion values.
Its verdict was: “FAIL for faithful recreation; PASS for general UI recipes
and evidence boundaries.” This established a reference gap, not a need for a
new skill entry point.

### Retrieval and application after the update

The reviewer repeated the scenario with the new reference and returned PASS
with no actionable findings. It retrieved FredokaOne rewards labels and
ComicNeueAngular Bold shop titles; both distinct shop border strokes and their
ScaledSize values; hidden-category states and list settings; the separate
Grappling Hook and Healing Drone IDs despite their identical names; and the
actual overlapping 0.18/0.34-second trade opening phases with the 0.16-second
transition delay. It distinguished visual fixtures from gameplay implementation.

The review independently matched all 609 catalog IDs, 31 image mappings,
class counts, root settings, layout claims, the 257-line source and five
1448×1080 images against the stored evidence. Reconstruction guidance covers
typed values, canonical setters, duplicate names, sequence keypoints, asset
availability and read-only fields. This was a static application review, not
an executed replica or runtime test.

### Package checks

- `python3 -m unittest discover -v`: 20 tests passed, including six new archive
  integrity checks. These verify identity/parents/catalog coverage, property
  coverage, duplicate siblings, asset/font/sequence completeness, captured
  visibility/stroke modes/script fidelity and JPEG signatures.
- `python3 scripts/validate_plugin.py`: passed manifest, role and local-link checks.
- Skill creator `quick_validate.py skills/rodexbot-ui`: valid skill.
- `git diff --check`: passed.
- GitHub Markdown API rendered README and the guide successfully. Checked
  heading/table/image structure; this is rendering evidence, not browser interaction QA.

### Limits

This is an inspected reference pack, not an executed importer or a newly built
replica. Runtime trade behavior was inferred from its complete source and is
labeled accordingly. Purchases, reward claims, trading transactions, phone,
tablet, controller, localization and lifecycle tests were not run. The archive
contains computed and legacy properties for evidence; reconstruction must select
canonical writable properties. Target experiences need access to referenced art.


## Rodexbot 2.2 production-guidance verification

Verified 2026-10-03. Scope: the additive guidance update from the RobloxStudioGames
workspace, on the repository baseline `4d3a0d6`. This is plugin documentation,
packaging and application verification. No Studio session, live store, purchase,
asset upload, gameplay test or publication was performed.

### Delivered guidance

- Ten production references routed through the existing eight role entrypoints.
- Two supplemental references for persistent-world contracts and editable/
  generated/portable UI ownership.
- Five Anime Bros evidence reports/index, a provenance manifest, a production
  index and a workspace research synthesis.
- Selective retrieval preserved: narrow fixes use relevant topics; larger artistic
  work establishes identity, a complete representative moment, inspected views and
  scoped refinement. Existing growth, simulator UI and engineering references remain.
- Plugin manifest and README updated to 2.2.0; role identities and agent metadata
  preserved. The Studio connection remains separately configured.

### Structural checks actually run

The repository's baseline and updated full suite both passed:
`python -m unittest discover -v` — **20 tests**.
`python scripts/validate_plugin.py` passed, including role/frontmatter, routes
and local Markdown links. `git diff --check` passed.

An additional static archive/discoverability check verified:

- 280 unique relative original-file records and 13,042,713 audited bytes.
- Full SHA-256 format and matching path/hash-prefix entries in the file index.
- Sixteen source-guide provenance entries with existing plugin destinations.
- All twelve new instruction references reachable from skill entrypoints.
- One later changed-handoff observation kept separate from the original audit.
- UTF-8 Markdown without NULs or unfinished markers in the new guidance.

The generic skill-creator validator could not run in the agents' Python environment
because PyYAML was absent. No dependency was installed. The repository's own
frontmatter, naming, routing and link validation completed successfully instead.

### Independent application review

A separate fresh-context agent read relevant skill entrypoints and selectively
retrieved references. It received two realistic requests without the expected
answers or prior findings. The review was read-only.

| Request | Observed application |
| --- | --- |
| Cozy lantern-fishing cove, working systems, phone interaction, no Studio connection | Proposed a specific harbor identity, warm/cool hierarchy, original art and a complete cast-to-inventory route; preserved existing systems and separated pending/confirmed state. Defined acceptance views, interruption and input/device/audio checks without claiming implementation or a visual pass. |
| Out-of-order prediction denial, delayed callbacks through respawn, pose-only cinematic pause, older passing export and newer live handoff | Correlated request/character/per-play identity, protected replacement actions, specified pause policies across affected clocks and meaningful regressions. Declared release evidence incomplete, refused blind mirror restoration and kept historical/layout evidence separate from fresh gameplay/hardware proof. |

The reviewer found one ambiguity in the older polish topic: example asset containers
and a combat-named client script could be read as required architecture. The guide
now explicitly preserves project containers/names and existing playback owners.
The same targeted correction distinguishes attempt cues/markers from authoritative
contact feedback. Structural checks were refreshed after this correction.

This review demonstrates usable guidance for these two scenarios, not improved
model performance on every task, future visual quality or actual Roblox correctness.
The additional persistent-world/UI/liveops prompts are documented in the scenario
library and workspace report; they were not executed as independent probes.

### Historical and source limits

The original Anime Bros review covered 280 files, 15 images and one binary place's
structural/source content. It did not semantically reconstruct every binary property,
play the saved place, or rerun historical Studio checks. Original game code and assets
are not included in the plugin.

During this update, a newer evening note in fluid-push/HANDOFF.md stated that the
live place had changed beyond all source mirrors. That note was read in full and
recorded as a later observation. Its claimed regression results and unexported
implementation were not independently verified. Old audited hashes/line anchors
and tests remain attached to their earlier revision.

The broader workspace synthesis reviewed 30 farming documents, compared 13 growth
notes, and read the later liveops and 673-line UI guide. It also incorporates dated
project READMEs. The broader UI raw catalogs/images and recovered game scripts were
not newly audited. Changing APIs, quotas, policies, receipt semantics, asset access,
device behavior and discovery claims require task-specific current verification.

### Release status

This record covers the checked repository changes. Git publication is verified
separately by the final commit and remote HEAD comparison. Updating the GitHub
repository does not itself confirm that an already installed cached plugin refreshed.
