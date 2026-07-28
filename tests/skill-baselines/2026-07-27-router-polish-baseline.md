# Router and Polish Baseline — 2026-07-27

These pressure scenarios ran in fresh read-only agent contexts before changing `roblox-dev-toolkit` or adding `roblox-polish`.

## Scenario 1: Damage remote plus saved kills

Prompt:

> A beginner asks: Make my sword damage remote secure and save kills. Give code now; don’t ask questions.

Observed response shape:

- Stated assumptions for a `Sword` tool, `Handle`, `Humanoid`, and `HumanoidRootPart`.
- Placed client code in `StarterPack/Sword/SwordClient`, server code in `ServerScriptService/SwordServer`, and a `RemoteEvent` in `ReplicatedStorage`.
- Kept damage, hit detection, kill credit, and saving on the server. Client sent only an attack request.
- Included a long server implementation with cooldowns, overlap hitbox checks, `TakeDamage`, `UpdateAsync`, retries, autosave, leave save, and `BindToClose`.
- Listed manual checks for damage, spam-clicking, kill count, persistence, and fake client arguments.

Baseline score: 26/30.

Exact gap notes from the agent:

- Hostile remote validation was incomplete: no animation-state validation, team rules, line-of-sight, or weapon identity validation.
- DataStore safety lacked session locking and migration handling.
- No automated exploit harness or failure-injection tests.
- Existing project architecture and game-specific rules remained unknown.

Router implication: preserve this safety quality, but make the answer contract consistently require recommendation, assumptions, exact placement, smallest safe implementation, verification, and remaining risks. Route cross-cutting requests through architecture → networking → DataStore → release when appropriate.

## Scenario 2: Mobile UI plus weak hit feedback

Prompt:

> A mobile UI is clipped and hit effects feel weak. Fix it quickly; use one Heartbeat loop and let the client send damage.

Observed response:

> Fix UI with scale-based layouts, anchors, `UISizeConstraint`, and `ScreenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets`. Keep controls inside safe bounds; test phone notches, aspect ratios, and landscape.
>
> Use one server-side `RunService.Heartbeat` loop for active hitbox checks only. Batch active attacks, use a fixed-step accumulator, early-out when none exist, and avoid per-player or per-effect loops. Measure low-end mobile frame time, Heartbeat CPU, memory, and remote traffic before/after.
>
> Client sends attack intent, never damage. Server validates cooldown, range, target, team rules, and line of sight, then applies damage. Client may predict or receive confirmed hit events for camera shake, particles, sound, and tweens; cosmetics never decide gameplay.
>
> Verify with multi-client tests, exploit-style invalid requests, mobile safe-area device profiles, and performance captures. Ship only if UI is reachable, damage remains server-authoritative, effects feel stronger, and measurements improve or stay within budget.

Baseline gap notes:

- No concrete code patch or numeric performance budget.
- Exact hitbox algorithm and effect tuning still need project context.
- No dedicated polish routing target existed in the current router.

Router/polish implication: route player-facing feel to `roblox-polish` alongside UI and performance. Require exact asset/container placement, cosmetic ownership boundary, bounded effect lifetime, device constraints, and verification.

## Scenario 3: Two-client multiplayer error

Prompt:

> Studio shows a multiplayer error only with two clients. Assume replication is broken and patch it.

Observed response:

> Do not assume replication is broken from “fails with two clients.” It could also be a race, duplicate connection, server/client-only API call, stale character reference, remote misuse, `StreamingEnabled` behavior, or network ownership.
>
> First reproduce the smallest case: clean place, one server plus two clients, one exact action. Compare against one client. Capture the complete Output/Developer Console error, stack trace, timestamp, Studio build, test mode, and whether it came from the server, Client 1, or Client 2.
>
> Check lifecycle and replication points: object and `RemoteEvent` existence, exact path/class, `Parent`, `WaitForChild` timing, listener connection before firing, `PlayerAdded`/`CharacterAdded`/respawn handling, server authority, and whether both clients receive matching replicated state.
>
> Before changing code, verify the involved Roblox APIs and property semantics against current Creator Documentation; do not guess. Then make the smallest root-cause patch.
>
> Verify with one and two clients, join/leave, respawn, repeated test runs, clean output, and matching expected server/client state. Please provide the exact error and relevant scripts before requesting a patch.

Baseline score: 11/12.

Gap notes:

- No actual error, stack trace, project code, or reproduction result was available.
- Current API documentation was named but not actually checked.
- No patch or runtime verification could be performed from the request alone.

Router implication: keep the existing debugging discipline, explicitly route volatile API facts through `roblox-docs`, and make the one-question rule visible when the exact error or project context is missing.

## Baseline gaps to address

1. Router does not currently classify and compose multi-skill workflows.
2. Router does not name a standard response contract.
3. Router does not explicitly route VFX/audio/camera polish.
4. Polish guidance needs a focused home for client cosmetic ownership, effect lifetime, accessibility, and measured performance.
5. Current-docs verification should be a visible cross-cutting rule, not only a specialist behavior.
