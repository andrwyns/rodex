# Rodexbot 2.2 production-guidance verification

Verified 2026-10-03. Scope: the additive guidance update from the RobloxStudioGames
workspace, on the repository baseline `4d3a0d6`. This is plugin documentation,
packaging and application verification. No Studio session, live store, purchase,
asset upload, gameplay test or publication was performed.

## Delivered guidance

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

## Structural checks actually run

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

## Independent application review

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

## Historical and source limits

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

## Release status

This record covers the checked repository changes. Git publication is verified
separately by the final commit and remote HEAD comparison. Updating the GitHub
repository does not itself confirm that an already installed cached plugin refreshed.
