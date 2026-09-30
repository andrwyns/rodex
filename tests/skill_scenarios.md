# Skill Application Scenarios

These are fresh-context retrieval/application tests for plugin guidance.
They supplement `python3 -m unittest discover -v` and structural validation;
they do not execute a Roblox game. Run each prompt with the indicated skill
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
