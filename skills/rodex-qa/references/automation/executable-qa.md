# Executable QA

Commands run from the repository root (`python3 scripts/qa.py <check>`). Each
check prints PASS, FAIL or SKIP. A skipped check is unrun coverage, not a pass.

| Check | Runs | Establishes | Does not establish |
| --- | --- | --- | --- |
| `fmt` | StyLua 2.5.2 | Consistent formatting | Behavior |
| `lint` | selene 0.31.0 (Roblox std) | No undefined globals, shadowed bugs or deprecated std members | Engine semantics |
| `types` | `luau-analyze` 0.736 strict, both solvers, Roblox types as `any` | Luau-level type and nil errors | Roblox member names or signatures |
| `test` | Lune specs in a simulated DataModel | Logic under DataStore faults, concurrent writes, retries, shutdown, respawn, malicious remote input | Real engine timing, physics, replication, rendering |
| `build` | Lune place export plus `check_place.luau` | The project builds and scripts sit in valid containers | Gameplay |
| `mutation` | Seeded defects against the specs | The specs detect the listed defects | Defects outside the list |
| `cloud` | Open Cloud Luau execution on a saved place version | Engine behavior of the engine specs. Needs `ROBLOX_API_KEY` (place publishing and luau-execution scopes), universe and place IDs, and a test experience | Client input, devices, multi-client play |

Pure-Luau specs use `require("@harness/World")`. They create players with
`world.players.add`, fire remotes with `remote:_clientFire(player, ...)`,
inject DataStore failures with `world.backend:failNext/failWhile`, and
advance virtual time with `world:advance(seconds)`. Engine specs live in
`roblox/tests/engine/`, use only real engine APIs, and run through
`scripts/roblox_cloud_test.py` (`--dry-run` builds the place and shows the
requests without sending them).

Known simulation gaps: Lune's `Vector3` userdata compares by identity when
used as a table key, while Roblox compares by value. Signals fire
immediately (not deferred). Text, physics and animation are not simulated.
Calls to an unsimulated member fail with `HARNESS_UNSUPPORTED` and are
reported separately, never as passes.
