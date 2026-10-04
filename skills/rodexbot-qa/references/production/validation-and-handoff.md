# Validation and handoff

Use this guide when integrating Roblox work or judging its completion. Adapt the checks to the feature's player-facing promise, architecture, devices, and release scope. Tests should answer meaningful questions rather than mirror the implementation.

The examples below are historical evidence from two distinct passes. This documentation review read their files and captures; it did not rerun their Studio tests, import their assets, save a place, or publish. See [the exhaustive review ledger](../../../../docs/research/anime-bros/REVIVAL_AND_ULTIMATES_REVIEW.md).

## Establish the contract

Collect the correct project/place, current source and scene ownership, feature brief, relevant user instructions, required player route, input modes, persistence/authority requirements, acceptance criteria, and restoration state.

Before parallel or modular work, agree on:

- Each owner's paths, scene objects, interface, events, and allowed mutations.
- Existing entry points and modules to extend.
- Who owns gameplay legality and state; who owns presentation and input.
- Shared timing or state needed across modules.
- Integration order, dependencies, temporary fixtures, and removal criteria.
- The evidence each owner will deliver and the final reviewer responsible for the combined experience.

Preserve public interfaces unless an agreed change is required. Review the final behavior across module seams, not just each isolated module.

**Source example — bounded ownership.** The revival plan split world/scenery, UI, combat/animation, and root integration while retaining the UI constructor, update function, and preference controls (`revival/PLAN.md:10–14`). The separate ultimate pass retained the R15 Smash architecture, inserted its director after the existing camera update, and assigned title/effect ownership explicitly (`ultimate-push/src/StarterPlayer.StarterPlayerScripts.SmashClient.luau`; `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau:1–3,230–283`). Port the ownership method, not the module names.

## Build an evidence matrix

For every acceptance criterion, state the evidence needed, setup, expected observation, and limitation. Keep these evidence types distinct:

| Evidence | What it can establish | What it does not establish by itself |
| --- | --- | --- |
| Full source inspection | Implemented branches, contracts, dependency and cleanup paths | Runtime execution or exploit resistance |
| Source mirror comparison | Checked source bodies match the named snapshot under stated normalization | Complete place backup, assets, live deployment |
| Syntax/compile check | Checked source parses under the named tool/context | Behavior, service availability, integration |
| Isolated fixture assertions | Named behavior under controlled inputs and state | Normal progression, complete player experience |
| Normal player route | Observed route and actions in that session | Every roster/device/network case |
| Multiple Studio clients | The specified client/server synchronization and replication cases | Public-server latency or a human usability verdict |
| Screenshot critique | Composition and visible state in that captured view | Continuous motion, audio, input feel, sustained performance |
| Device emulation | Tested viewport/layout or specific emulated events | Physical touch ergonomics or device performance |
| Preload/playback state | Content loading and observed playback lifecycle | Audible balance, comfort, or mix quality |
| Measured performance | Named metrics, duration, scene/load/device conditions | Unmeasured hardware, load, or scenarios |
| Save/publish confirmation | Verified artifact or deployed target and operation | Earlier intended or attempted operations |

Name fixture-driven, staged, natural, and emulated evidence plainly. Keep historical assertions dated and attributed to their records. Mark a missing check as unverified; a wrong test setup as harness failure; a test attempted in the wrong phase as inconclusive.

**Source example — honest setup failure.** A recovery fixture supplied Vector2 values to a Vector3 simulation. The historical record identifies the harness error, its correction, and earlier attempts after Results as inconclusive (`revival/VALIDATION.md:29`). It does not count those attempts as passes.

## Validate in a useful order

1. **Inspect source and integration.** Confirm the final entry points use the intended modules and retain authority, interface, and cleanup contracts. Inspect archived installers and fixtures as text before deciding whether they are appropriate to run in a separately authorized implementation task.
2. **Check source validity and mirrors.** Use the project's available checks. Compare final source to the named target/export with explicit normalization. A successful compile check alone cannot prove gameplay.
3. **Test focused rules and boundaries.** Exercise invalid types, nonfinite/out-of-range values, illegal transitions, permissions/ownership, rate limits, interruption, duplicate events, and lifecycle cleanup where relevant.
4. **Test integration under controlled state.** Verify modules agree on action identity, timing, actor position, handoff, presentation ownership, UI state, and resource cleanup. Include late events and cancellation.
5. **Exercise the ordinary player route.** Use actual controls through entry, selection/onboarding, feature activation, outcome, retry/rematch, and exit as relevant. Verify temporary shortcuts are not required.
6. **Test relevant clients and devices.** Include replication and state synchronization with more than one client for multiplayer changes. Check supported input methods, small layouts, user preferences, and actual devices where acceptance needs them.
7. **Critique rendered output and motion.** Inspect representative ordinary views plus demanding cases. Use video or direct observation when continuous motion matters; listen when audio quality matters.
8. **Measure performance where needed.** Record device, quality setting, load, duration, metrics, and worst case. Counters and bounded lifetimes help diagnose costs but do not replace measurements.
9. **Remove temporary helpers and recheck.** Start a fresh ordinary session, check client/server logs and final ownership, and confirm the runtime entry point has no test hooks.
10. **Record completion and open gates.** Report the evidence, exact revision/place, known limitations, restoration state, and next owner. Save and publish only within the authorized scope and confirm the outcome separately.

When reproducing platform-dependent tests later, verify the then-current official documentation for the relevant API and tool. The archive's URLs and successful historical use are not a guarantee of current compatibility.

## Validate authority and presentation separately

Server-owned rules should determine rewards, purchases, inventory, progression, damage, meter, cooldowns, and valid state transitions. Validate client request shape, finite/ranged values, permissions, ownership, legality, and frequency. Client presentation should consume state or bounded timing data without granting itself gameplay authority.

A cinematic, sound, animation, or UI can look correct while its authoritative result is wrong. Check both paths and their correspondence. Cosmetic actor movement, pose, and projectile geometry must not silently become damage or movement authority.

**Source example — separate meaningful proofs.** Revival fixtures covered actual spatial queries, phase deduplication, cancellation, shield handling, and crossed short attack windows, alongside separate CPU-plan and animation-clock checks (`revival/VALIDATION.md:8–11`). Live keyboard use and the normal single-player route supplied additional evidence (`revival/VALIDATION.md:19–25`). Neither set establishes the untested multi-human or device cases (`revival/VALIDATION.md:47–51`).

**Source example — deadline integration.** The ultimate pass used shared start, execute, and release times with server-owned meter and execution legality. Its two-client fixture checked meter rejection/consumption, windup, paused match time, resumption, competing presentation rejection, actor/Highlight restoration, camera handoff, title/control layout, and scene/sound cleanup (`ultimate-push/VALIDATION.md:7–12`; `ultimate-push/qa-multiplayer-server.luau:33–74`; `ultimate-push/qa-multiplayer-client.luau:25–75`). The JSON records two Studio clients; the phrase “human clients” in the historical narrative does not mean two independent human playtesters.

## Temporary fixtures need a lifecycle

A controlled fixture may set meter, damage, stocks, positions, selected characters, or match phase to reach an edge case. Label those mutations and keep them outside the production path.

- Guard the fixture to its intended test context.
- Avoid exposing production authority through a test remote.
- Record original state or create isolated disposable actors/geometry.
- Clean up on both success and failure.
- Remove fixture objects and hooks before the final ordinary run.
- Preserve fixture source as test evidence without treating it as shipping runtime.

**Source example — controlled activation.** The ultimate QA helper fills meter and positions/stuns test actors (`ultimate-push/qa-live-arena.luau:7–44`). A real G key press later reached the normal client/server input path, applied damage, and consumed meter, but the target and meter were prepared (`ultimate-push/VALIDATION.md:19`). That proves controlled integration, not earned progression or normal balance.

**Source example — cancellation exposes ownership bugs.** Revival initially left nine transient objects after cancellation, then recorded a corrected zero-object result and a bounded 100-event stress case (`revival/VALIDATION.md:12–13`). These are useful lifecycle checks; they are not a sustained frame-time benchmark.

## Critique, corrections, and evidence refresh

Review the actual player experience against the brief. State the view, issue, consequence, responsible owner, correction, and required recheck. Prioritize interaction failure and unreadability, then focal competition and motion, then polish.

Recheck after corrections that affect framing, visibility, timing, input, or cleanup. Identify evidence that predates later changes. A critique that clears specific findings does not approve every unreviewed screen, device, motion sequence, or reference comparison.

**Source example — visible correction scope.** Revival's nine images show the shared skin correction, updated portraits/subtitles, localized action feedback, staged Purple, controlled victory, and emulated phone layout. Its critic explicitly retained limits around bloom, background competition, phone detail, unviewed states, and reference parity (`revival/QA-art.md:29–51`). Later signature timing changes were not all recaptured for that critic.

**Source example — follow the latest direction.** The ultimate README records that an early isolated presentation room was replaced by staging in the actual arena (`ultimate-push/README.md:20`). Source inspection shows real-actor position following, visibility restoration, effect retargeting, and camera handoff. The resulting archive contains validation narratives and JSON, but no screenshot files in this assigned folder; this review cannot add a fresh visual verdict for that pass.

## Completion and handoff record

Deliver a concise record with:

- **Outcome:** the requested behavior and completed scope.
- **Target:** exact project/place and source revision or snapshot identity.
- **Changes:** owned paths/objects, preserved contracts, integration and meaningful tradeoffs.
- **Evidence:** check type, date, setup, observed result, and whether independently reproduced.
- **Corrections:** failed checks and fixes, plus the evidence refreshed afterward.
- **Open gates:** unverified devices, input, audio, latency, balance, performance, reference quality, or other requested criteria, with a next owner.
- **Restoration and release:** backups/export contents, confirmed local file state, temporary helper removal, live state, save/publish operation and confirmation.

A complete source export is useful, but it is not a complete place. Confirm a backup's existence and contents rather than treating an attempted save as success.

**Source example — preserve the limitation.** Revival's final 16 scripts and source snapshot exist, while its local .rbxl export is unconfirmed (`README.md:31–39`; `revival/VALIDATION.md:53`). The ultimate mirror targets another place and records no place-file save or publication (`ultimate-push/VALIDATION.md:3`). Do not combine them into a single saved or published build.

For art-specific inputs, quarantine, composition critique, and scene handoffs, use [world composition and assets](../../../rodexbot-world/references/production/world-composition-and-assets.md).