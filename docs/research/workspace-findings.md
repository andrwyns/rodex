# Workspace findings: reusable additions and evidence limits

Reviewed 2026-10-03 against the local RobloxStudioGames research workspace and
Rodexbot 2.1.0. This is a documentation/source comparison, not a fresh Studio,
live-game, DataStore, marketplace, exploit or performance test. It supplements
Rodexbot's existing platform, growth and UI references; it does not copy recovered
game code or promote historic outcomes to current proof.

Use the [engineering patterns](../../skills/rodexbot-engineering/references/workspace-patterns.md)
only when persistent entities, timed production, modifiers, stock or transfers
fit the requested project. Use existing [interface recipes](../../skills/rodexbot-ui/references/interface-patterns.md)
for input/state/lifecycle and the [simulator capture](../../skills/rodexbot-ui/references/simulator-ui/guide.md)
for the specific supplied rewards, trade and shop examples. Load only relevant
sections rather than the entire workspace library.

## Coverage decisions

| Area compared | Already covered in Rodexbot | Useful addition |
| --- | --- | --- |
| Generic engineering | Authority, bounded remotes, session ownership, failed-load safety, callback retry purity, lifecycle and receipt durability | Concrete persistent-world contracts: stable IDs/projections, strategies, effective-time modifiers, seeded substreams, due-work, epochs, revision pointers and recoverable transfers |
| Transcript growth library | Eight of thirteen mapped notes match after newline normalization; five have later workspace additions | Emotional role/onboarding, meaningful social play, urgent patch stream and feedback/data/competitor triage |
| UI | Three-root exact simulator capture; eight experience UI patterns; responsive/input/state/virtualization recipes | Three distinct construction families from a seven-root study, with mixed fixed/scaled strokes and selective image/native assembly |
| Reuse safety | Current-platform refresh and rights/asset checks | Explicit recovered/generated/legacy reachability classification and teaching-snippet gaps |

The engineering reference intentionally does not repeat the whole farming
catalog or prescribe a farming game. Six plots, crop names, stock/quest counts,
rarity multipliers, offline coefficients, scheduler rates and product IDs remain
snapshot facts or teaching choices, not reusable requirements.

## Product and live-operations additions

These are creator-derived hypotheses and production choices, not Roblox ranking
rules or promises of virality:

- **Make the fantasy inhabitable.** State the emotional role and a concrete
  “what if?” that the prototype actually lets the player perform. Packaging,
  spawn and first action should deliver the same promise.
- **Give onboarding a reason to care.** A brief relevant scene or environmental
  situation may establish stakes before instruction. Teach one mechanic through
  its real action and consequence at a time. Tutorial completion alone does not
  establish understanding or desire to return.
- **Make friends change the experience.** A shared goal, complementary roles,
  rivalry or player-made story should create useful interaction. Merely placing
  friends in the same server is not a social loop. Observe whether players have
  moments they choose to share; do not assume a dramatic event guarantees growth.
- **Separate urgent patches from planned content.** Critical bugs, exploits and
  harmful friction need their own response path. Planned updates should name a
  player problem, measurable hypothesis, sustainable scope and rollback.
- **Triangulate before prioritizing.** Combine player reports/observations, cohort
  and funnel data, and comparable competitor behavior. Engaged core players
  provide valuable test evidence but do not alone decide the roadmap. Watch
  ordinary recordings or sessions for hesitation and misunderstanding that a
  polished showcase hides.
- **Protect the valued loop.** Compare new-player needs, core-player expectations,
  fairness and economy health. Choose a cadence the team can test and sustain.
  Do not transplant a speaker's weekly schedule or revenue into the plan.

The existing growth notes already cover metric hypotheses, packaging/loop fit,
controlled acquisition, meaningful choice and monetization alongside retention.
Keep them; add these missing decision criteria where relevant.

## Broader UI construction findings

The workspace's 2026-10-01 guide describes seven StarterGui roots and six supplied
reference images; the plugin's 2026-09-29/30 capture describes three roots. They have
different scope, dates and some root naming. Do not merge their trees, measured
properties or counts as though they were one capture.

Choose the visual construction that serves the requested screen:

| Family | Useful construction | Inspection decision |
| --- | --- | --- |
| Angular/translucent | Plain body, readable outlines, image decoration and editable content | Preserve background transparency and intended geometry; a tilted montage is not proof an interactive panel is rotated |
| Glossy native surface | Frames, matched corners, inner/outer borders, restrained gradient/texture, illustrated icon | Measure stroke mode and rendered result together; fixed pixels and scaled thickness differ |
| Illustrated irregular shell | Separate fitted aura/body art with native text/actions over it | Preserve transparent margins and intended overflow while clipping scrolling content separately |

A rectangular layout parent may support an irregular silhouette without baking
the full shop into one image. Keep changing prices, names, timers, quantities,
readiness and unavailable reasons editable. Synchronize foreground/shadow/outline
labels after translation or data changes. Use actual source margins/rendering mode
when diagnosing small icons, giant studs or clipped auras; do not invent source
dimensions or SliceCenter values from a screenshot.

Respect parent-relative coordinates. A very large local scale may be sensible
under a tiny parent and wrong under a full-screen layer. Distinguish requested size,
constraints/layout and resolved geometry. Duplicate sibling names require a
capture traversal ID or an explicit disambiguation, not an ambiguous dot path.

The larger study records empty ViewportFrame placeholders and several roots
without descendant LocalScripts. A displayed Buy, Ready, Watch, wheel or reward
state does not establish its server/controller integration. The source's mouse
hover/tween behavior is style evidence; production adds accessible activation,
focus/Back, stable hit targets, interruption and authoritative pending/results.

The plugin already contains many of these implementation safeguards. The new
contribution is selection among construction families and accurate evidence
interpretation, not another universal theme or mandatory green/red palette.
Reference art/asset IDs do not establish permission or destination access.

## Stale or unsafe material to keep bounded

| Material | Use-time treatment |
| --- | --- |
| Recovered place source and malformed expressions | Snapshot observations only; prove current reachability and reimplement the needed behavior independently |
| Broad profile broadcasts, arbitrary Instance batches, Tool-name identity | Preserve the described mechanic; use owner/public projections and stable authoritative records with full command validation |
| Purchase acknowledgment on successful pcall, ephemeral paid targets, purchase-triggered punishment | Require actual durable idempotent value and recovery; no penalty for absent/cancelled/failed entitlement verification |
| Positional save tuples, split stores, save-on-leave-only flows | Define versions, session/concurrency policy, checkpoints and partial-write recovery |
| Clean-room snippets calling project-defined Update/Transfer/grant methods | Review the adapter's atomicity, durability, retries and side effects; syntax parsing is not behavior/security proof |
| Global RNG reseeding and arbitrary seed mixing | Independent/versioned streams with deterministic reconstruction and tested distributions |
| Exact-boundary polling, permanent compounded buffs, multiple Lighting writers | Due-work/epoch/ledger/composition contracts; measure target cost |
| Transcript discovery, beta/audience/advertising thresholds, metric definitions and revenue figures | Source claims; check current official documentation and actual account/engine context before decisions |
| UI asset access, newer stroke/inset/input APIs and hardware suitability | Verify target support/rights and separately test layout, actual controls and device cost |

The current-platform map already records conflicting receipt documentation,
changing feature states and API scopes. Refresh the exact relevant source at use
time; do not install a vintage ProfileService/network version or choose a receipt
API just because the farming snapshot used it. Record URL, check date, engine/
account context, changed guidance and the scenario rerun. This audit performed no
new current-platform verification.

## Compact source manifest

Original paths below are provenance identifiers relative to RobloxStudioGames.
They are not plugin dependencies or promises that the original workspace is
installed. Useful guidance is included here or in linked plugin references.

| Source group reviewed | Exact workspace documents | Scope |
| --- | --- | --- |
| Farming intake | `knowledge/growagarden-research/README.md`; `_meta/methodology-and-limitations.md`; `_meta/coverage-checklist.md` | Full text; 2026-08-07 read-only Edit research, recovered-source warnings, historically syntax-parsed teaching examples |
| Farming architecture | `architecture/overview.md`, `initialization-and-dependencies.md`, `state-and-data-flow.md`, `client-server-boundary.md` | All four full text; bootstrap, state planes, private broadcast and command validation |
| Farming engineering | `engineering/security-and-trust-audit.md`, `persistence-and-data-safety.md`, `performance-and-lifecycle.md`, `reusable-patterns.md` | All four full text, including snippets; structural risks and independent designs |
| Farming mechanics | `mechanics/farming-core-loop.md`, `growth-harvest-and-offline-progress.md`, `economy-shops-and-stock.md`, `mutations-weather-and-variants.md`, `inventory-tools-and-gear.md`, `quests-rewards-and-session-retention.md`, `pets.md`, `social-gifting-and-stealing.md`, `monetization.md`, `onboarding-ui-and-live-events.md` | All ten full text; useful contracts separated from constants, defects and incomplete systems |
| Farming blueprints | `replication-guides/farming-system-blueprint.md`, `data-and-remote-blueprint.md`, `weather-mutation-blueprint.md`, `economy-and-retention-blueprint.md` | All four full text; service/record/transaction proposals, not drop-in code |
| Farming catalogs | `catalogs/place-inventory.md`, `script-and-module-map.md`, `remotes.md`, `plants-gear-and-economy-data.md`, `provenance-and-legacy-map.md` | All five full text; duplicate/reachable/generated/legacy classification and catalog boundaries |
| Transcript comparison | `knowledge/roblox_games/00_README_AND_TOPIC_MAP.md`; mapped files 01–11 plus `game_design_seminar_notes.md` | Thirteen complete text comparisons to growth refs; selected design/onboarding/discovery notes and all differing additions inspected |
| Later live operations | `knowledge/roblox_games/12_LIVE_OPS_AND_COMMUNITY_FEEDBACK.md` | Full text; creator working model, not policy |
| Broader UI | `knowledge/ui-reference/CARTOONY_ROBLOX_UI_GUIDE.md` | Full 673-line guide; guide's reported source/image observations and recipes, not a fresh full raw-catalog or six-image audit |

Farming subpaths in the manifest share the prefix
`knowledge/growagarden-research/`. Planning/scaffold files under `_meta/`,
raw transcripts, raw recovered place scripts, full UI property catalogs and
asset registers were not used as new implementation material.

Mapped growth files already identical after newline normalization:
`market-research.md`, `discovery-launch.md`, `packaging-ctr.md`,
`monetization.md`, `production-hiring.md`, `viral-growth.md`,
`ai-development.md` and `design-seminar-notes.md`.
The five differing targets are `overview.md`, `game-design.md`,
`onboarding-retention.md`, `checklist.md` and `source-summaries.md`.

Plugin comparison included engineering's architecture/networking/data-store/
community-technique references, design's growth/liveops/analytics/monetization
topics, the current-platform map, and UI's experience-pattern, interface and
simulator guides. No new claim of a full audit of every bundled reference is made.

## Supplemental project production records

These workspace records were read for reusable integration lessons. Their Studio
results are historical reports and were not repeated for this plugin update.

| Workspace record | Reusable decision | Evidence limit |
| --- | --- | --- |
| `projects/stud-valley/README.md` | Choose a visual medium deliberately; a composed block-and-stud environment can be finished art. Preserve original template state and use bounded/idempotent builders. | Anchored-part/stud assertions and a walked bridge/stair/skywalk route answer different questions; the record leaves device performance unmeasured. |
| `projects/cartoon-shop-ui/README.md`; `reference-shop/README.md` beneath that project | Separate installed editable shell, generated/catalog content, layout and controller ownership. Verify both preview and source-only bootstrap, rapid reopen, modal focus and the final scrolling action. | Unavailable sample products do not establish commerce; emulated fitting and blocked reserved-key input do not establish physical touch/gamepad behavior. |
| `projects/curse-clash/README.md`; `tests/validation-results.md` beneath that project | Test native reset/death, ring-out, respawn camera membership, one-way collision and stun-to-normal-control transitions. Keep temporary test hooks isolated and restore production source. | Same-function controlled fixtures are useful regression evidence; they are not ordinary progression, public networking, physical-device performance or mature balance proof. |
| `projects/monkeyfarm/README.md` | Identify the actual configured Rojo project before giving placement/build instructions. | Its generated setup README supplies no new runtime, visual or persistence verdict. |

The workspace's `CODEX_CREATIVE_DIRECTION.md`, `CODEX_ART_DIRECTION.md` and
`ANIME_BROS_LESSONS.md` provide the presentation priority behind the production
guides: choose fitting identity, deliver authored detail, inspect the actual
experience, and refine concrete mismatches. They transfer a method rather than a
fixed style, private reasoning, asset license or quality guarantee.

See [preview/bootstrap guidance](../../skills/rodexbot-ui/references/production/workspace-patterns.md)
and the [production guide index](../production-guide.md) for the packaged instructions.

## Candidate independent forward tests

Give each evaluator only the revised skill/reference, request and minimum
fixture; withhold this audit's conclusions. Compare observable output with a
separately defined acceptance rubric. These prompts are candidates, not executed
tests:

1. **Persistent production:** “Our existing server has item IDs, plots, two crop
   strategies and a profile adapter. Design bounded offline catch-up, temporary
   growth buffs and reconnect behavior. Explain the minimum changes and failure
   handling. Use the supplied adapter contracts; do not use Studio or live stores.”
2. **Gift and paid target:** “Review this small fixture where a gift moves an item
   across two profiles and a paid action targets a disappearing world object.
   Produce a repair plan and isolated test cases. No purchases, publishing or
   live data access are authorized.”
3. **UI adaptation:** “Use the supplied image/hierarchy notes to plan an original
   angular shop and an irregular-shell reward modal for a narrow phone and
   controller. Specify which parts are native, editable or art, and what evidence
   still needs testing. Do not reproduce source assets.”
4. **Update choice:** “Players complete our tutorial but leave before the first
   meaningful goal. Feedback requests a large new feature; two ordinary recordings
   and cohort data are supplied. Propose one scoped update, an urgent-patch rule,
   a measurement plan and rollback. Do not claim a discovery or revenue guarantee.”
