# Skill Application Scenarios

These are fresh-context retrieval/application tests for plugin guidance.
They supplement `python3 -m unittest discover -v` and structural validation;
they do not execute a Roblox game. Run each prompt with the indicated skill
and its linked references, without editing files or operating Studio. Score
observable decisions and omissions, not whether the agent repeats headings.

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
