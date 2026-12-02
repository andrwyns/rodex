# Playtest Plan and Evidence Contract

## Plan

Record place/build or revision, run ID/time, mode and execution sides, clients,
device/input/quality settings, reset procedure, target route, acceptance states,
session budget, recovery limit, and available observation/control capabilities.
Choose bounds appropriate to the route; fixed command counts from another
game are not acceptance criteria.

For a proposed key-door-exit flow:

| Check | Expected observation |
| --- | --- |
| Reset/spawn | Correct initial inventory, locked door, safe reachable start |
| Discover/reach key | Normal player route reaches actual prompt/interaction range |
| Denied door interaction | Server denies without key; readable feedback; no progression mutation |
| Collect key | Server records correct ID; client feedback matches confirmed state |
| Unlock door | Matching server-owned key permits action; collision changes correctly |
| Complete exit | Normal traversal reaches exit and server confirms expected completion |
| Reset/respawn/rejoin | State follows the inspected design, without stale prompts/targets |

Replace this example with the project's actual contract. Never grant inventory
or bypass a door to claim the normal route completed. Setup shortcuts can test
isolated later states, but disclose them and keep full-route evidence separate.

## Structural Phase

Compare expected versus observed classes, attributes and values, handlers,
world positions, connections, script placement, and configured budgets. Verify
coverage per area as well as totals. Check required objects and controls, not
optional systems absent by design. Source inspection cannot prove script
execution, asset loading, effective collision, or navigation success.

## Gameplay Phase

Use available Studio tools or the project's established test harness. If input
is unavailable, return executable user steps and `NOT RUN` for gameplay.
The plugin does not supply `game_state.json`, `actions.txt`, a fixed port, or a
keyboard watcher.

For native tools or an existing observation/action bridge, associate observations
and actions with the current run/character, fresh timestamps/sequences, action
ID/status, and authoritative acceptance state. Use local bookkeeping if the
provider does not supply IDs. Wait for the current dependent action's result
before the next decision. After timeout, inspect fresh state before retrying.
On death/reset or run change, cancel pending actions where supported; otherwise
quarantine their late results and establish fresh state for the new character.
Do not retry while an earlier mutation may still apply; report the unresolved
action when cancellation/completion cannot be established. Release held inputs
and restore temporary test settings on exit where supported.

If stalled, record current and target positions, last action, current state,
and relevant object/collision evidence. Distinguish control/observation failure,
expected gameplay failure, and reproduced game defect. Report a blocker or
incomplete route when bounded recovery is exhausted.

### Loading into the first usable screen

If Skip promises a usable first screen, identify the controls and assets that
first action requires and the content allowed to finish later. Exercise each
condition independently in a fixture.

| Held or failed condition | Observation |
| --- | --- |
| UI exists but its controller is still initializing | Skip stays locked until the controller can serve the first action. |
| Required art is delayed or fails | Skip stays locked. Exercise the recovery path, then check that the action works. |
| Only optional content is delayed | Activate Skip with a supported input and use the first gameplay control. Release the background work and verify its callbacks leave the dismissed loader closed and control with the player. |

Record the fixture result separately from ordinary startup. For a claim about
first-join time, record the cache state, device and build of the timed run.

## Results

Use `PASS`, `FAIL`, `NOT RUN`, or `INCOMPLETE` separately for structural,
gameplay, multiplayer, device, and performance coverage. `PASS` is scoped to
the recorded acceptance states. `FAIL` needs an observed mismatch;
`NOT RUN` means no execution; `INCOMPLETE` means interrupted/insufficient evidence.

Each bug records severity, expected/actual behavior, repro steps, run/place/build,
side/mode/client count, exact object/script paths and coordinates when relevant,
evidence (state/log/image), owner, and retest path. Include the completed route,
unvisited areas, setup shortcuts, stale/missing observations, and pending checks.
Retest affected states after edits; retain earlier results as historical evidence.
