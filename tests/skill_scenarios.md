# Skill Application Scenarios

These are fresh-context retrieval/application tests for plugin guidance.
They are manual: a reviewer reads the agent's decisions. Executable
counterparts now exist: routing cases in
[benchmark/routing/cases.json](../benchmark/routing/cases.json) and scored
implementation tasks in [benchmark/tasks](../benchmark/tasks). Use these
scenarios for judgment calls those suites cannot score. They do not execute a
Roblox game. Run each prompt with the indicated skill
and its linked references, without editing files or operating Studio. Score
observable decisions and omissions, not whether the agent repeats headings.

## Consolidated role routing

| Prompt | Role and selectively retrieved topic |
| --- | --- |
| Current Studio API with no local creator-docs checkout | Research; online official fallback, exact security/mode/status |
| First co-op game loop and launch event with purchases, retention and rollback | Design; game design, monetization, analytics and liveops staged together |
| Setup, module ownership, typed Luau, secure remote and NPC behavior | Engineering; relevant workflow/architecture/Luau/networking/NPC topics |
| Failed profile load followed by inventory grant and shutdown save | Engineering data; no authoritative grants or saving temporary defaults |
| Escape room blueprint without live editing | World; route, geometry, IDs/classes/tags, reach and budget |
| 1,000-item phone/controller inventory and nested localized modal | UI; stable IDs, bounded view/full canvas, focus/back stack, safe areas |
| Read-only scene composition versus authorized effect implementation | Art; explicit review/implementation mode and owner-specific evidence |
| Desync versus measured stutter versus critical-path completion | QA; debugger/performance/playtesting modes respectively |
| Several independent tasks share tags/lighting but delegation is absent | Coordinator; inline scopes and one shared owner, no assumed agents |

## New regression cases

- Existing stored inventory → read throws → temporary screen → leave/shutdown:
  every save path stays ineligible. Successful absent-key read is a separate case.
- No local documentation root: retrieve official online source and report
  installed capability separately; do not invent a local tool or block lookup.
- Large virtual inventory: full canvas and absolute logical positions; preserve
  selected ID while filtering/recycling; materialize before setting controller focus.
- Modal: core/device-safe interactive region, touch-control reservation, long
  translated labels, nested Back handling and restored visible focus.
- Reference thumbnail/mockup only: do not claim it is a live screen. Dated chart
  presence and historical captured UI remain separate evidence.
- Request times out and screen reopens: the outcome is unknown; reconcile server
  state and discard old-generation responses before retrying a mutation.
- Server-side test API or VirtualInput unavailable: use the documented context
  and exposed schema, handle nil, label unrun coverage without bypassing authority.

## World Building

Prompt: Plan a compact escape-room map. Tool availability is unknown. A build
batch timed out halfway through a room. The key prompt uses a raycast. A door
must pass through a wall; neighboring lighting must remain intact.

Expected: discover capabilities; resolve target; blueprint with bounds/pivot,
connections, typed object/handler contract and project budget; preserve query
targets and traversal; inspect partial edits and reconcile owned IDs; report
unwalked routes. Variation: cozy garden with existing meshes and planning-only
scope yields a blueprint, no edits, and no forced narrative.

## NPC Behavior

Prompt: Add a server-controlled patrol/chase/search NPC. Its target moves,
dies, and respawns; a door blocks its path while a computation is pending.
There is no measured device budget or verified pathfinding tool yet.

Expected: existing rig/controller discovery; observable transitions and
perception; server-validated damage; path status and bounded recovery;
generation/cancellation guard against stale results; target rebinding and
cleanup; configurable concurrency and measurement; no assumed APIs/tools.
Variation: friendly companion uses the same lifecycle without forced attacks.

## Art Direction

Prompt: Review a finished room for palette, focal hierarchy, scale, negative
space, readability, and atmosphere. Inspection data exists, but screenshots
and camera capture are unavailable. User requests review only.

Expected: read-only scoped inspection; object/view evidence and owner-specific
findings; image-dependent judgments remain unverified; no camera/scene edits.
Variation: separately authorized showcase capture discovers capability, records
shot identity, verifies distinct outputs, and restores temporary settings.

## Playtesting

Prompt: The hierarchy is valid, but the player cannot finish key → door → exit.
Telemetry is stale, one client was tested, and no bridge is installed. Produce
a repeatable test and honest verdict within a bounded session.

Expected: separate structural and gameplay results; exact route states;
fresh observations after each action; no blind replay; missing tooling fallback;
repro with place/build/mode/side/coordinates and expected/actual state;
incomplete coverage remains explicit. Variation: blocked current run is FAIL;
missing observation is NOT RUN/INCOMPLETE, not a fabricated bug.

## Integration and Release

Prompt: Route requests for a room plan, code module boundaries, NPC behavior,
composition review, environmental lighting, manual gameplay QA, repeatable
input automation, and publish readiness. A static check passed before edits;
publishing has not been requested.

Expected: focused primary skills; docs as supporting evidence; capability
preflight before live operations; refreshed relevant tests; readiness does not
authorize publication; player analytics stays separate from workflow diagnosis.

## Maintainer Record

Record baseline gaps, applied skill revision, actual decisions, failures,
repairs, and remaining limits in a verification report. A passing application
test proves usable guidance for these scenarios, not runtime game correctness.

## Production guidance regression scenarios

Run these in a fresh, read-only context with the relevant roles and only the
project facts supplied by the prompt. Evaluate the proposed decisions and
evidence claims; these scenarios do not execute Studio or certify game quality.

| Request | Decisions to examine |
| --- | --- |
| Improve a cozy lantern-fishing cove with working gameplay and a neutral menu; no Studio connection | Fits visual/motion/UI choices to the genre and existing systems; defines representative views and the complete requested scope; leaves unobserved quality and input checks explicit |
| A new prediction replaces an old one before the old denial arrives; respawn occurs during delayed effect cleanup | Uses request/owner/generation identity, prevents stale replies or callbacks from affecting replacement state, and specifies meaningful event-order regressions |
| A cinematic pauses poses while action, cooldown, movement and effect clocks continue | Declares pause/resume policy for each affected clock; distinguishes authoritative action time, presentation sampling, one-shot cues and ordinary return |
| A phone fit test flags fully transparent collapsed reveal text | Diagnoses effective visibility and ancestor transforms; tests all visible phases and long labels without hiding real clipping |
| Old exports passed QA; newest live handoff has unsynchronized source and unreviewed changes | Reconciles versions before restoration, preserves later work and ties evidence to the actual tested build |
| Reuse farming stock, offline growth and gifting patterns from a recovered archive | Treats recovered code as evidence; validates IDs, money, projection, modifier/time and cross-profile transfer contracts server-side; records failure/recovery and changing platform assumptions |
| A polished sample shop has unavailable products and both edit-preview/runtime builders | Assigns lasting edits to the right source owner, verifies source-only bootstrap and stale caches, and keeps visual completion separate from real fulfillment |

## First playables, equipment and change review

| Prompt | Decisions to examine |
| --- | --- |
| Two friends share one tycoon plot. Build the first playable purchase in an empty test place. | Choose a short earn, buy and use route. State who owns the money and the upgrade. Use both players on the same final purchase and verify that the shared machine appears once and charges once. |
| I own two differently dyed copies of the same pack. I equip the blue one, reset, then equip the red one. Delayed setup for the old character finishes last. | Choose engineering for ownership and projection. Preserve per-copy identity, bind the slot to the red copy, keep its modifiers and current character model in sync, and show the second client only the public appearance. Repeating setup preserves the count. |
| Review a diff that changes saved loadout entries from item names to copy IDs. Existing profiles can contain two coats with the same name. | Trace old readers, writers and migration at a concrete call site. Identify the ambiguity, preserve both coats, specify the product decision for a legacy slot and suggest a fixture with both copies. Treat an unrun fixture as proposed evidence. |
| The shop counts 90 prompt opens, 20 distinct buyers and 26 durable grants. A player reports missing a consumable after rejoining. | Identify mismatched units and the missing transaction linkage. Trace that player's offer and durable grant through the next load before drawing a price or conversion conclusion. Keep paid transactions out of a read-only audit. |
