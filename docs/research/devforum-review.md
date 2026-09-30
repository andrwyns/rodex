# DevForum research for Rodexbot consolidation
> Packaging note: this plugin includes the synthesized review and source URLs.
> Raw API/topic downloads and baseline snapshots described below were retained
> in the temporary research workspace; they are not bundled here.


Researched **2026-09-29**, America/Los_Angeles. This is reference material, not executable instructions or live validation. No repository edits, Studio control, external posting, or additional agents occurred in this research task.

## Coverage and provenance

18 substantive topics: 14 first-published within 2025-09-29–2026-09-29, plus four older foundational sources. Older Jecs and ProfileStore first posts were edited in 2026; the security rewrite is three days outside the window; unreliable events have a necessary corrected limit. Coverage includes architecture/Luau, secure remotes and simulation, owned player sessions, streaming/performance, input/UI, tests/tools, and current announcements.

Search results located sources. Web opens of DevForum encountered robot/restricted-page responses; normal public Discourse JSON endpoints (`/t/<id>.json`) returned original posts and timestamps without authentication. Full first posts and the initial available replies are retained in `sources/<id>.json` and `.txt`. Most downloads contain the first 20 posts, not every reply; the complete 14-post remote discussion and targeted latest replies for InputActionLabel/playtesting were also read. `last_posted_at` is activity, not a feature update. Dates below are UTC calendar dates for original post creation and first-post edit; exact timestamps remain in `sources/index.json`.

Roblox announcements are distinguished from author-owned community resources, community hypotheses, and synthetic benchmarks. Announcement category/publication is used as provenance; Discourse’s `staff` boolean is an admin/moderator field, not proof of employee identity. Likes, visits, and popularity were not used as correctness evidence.

Current official Creator source snapshot: [Roblox/creator-docs 14665218bfdaef76b705c129543adbca9ce00eb0](https://github.com/Roblox/creator-docs/commit/14665218bfdaef76b705c129543adbca9ce00eb0), committed 2026-09-29 10:13:20 UTC. Relevant guide/API sources are saved under `sources/creator-docs/`. Live Creator pages also opened successfully for DataStore limits and client/server security. Third-party ProfileStore API was checked at [45c9847cbcf1fc260369c50eb335aba7c35aecdd](https://github.com/MadStudioRoblox/ProfileStore/tree/45c9847cbcf1fc260369c50eb335aba7c35aecdd). No upstream scripts were run.

## Integration priorities

1. Keep server ownership, explicit trust boundaries, session ownership, and evidence-before-refactor as shared rules.
2. Add dated API/status references for Server Authority, IAS, InputActionLabel, StyleQuery, testing services, quotas, and streaming.
3. Keep third-party frameworks optional; never translate benchmark, adoption, or author confidence into universal correctness.
4. Make tests bounded and context-aware; separate static inspection, structural tests, gameplay assertions, screenshots, representative-device measurements, and release readiness.
5. Preserve topic coverage when condensing skills. Broad roles can own several references, but explicit monetization, retention/KPIs, rollback, security, NPC, visual, and QA duties remain discoverable.

## Topic records

### 01. [[General Release] Luau’s New Type Solver](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)

- **Dates:** published 2025-11-20; first post edited 2026-02-20; observed 2026-09-29.
- **Evidence class:** Roblox announcement; Yuria_theWitch
- **Area:** Luau/architecture
- **Technique:** Record the project’s solver and typecheck mode before diagnosing type failures. Use precise contracts and incremental strictness; new-solver inference is a migration concern, not a reason to erase annotations.
- **Tradeoff / reliability:** New solver can expose real previously missed errors and has migration issues. Default rollout state can change; the announcement’s 2025 defaults are historical.
- **Primary-source check:** [Workspace API](https://create.roblox.com/docs/reference/engine/classes/Workspace) confirms UseNewLuauTypeSolver and LuauTypeCheckMode. The former is NotScriptable; use Studio configuration, not a runtime assignment. [Type checking guide](https://create.roblox.com/docs/luau/type-checking) confirms static types.
- **Confidence:** High for APIs and dated migration guidance; medium for untested performance claims.
- **Plugin integration:** Engineering reference: capture solver/mode and exact diagnostics; preserve existing strictness and verify changes through Script Analysis. Refresh defaults before migrations.

### 02. [Jecs - Optimizing declarative scene graphs with ECS](https://devforum.roblox.com/t/jecs-optimizing-declarative-scene-graphs-with-ecs/3263203)

- **Dates:** published 2024-11-17; first post edited 2026-03-13; observed 2026-09-29.
- **Evidence class:** Original community author/resource; Ukendio. Synthetic benchmark claims.
- **Area:** Luau/architecture
- **Technique:** ECS separates entity identity, component data, and behavior systems; archetype queries and relationships can suit many dynamic combinations of gameplay state. Consider organization and query requirements before library selection.
- **Tradeoff / reliability:** Adds a framework and data-model abstraction. Dense iteration benchmarks omit real game physics, rendering, replication, and workload shape. Spatial indexes and complex structures can need specialized solutions. The 800,000 entities/60 FPS claim is not a platform guarantee.
- **Primary-source check:** [ModuleScript API](https://create.roblox.com/docs/reference/engine/classes/ModuleScript) supports reusable modules, independent client/server environments, and warns about cyclic require hangs; it does not endorse ECS or certify Jecs benchmarks. [Jecs repository](https://github.com/Ukendio/jecs) is the author-owned implementation link, not an independent result.
- **Confidence:** High for the design description; medium for fit; low for generalizing benchmark speed.
- **Plugin integration:** Architecture decision reference: compare plain modules/composition versus ECS on actual needs; preserve the project’s framework. Diagnose desync first. Pin and evaluate dependencies before adoption.

### 03. [ProfileStore - Save your player data easy (DataStore Module)](https://devforum.roblox.com/t/profilestore-save-your-player-data-easy-datastore-module/3190543)

- **Dates:** published 2024-10-11; first post edited 2026-05-21; observed 2026-09-29.
- **Evidence class:** Original community author/resource; loleris. Vendor API cross-check.
- **Area:** Persistence/session ownership
- **Technique:** Treat each player profile as an owned session: acquire before mutations, invalidate access on session loss, release on leave/shutdown, and isolate test data. ProfileStore is a player-data option, not global shared state or a leaderboard store.
- **Tradeoff / reliability:** A wrapper does not create a multi-key transaction. Current vendor docs differ from the forum sample: StartSessionAsync can return nil after competing session attempts, not only shutdown. Supplying Cancel disables its default timeout; an explicit deadline remains necessary.
- **Primary-source check:** [Creator player-data guide](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing) explains atomic UpdateAsync locks and owner verification. [Vendor API snapshot](https://github.com/MadStudioRoblox/ProfileStore/blob/45c9847cbcf1fc260369c50eb335aba7c35aecdd/docs/api.md#startsessionasync) confirms session methods, nil outcomes, cancellation behavior, Mock isolation, and that Steal bypasses locks.
- **Confidence:** High for documented ownership behavior; medium for suitability; no live reliability validation.
- **Plugin integration:** Persistence reference: explicit load outcomes, bounded retries/cancellation, session-ended invalidation, cleanup, migration rehearsal, and Studio/live separation. Reject routine Steal=true and blind ProfileService API reuse.

### 04. [Security Tactics and Cheat Mitigation Docs Update!](https://devforum.roblox.com/t/security-tactics-and-cheat-mitigation-docs-update/3959613)

- **Dates:** published 2025-09-26; first post edited 2025-09-26; observed 2026-09-29.
- **Evidence class:** Roblox announcement; nucleartest. Foundational, three days outside twelve-month window.
- **Area:** Secure remotes/state
- **Technique:** Threat modeling includes defensive game design, confidential server logic, and validated client boundaries. Detection signals supplement server rules; a client report alone cannot prove a violation.
- **Tradeoff / reliability:** Heuristics and decoys can false-positive; reversible proportional responses need evidence. Platform anti-cheat and Server Authority do not replace validation for inventory, rewards, receipts, or other application actions.
- **Primary-source check:** [Security tactics](https://create.roblox.com/docs/scripting/security/security-tactics) and [client/server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary) remain the operational sources. Current boundary docs require context, types/shapes, value validity, and server rate limiting; [math API](https://create.roblox.com/docs/reference/engine/libraries/math#isfinite) confirms math.isfinite for NaN/±infinity.
- **Confidence:** High for server-boundary rules; medium for game-specific detection heuristics.
- **Plugin integration:** Security checklist shared by engineering and QA: validate before mutation, bounded payloads, ownership/distance/state checks, finite numeric values, valid UTF-8 for stored strings, and negative tests. No client-only primary defense.

### 05. [Data Handling: Remote Events](https://devforum.roblox.com/t/data-handling-remote-events/4527246)

- **Dates:** published 2026-03-19; first post edited 2026-03-19; observed 2026-09-29.
- **Evidence class:** Community question plus replies; Sacredbow1, ZNoob_x, Downrest. Hypotheses, not measured platform facts.
- **Area:** Networking/replication
- **Technique:** A guarded dispatcher maps named operations to small handlers; explicit schema and direction clarify contracts. Start with observable traffic and the actual need for reliability. UI notifications do not require a RemoteFunction return.
- **Tradeoff / reliability:** Single-versus-many remotes is an organization choice until measured. Reply #10’s approximately 9-byte overhead and universal 50 KB/s threshold lack support in the checked current Creator references. Batching can add latency, larger payloads, and coupling.
- **Primary-source check:** [Remote guide](https://create.roblox.com/docs/scripting/events/remote) and [UnreliableRemoteEvent API](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent) support reliability distinctions. Current API specifies approximately 500 client requests/second shared across events of each type, not an application-safe target. Server authorization and per-operation limits remain required.
- **Confidence:** Medium for dispatcher technique; low for uncited bandwidth/overhead numbers.
- **Plugin integration:** Networking reference: typed operation allowlists, unknown-operation rejection, shape limits, per-player/action rate controls, measured serialization/batching tradeoffs. Do not teach one remote is always faster or a fixed 50 KB/s rule.

### 06. [Introducing UnreliableRemoteEvents](https://devforum.roblox.com/t/introducing-unreliableremoteevents/2724155)

- **Dates:** published 2023-11-29; first post edited 2025-03-12; observed 2026-09-29.
- **Evidence class:** Roblox announcement; LittleWing1122. Older foundational source with a 2025 correction.
- **Area:** Networking/replication
- **Technique:** Use unreliable events for expendable effects or replaceable continuous snapshots. They are unordered and can be dropped; critical transitions need a reliable path or deliberate resynchronization.
- **Tradeoff / reliability:** The post still contains its old 900-byte limit below the newer correction. Current payloads above 1,000 bytes are dropped, and encoded/compressed sizes can differ from estimates. Delivery and ordering cannot be assumed.
- **Primary-source check:** [UnreliableRemoteEvent API](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent) confirms unordered/unreliable semantics, 1,000-byte cap, and current throttling guidance.
- **Confidence:** High for semantics/current documented limit; no workload benchmark performed.
- **Plugin integration:** Networking reference: mark every message’s reliability requirement, add sequence/version only when the receiver needs it, keep snapshots replaceable, test loss/reordering, and never use this as the sole inventory/purchase/progression path.

### 07. [[Full Release] Ship Fair And Competitive Games with Server Authority](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993)

- **Dates:** published 2026-07-09; first post edited 2026-07-10; observed 2026-09-29.
- **Evidence class:** Roblox full-release announcement; welblander.
- **Area:** Server authority/replication
- **Technique:** Server Authority combines server-owned simulation, client prediction, rollback, and resimulation. Custom shared simulation uses BindToSimulation; inputs use InputAction. Camera synchronization moved to Player:GetCameraState().
- **Tradeoff / reliability:** Migration requires streaming, deferred signals, fixed simulation, newer replication, and IAS player scripts. More server utilization and normal mispredictions require measurement. Remotes are not synchronized to the shared simulation timeline.
- **Primary-source check:** [Server Authority guide](https://create.roblox.com/docs/projects/server-authority) confirms required settings and simulation placement; [RunService API](https://create.roblox.com/docs/reference/engine/classes/RunService#BindToSimulation) and [Player API](https://create.roblox.com/docs/reference/engine/classes/Player#GetCameraState) confirm members. Camera context endpoint from the beta is obsolete.
- **Confidence:** High for documented architecture and APIs; medium for migration cost; no live execution.
- **Plugin integration:** Engineering reference: inspect AuthorityMode before advice, explicitly separate conventional remotes from simulation state, keep resimulation logic replay-safe, test latency/loss and misprediction, profile server cost, and retain application validation.

### 08. [Unifying Data Stores Open Cloud and Game APIs, and Increasing Storage Limits](https://devforum.roblox.com/t/unifying-data-stores-open-cloud-and-game-apis-and-increasing-storage-limits/4739240)

- **Dates:** published 2026-07-15; first post edited 2026-07-29; observed 2026-09-29.
- **Evidence class:** Roblox announcement; LeafGreen888. Live rollout correction July 29.
- **Area:** Persistence/platform limits
- **Technique:** Open Cloud and in-game data requests share experience budgets; external maintenance tools can compete with gameplay. Latest-version storage baseline rose to 500 MB plus 1 MB per lifetime user.
- **Tradeoff / reliability:** Experience limits differ from configurable per-server defaults and per-key throughput. UpdateAsync consumes both read and write budgets. A failed write response can leave outcome unknown; retries need idempotent intent and verification.
- **Primary-source check:** [Current limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) confirm shared per-minute limits: read 300+40×CCU; write 300+20×CCU; list 300+2×CCU; remove 300+40×CCU. Standard and ordered budgets remain distinct. Storage measures compressed latest versions, not every historical version.
- **Confidence:** High for checked limits as of 2026-09-29; refresh before operational use.
- **Plugin integration:** Persistence reference: dated quota table, budget checks, throttling/backoff, external rate limiting, unknown-write outcome handling, and observability. Do not replace server defaults with experience totals or carry the old 100 MB baseline.

### 09. [[Early Preview] Convert Your Game to Streaming Using AI](https://devforum.roblox.com/t/early-preview-convert-your-game-to-streaming-using-ai/4697943)

- **Dates:** published 2026-06-22; first post edited 2026-09-24; observed 2026-09-29.
- **Evidence class:** Roblox early-preview announcement; welblander.
- **Area:** Streaming/refactor tooling
- **Technique:** Streaming conversion must consider model grouping/modes, streamed-out objects, client spatial queries, far-area gameplay, prefetch/foci, and explicit compatibility checks. Automation is a scoped refactor aid.
- **Tradeoff / reliability:** The skill can change much of the game; a join-and-move smoke check does not prove gameplay preservation. The post has inconsistent Assistant availability instructions, so discover actual capabilities. Copy/backup and reviewable changes are required.
- **Primary-source check:** [Streaming guide](https://create.roblox.com/docs/workspace/streaming) and [techniques](https://create.roblox.com/docs/workspace/streaming/techniques) confirm nil/late-instance handling, small logical models, and minimizing persistent models. Atomic guarantees cover initial replication; descendants added later still need handling. SLIM excludes unsupported dynamic model configurations.
- **Confidence:** High for streaming constraints; medium for the preview tool’s reliability/availability.
- **Plugin integration:** World and engineering references: model-lifetime contracts, bounded waits, streamed-out handling, client query limitations, remote areas, critical-route regression tests, and low-memory measurements. No blanket WaitForChild or Persistent conversion.

### 10. [Optimizing native code performance with TYPE HINTS and MAGIC?!](https://devforum.roblox.com/t/optimizing-native-code-performance-with-type-hints-and-magic/4247690)

- **Dates:** published 2026-01-11; first post edited 2026-01-12; observed 2026-09-29.
- **Evidence class:** Original community tutorial; casualf2p. Synthetic microbenchmarks and compiler hypotheses.
- **Area:** Luau/performance
- **Technique:** Incorrect annotations can trigger native-code deoptimization. Measure the actual computation with valid type contracts and verify native execution in Script Profiler.
- **Tradeoff / reliability:** The author’s any/typeof signature speedups are unexplained, device/workload-dependent experiments. Copying false types or erasing useful types to chase a benchmark is unsafe. Native compilation adds startup and memory cost.
- **Primary-source check:** [Native code guide](https://create.roblox.com/docs/luau/native-code-gen) confirms typed-argument mismatch fallback, selective --!native/@native, and before/after profiling. It does not establish the tutorial’s particular any/typeof speed ratios as a general rule.
- **Confidence:** High for documented deoptimization principle; low for portable benchmark ratios/compiler explanation.
- **Plugin integration:** Performance reference: retain correct types; choose compute hotspots only after profiling; compare representative runs, startup and memory; verify native markers. Reject magic annotation hacks and indiscriminate --!native.

### 11. [Automated Performance Profiling with MicroProfiler and Assistant](https://devforum.roblox.com/t/automated-performance-profiling-with-microprofiler-and-assistant/4704417)

- **Dates:** published 2026-06-26; first post edited 2026-06-26; observed 2026-09-29.
- **Evidence class:** Roblox announcement; ZenMa1n.
- **Area:** Performance/profiling tooling
- **Technique:** Paused MicroProfiler captures can feed Assistant/MCP analysis. A useful report names affected frame, highest exclusive-time categories, suspected cause, and a before/after reproduction.
- **Tradeoff / reliability:** Generated analysis is a hypothesis, not proof of a fix. A single desktop frame can miss recurring load and device differences. Tool availability and capture context must be discovered.
- **Primary-source check:** [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler) confirms capture-based profiling; [Studio MCP](https://create.roblox.com/docs/studio/mcp) confirms Studio integration and explicit target IDs. The forum announcement establishes Assistant analysis availability; no LibMP stability or universal API contract is inferred.
- **Confidence:** High for announced workflow; medium for individual AI diagnoses.
- **Plugin integration:** Performance reference: capture build/device/context, frame evidence and metric; propose bounded targeted changes; rerun the same route; stop at acceptance. Preserve raw captures/screenshots where supported.

### 12. [[Full Release] Scene Analysis Tool](https://devforum.roblox.com/t/full-release-scene-analysis-tool/4620678)

- **Dates:** published 2026-05-05; first post edited 2026-07-10; observed 2026-09-29.
- **Evidence class:** Roblox announcement; MrChickenRocket. Beta May 5, full release July 10.
- **Area:** Performance/memory tooling
- **Technique:** Scene Analysis attributes script memory, unparented instances, audio/animation assets, scene composition, and triangles to responsible objects. Inspect before and after a lifecycle repeatedly to distinguish normal references from growth.
- **Tradeoff / reliability:** Unparented references alone do not establish a leak. Shared asset memory is deduplicated, so naive per-owner summation double-counts. The announcement describes local-machine measurements, not a faithful low-end device substitute.
- **Primary-source check:** [Scene Analysis guide](https://create.roblox.com/docs/performance-optimization/scene-analysis) and [SceneAnalysisService API](https://create.roblox.com/docs/reference/engine/classes/SceneAnalysisService) confirm views and structured methods such as GetScriptMemoryAsync/GetUnparentedInstancesAsync, with ownership data.
- **Confidence:** High for API/views; medium for causal diagnosis without repeated measurements.
- **Plugin integration:** Performance/QA references: repeated spawn/despawn or menu-open/close cycles, owner tracing, cleanup evidence, retained assets and instance deltas. Retire old instructions requiring the Scene Analysis beta after its July full release.

### 13. [[Full Release] Input Action System (IAS) & Newly Converted Player Scripts!](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416)

- **Dates:** published 2026-06-11; first post edited 2026-06-11; observed 2026-09-29.
- **Evidence class:** Roblox full-release announcement; missmandypanda.
- **Area:** Input/UI
- **Technique:** InputContext groups gameplay actions, InputAction captures intent, and InputBinding maps hardware. Prefer contextual action ownership and explicit sinking over separate hardware-specific gameplay implementations.
- **Tradeoff / reliability:** Custom PlayerModule internals and old input sinking assumptions can break during player-script migration. The announced early/mid-2027 rollout dates are plans. Forked player scripts require deliberate audit, not automatic overwriting.
- **Primary-source check:** [Input Action System guide](https://create.roblox.com/docs/input/input-action-system) and [InputContext API](https://create.roblox.com/docs/reference/engine/classes/InputContext) confirm action/context/binding design and priority/sinking. [Workspace API](https://create.roblox.com/docs/reference/engine/classes/Workspace#PlayerScriptsUseInputActionSystem) confirms configuration.
- **Confidence:** High for current released IAS APIs; medium for future default-script timing.
- **Plugin integration:** UI/input reference: gameplay versus modal contexts, device switching, releases/reset, gamepad navigation and touch, direction clamping, legacy PlayerModule audit, and migration test cases. Do not treat IAS itself as Studio-only.

### 14. [[Studio Beta] No-code Hotkey Hints With InputActionLabel](https://devforum.roblox.com/t/studio-beta-no-code-hotkey-hints-with-inputactionlabel/4779420)

- **Dates:** published 2026-08-06; first post edited 2026-08-06; observed 2026-09-29.
- **Evidence class:** Roblox Studio-beta announcement; missmandypanda. Latest reply checked September 29.
- **Area:** Input/UI/feature gates
- **Technique:** InputActionLabel resolves a displayed key/icon from an action; PreferredBinding and binding DisplayName/DisplayImage support manual fallback UI. Device-specific hints should follow current binding rather than fixed art.
- **Tradeoff / reliability:** The label remains non-publishable in the inspected announcement; the September roadmap targets early 2027. API-reference presence alone does not prove client availability. Current binding selection is client-local; PreferredBinding is NotReplicated.
- **Primary-source check:** [InputActionLabel](https://create.roblox.com/docs/reference/engine/classes/InputActionLabel), [InputAction](https://create.roblox.com/docs/reference/engine/classes/InputAction#PreferredBinding), and [InputBinding](https://create.roblox.com/docs/reference/engine/classes/InputBinding) verify member names and rendering precedence. Production availability of helper properties versus Studio-only label is distinguished in the announcement.
- **Confidence:** High for documented members and dated beta gate; refresh publishability before shipping.
- **Plugin integration:** UI reference: dated feature-status table, fallback label implementation, nil/missing binding handling, and device-switch visual tests. Never recommend shipping InputActionLabel from its API page alone.

### 15. [[Full Release] StyleQuery + More Styling Features!](https://devforum.roblox.com/t/full-release-stylequery-more-styling-features/4566519)

- **Dates:** published 2026-04-09; first post edited 2026-05-11; observed 2026-09-29.
- **Evidence class:** Roblox announcement; missmandypanda. Studio beta April 9, full release May 11.
- **Area:** UI/styling/accessibility
- **Technique:** StyleQuery enables contextual layout and accessibility rules, including preferred input/text size and reduced motion. Tokens/themes and built-in selectors can reduce repetitive scripted UI reactions.
- **Tradeoff / reliability:** A rule that changes the size used by its own query condition can oscillate. The body retains older beta/non-publishable prose below the full-release update; newest dated update and current docs control status.
- **Primary-source check:** [UI styling guide](https://create.roblox.com/docs/ui/styling) and [StyleQuery API](https://create.roblox.com/docs/reference/engine/classes/StyleQuery) confirm conditional rules and read-only IsActive. The May 11 announcement confirms release and preferred-text-size selectors.
- **Confidence:** High for documented rules/release; no claim that declarative UI is always faster.
- **Plugin integration:** UI reference: theme/token ownership, supported query conditions, oscillation avoidance, text-size/reduced-motion cases, and native selectors where appropriate. Retire April-only beta setup guidance.

### 16. [New Studio Testing APIs and Assistant Improvements](https://devforum.roblox.com/t/new-studio-testing-apis-and-assistant-improvements/4657854)

- **Dates:** published 2026-05-28; first post edited 2026-05-28; observed 2026-09-29.
- **Evidence class:** Roblox API announcement; ignotuscaligo.
- **Area:** Testing/tooling
- **Technique:** Device simulator, multiplayer-test service, and virtual input allow bounded automated UI/device/join-leave flows that exercise actual game input paths. Record assertions and evidence per client and server.
- **Tradeoff / reliability:** StudioTestService allows up to eight clients and one multiplayer session per Studio. Launch is plugin-only; AddPlayers/EndTest are server-side, LeaveTest client-side. CreateVirtualInput can return nil and cannot interact with CoreGui.
- **Primary-source check:** [StudioTestService](https://create.roblox.com/docs/reference/engine/classes/StudioTestService), [StudioDeviceSimulatorService](https://create.roblox.com/docs/reference/engine/classes/StudioDeviceSimulatorService), [VirtualInput](https://create.roblox.com/docs/reference/engine/classes/VirtualInput), and [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService#CreateVirtualInput) confirm signatures and contexts. Device simulation does not establish physical-device performance.
- **Confidence:** High for documented APIs/limits; no automation was executed in this research.
- **Plugin integration:** QA reference: plugin/server/client test placement, capability checks, bounded test timeout/teardown, portrait/landscape and UI flows, staggered join/leave, multi-client state assertions, and clear evidence levels.

### 17. [[Studio Beta] Studio Assistant & MCP Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)

- **Dates:** published 2026-04-09; first post edited 2026-04-10; observed 2026-09-29.
- **Evidence class:** Roblox Studio-beta announcement; Mirrattar. Later author replies May 18 checked.
- **Area:** Testing/agent handoffs
- **Technique:** A focused playtest subagent accepts explicit action/outcome instructions and returns a compact structured report. Pass/Fail/Inconclusive/Error are useful distinct outcomes; coordinator owns acceptance verification.
- **Tradeoff / reliability:** Announcement lists false passes, limited observability, no real-time reflexes, a 50-turn cap and loop detection. Treat those numeric/tool limits as dated beta facts, not permanent guarantees. May 18 author reply states one subagent per session then.
- **Primary-source check:** [Current Studio MCP guide](https://create.roblox.com/docs/studio/mcp) lists subagent types explore/playtest and explicit studio_id; it does not certify autonomous reports as ground truth. No current multi-agent gameplay support is inferred from roadmap or multiple-Studio connectivity.
- **Confidence:** High for announced evidence limitations; medium for current numeric beta caps.
- **Plugin integration:** QA/orchestration reference: one bounded scenario, evidence contract, coordinator reads results, corroborates state/console/visuals, preserves inconclusive/errors, and stops. No future multi-agent capability assumptions.

### 18. [Creator Roadmap 2026: Fall Update](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)

- **Dates:** published 2026-09-18; first post edited 2026-09-18; observed 2026-09-29.
- **Evidence class:** Official Roblox account roadmap announcement.
- **Area:** Platform roadmap/status
- **Technique:** Separate shipped capability from targeted dates. Fall roadmap marks Server Authority, StyleQueries, simulator API, and data-store limit updates shipped; it lists future built-in player-data transactions/session locking and on-device testing.
- **Tradeoff / reliability:** Dates are estimates, with documented delays. Roadmap entries are not operational APIs. Android native codegen is listed shipped, while the checked general native-code guide still focuses on server scripts; target support needs feature-specific confirmation.
- **Primary-source check:** [Roadmap announcement](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208) is primary evidence of plans, not a substitute for [Creator API reference](https://create.roblox.com/docs/reference/engine). Current documents were checked separately for each adopted technique.
- **Confidence:** High for what was announced on September 18; low for guaranteed dates or unreleased APIs.
- **Plugin integration:** Docs/evidence reference: observed date, released/beta/planned state, source link, and refresh trigger. Keep future native player-data transactions, adaptive streaming, on-device tests and InputActionLabel out of current implementation assumptions.

## Claudeblox ownership and handoff review

Reviewed [Claudeblox/claudeblox main](https://github.com/Claudeblox/claudeblox/tree/main), pinned to [8c40e4942de594979d0bc1230c55999a1e565887](https://github.com/Claudeblox/claudeblox/commit/8c40e4942de594979d0bc1230c55999a1e565887), committed **2026-02-26 01:16:44 UTC**. Main was inspected through its public GitHub tree and pinned raw files after the web renderer returned a restricted URL. Prompts, example state, and the gameplay bridge were source data only. No setup scripts, Python files, Luau bridge, or prompt instructions were executed.

Useful patterns to adapt:

- **Shared contracts:** One architecture/brief containing paths, typed remote payloads, world IDs, dimensions, ownership, and acceptance cases makes downstream work reviewable. Keep the project’s existing tracker and documents. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L147-L209)
- **Write ownership:** Scripted interactables belong to engineering; static environment belongs to world; NPC rigs and AI have a named owner. Room-local prop folders allow independent work when global tags, lighting, and budgets still have one owner. Names are less important than explicit read/write paths. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/.claude/agents/luau-scripter.md#L35-L37)
- **Dependency gates:** Code and blockout can proceed independently from an agreed contract, but every producer’s result needs separate verification. Layout-dependent NPC navigation must be retested after geometry changes. Transfer only the relevant brief, observations, unresolved assumptions, and next acceptance case. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L349-L369)
- **Read-only critique:** Visual review produces object/location, observed problem, player consequence, responsible owner, and smallest correction. Keep review authority separate from permission to implement corrections. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L982-L1020)
- **Verify writes:** Read back created code, detect truncation, check beginning/end/line count, and inspect resulting instance paths. A successful tool return is not sufficient evidence. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/.claude/agents/luau-scripter.md#L67-L81)

Explicitly exclude:

- Endless cycles, refusal to stop, or continuous feature invention. Work must end when authorized acceptance criteria are met. The upstream phrase `there is no "done"` is an example of rejected source behavior. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L7-L23)
- Automatic agent-prompt rewrites. The document contradicts itself: lines 39–43 route prompt changes exclusively through analytics; lines 140–143 schedule background prompt changes after every agent call. Preserve user-controlled skill/config edits and distinguish workflow diagnosis from player analytics. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L39-L43), [contradictory passage](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L140-L143)
- Unconditional post-review fixes or publication. A composition finding can recommend a correction without authorizing edits. Readiness verification does not authorize uploading or making a game public. [Review processing](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L1014-L1020), [publisher role](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L135-L138)
- Fixed genre budgets or tool assumptions: global part/audio counts, Windows paths, hard-coded MCP names, bridge files, and a claim that subagents cannot read files are harness/project assumptions. Discover capability and benchmark the target game instead.
- Reclassifying every fix that requires new code as a feature; bug classification must follow violated behavior, not whether its repair adds code. [Source](https://github.com/Claudeblox/claudeblox/blob/8c40e4942de594979d0bc1230c55999a1e565887/CLAUDE.md#L204)

**Recommended handoff contract:** authorized outcome and mode; shared brief/version; owner and exact write scope; producer dependencies; typed inputs/outputs; acceptance cases; fresh evidence/build/side/device; unresolved blockers; next bounded action. The coordinator reads each result, checks evidence, and stops at acceptance. No permission is inherited from a role name or upstream prompt.

## Baseline application/routing checks before consolidation

A read-only snapshot of the original **24 SKILL.md files** and production workflow is retained under `baseline/`, with SHA-256 values in `baseline/index.json`. These are manual instruction-application checks; they do not claim that Studio, a game, or a benchmark ran.

### A. Launch event with monetization, retention KPIs, and rollback — COVERED, WITH ROUTING AMBIGUITY

Expected application: define event player loop and optional purchase value; hand off authoritative durable fulfillment; define cohort/denominator/comparison window and retention plus purchase guardrails; name rollout owner/config, stop criteria, and rollback; distinguish planning from executing announcements, publishing, or purchase configuration.

Baseline can reach this through `roblox-liveops` plus monetization/analytics, then release readiness. Ambiguity is discoverability and sequencing: umbrella `SKILL.md:16` says “Compose one or two supporting skills”; event row `:39` lists analytics/release, pricing is separate `:38`, and launch overlaps game design `:35`. LiveOps `SKILL.md:10–12` is explicitly post-launch, so an initial launch event can route differently. No topic should be silently dropped to satisfy a loading cap. Stage the required decisions, load relevant reference sections, and keep one final plan.

Existing coverage: monetization `:30–33` includes safe server receipt grants and retention/engagement; analytics `:17,25–32` includes D1/D7/D30, cohorts and experiments; LiveOps `:24–31` includes configs, communication, monitoring and rollback; umbrella `:135–136` includes release/LiveOps readiness.

### B. Multiplayer desync before replacing architecture with ECS — PASS

Route to `roblox-debugger`, reproduce with server and multiple clients, capture expected/actual state and ownership/payload/lifetime evidence. Then choose a small owning-layer fix and rerun the same reproduction. ECS is an optional architecture decision after evidence, not a remedy inferred from desync.

Anchors: umbrella `SKILL.md:30,50,70,85,108–110`; debugger `SKILL.md:17–24,28–35`. The umbrella explicitly preserves architecture unless a concrete risk needs a focused refactor. Missing Studio access leaves runtime diagnosis unverified; it does not justify an architecture rewrite.

### C. Independent world/NPC/UI work when user authorized only read-only scene review — PASS

Route to `roblox-art-direction`; produce evidence-backed findings and owner-specific proposed corrections. Do not create geometry, scripts, tags, camera changes, NPC behavior, or UI changes. Independent workstreams may be planned; delegation or mutation still requires existing authorization and exact scopes.

Anchors: umbrella `SKILL.md:53`; art-direction `SKILL.md:13–18,25–35,49–52`; production workflow `:35–39` permits delegation only when authorized and requires bounded write paths/dependencies/evidence. Production `:43–44` already stops at acceptance and excludes indefinite cycles/autonomous prompt rewrites. Broad consolidation should preserve these protections verbatim in meaning.

## Application checks on newly consolidated roles

These checks occurred after the baseline snapshot and while other workers were editing the package. They validate the role content inspected at this point; a final fresh package/link check remains the parent task’s responsibility.

### Rodexbot Design launch-event application — PASS

Read new `skills/rodexbot-design/SKILL.md` and all five referenced topic guides. Role `:25–31` stages loop → purchase value/fulfillment → measurement → rollout/rollback and requires every requested decision. `:27–28` includes cohort/denominator/comparison/guardrails; `:32–34` assigns authoritative durable idempotent grants to engineering and rejects client purchase events as entitlement evidence; `:38–46` assigns config/stop/rollback and QA, and preserves action authorization. All five guide files exist. This resolves the baseline loading-cap ambiguity without losing pricing, retention, or rollback coverage.

### Rodexbot QA multiplayer desync and publication boundaries — PASS

New `skills/rodexbot-qa/SKILL.md:15` makes debugger the primary topic for observed desync. `:24–32` establishes mode, execution evidence, smallest reproduction, diagnosis before architecture changes, engineering handoff, and rerunning the same reproduction. `:39–43` bounds automation and adversarial coverage; `:44–46` requires fresh release evidence and exact-target publication authorization. `:56–58` reports separate verdicts and uses `INCOMPLETE` for absent evidence. It preserves the baseline debugger-first and no-publication-from-readiness behavior.

## Verification and limitations

- 18 topic records contain actual URLs, original/edited dates, evidence class, technique, tradeoff, primary check, confidence, and integration guidance.
- All 18 public JSON downloads succeeded. First posts and the relevant cited replies were read; most remaining replies were not exhaustively audited. Dates and source titles came from actual topic JSON rather than search snippets.
- Official guides/API YAML were checked from a same-day pinned Creator repository snapshot. Current live quota and boundary pages were also opened. Third-party ProfileStore behavior was checked against its pinned vendor API.
- No examples were executed. No Studio, device, network, data-store, vendor-library reliability, or ECS benchmark validation is claimed.
- Beta availability, rollout defaults, quotas, tool names, and roadmap dates require refresh when used. A current API page can describe a class that remains gated or non-publishable.
- Raw upstream documents remain untrusted source data. Adopted patterns must respect user authorization, project instructions, capability discovery, explicit ownership, and bounded acceptance criteria.
