# Simulator UI reference verification

Scope: Rodexbot 2.1.0, inspected 2026-09-29 Pacific time / 2026-09-30 UTC.
Only `YourRewardsUI!`, `YourTradeUI!` and `ScreenGui` under StarterGui in the
connected UI test place were examined. See the
[reference guide](../skills/rodexbot-ui/references/simulator-ui/guide.md) and
[capture metadata](../skills/rodexbot-ui/references/simulator-ui/capture.json).

## Inspection evidence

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

## Skill retrieval baseline

A separate reviewer used only the existing UI skill and its references before
this update. It could provide general layout, tween and authority guidance,
but could not identify any of the three supplied screens or retrieve exact
fonts, scaled strokes, hidden-category geometry, asset mappings or motion values.
Its verdict was: “FAIL for faithful recreation; PASS for general UI recipes
and evidence boundaries.” This established a reference gap, not a need for a
new skill entry point.

## Retrieval and application after the update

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

## Package checks

- `python3 -m unittest discover -v`: 20 tests passed, including six new archive
  integrity checks. These verify identity/parents/catalog coverage, property
  coverage, duplicate siblings, asset/font/sequence completeness, captured
  visibility/stroke modes/script fidelity and JPEG signatures.
- `python3 scripts/validate_plugin.py`: passed manifest, role and local-link checks.
- Skill creator `quick_validate.py skills/rodexbot-ui`: valid skill.
- `git diff --check`: passed.
- GitHub Markdown API rendered README and the guide successfully. Checked
  heading/table/image structure; this is rendering evidence, not browser interaction QA.

## Limits

This is an inspected reference pack, not an executed importer or a newly built
replica. Runtime trade behavior was inferred from its complete source and is
labeled accordingly. Purchases, reward claims, trading transactions, phone,
tablet, controller, localization and lifecycle tests were not run. The archive
contains computed and legacy properties for evidence; reconstruction must select
canonical writable properties. Target experiences need access to referenced art.
