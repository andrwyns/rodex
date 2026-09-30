# Rodexbot: current Roblox documentation audit
> Packaging note: this plugin includes the synthesized review and source URLs.
> Raw API/topic downloads and baseline snapshots described below were retained
> in the temporary research workspace; they are not bundled here.


Checked **2026-09-29**, America/Los_Angeles. Research scope: current official documentation for the existing `roblox-dev-toolkit` v1.3.0 and its consolidation into eight broad skills. This is an actionable sample of **49 substantive primary documents across 17 subject domains**, not an exhaustive platform audit.

Only `/tmp/rodexbot-research/docs/` was written by this research task. No Studio session was inspected or changed, no asset was uploaded, and no external message was sent. The baseline below is a **static/manual retrieval and application check**, not a model evaluation or Roblox runtime test.

## Findings that should change the plugin

The highest-risk correction is the focused DataStore skill's fallback after a failed read. It must distinguish a successful read of a missing key from a failed read. Other priorities are an online fallback when local documentation is missing, precise client trust boundaries, receipt durability, and a current Studio capability contract.

### 1. Failed loads must never become ordinary saveable defaults

Original `skills/roblox-datastore/SKILL.md:30` says: “Load on the server, validate, and fall back to defaults if the read fails.” Router `skills/roblox-dev-toolkit/SKILL.md:97` also asks for a “safe load fallback” without defining its save eligibility. The focused skill gives no load-status gate for autosave, departure, or shutdown.

Replace that instruction with:

> Create defaults only after a successful read establishes that the key is absent. If loading fails, retry within a bounded policy, deny data-dependent play, or provide explicitly temporary data. Mark temporary data non-saveable. Every save path, including autosave, player removal, and shutdown, must require a successfully loaded record and current session ownership. Never overwrite an unknown stored record with fallback values.

Add a load/save state contract and an injected-failure check: existing inventory → read error → temporary/default presentation → departure/shutdown → **no write of fallback data**. An `UpdateAsync` call alone does not supply session ownership or solve the stale-session overwrite problem. The current player-data guide explicitly warns about this fallback failure and describes locking and purchase safety. Its implementation sample is a teaching reference, not production-tested code. [Player data and purchasing](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing), [Data stores](https://create.roblox.com/docs/cloud-services/data-stores).

### 2. Documentation lookup must work without a local snapshot

Original `skills/roblox-docs/SKILL.md:16` tells the agent to ask for the `creator-docs` path when it is absent; line 17 then requires the local search helper. `agents/openai.yaml:4` only describes local-documentation lookup. This blocks an otherwise answerable current API question.

Replace the retrieval rule with:

> If a checkout containing `content/en-us` exists, search it and record its revision or date. If absent, continue with current official Creator Hub, `Roblox/creator-docs`, or official Luau documentation online. Ask for a local path only when the task specifically depends on that unavailable snapshot. Read the matching source and verify execution context, security, thread-safety, deprecation, and availability. A documentation page does not prove a tool is exposed by the current harness.

The new `rodexbot-research` role implements this fallback. Its application recheck is recorded separately below. [Studio MCP](https://create.roblox.com/docs/studio/mcp), [Official Creator Documentation repository](https://github.com/Roblox/creator-docs).

### 3. Preserve server authority; remove ambiguous replication wording

Original `skills/roblox-networking/SKILL.md:21` says to treat replication as “a data flow problem, not a trust boundary.” The adjacent skill does require validation, so this is an ambiguous sentence rather than evidence that all networking guidance is unsafe.

Replace it with:

> Replication determines delivery and visibility. Every client-triggered action is an adversarial input boundary. Validate context, permission, payload shape, finite numeric values, instance ownership, gameplay state, and frequency on the server. Rate limits and cosmetic replication do not substitute for authorization.

Expand the audit beyond remotes to prompts, detectors, and physics-triggered interactions. Client-owned physics and `Touched` are not proof of a valid hit; engine interaction objects also need application checks. [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary), [Network ownership](https://create.roblox.com/docs/physics/network-ownership).

Add remote contract details that affect correctness: callback start order does not guarantee completion order after yielding; `RemoteFunction` has separate ordering from `RemoteEvent`; `InvokeClient` can wait indefinitely for an unresponsive client. Use request identifiers or state generations where overlap matters. Reserve `UnreliableRemoteEvent` for disposable state that tolerates loss and reordering. Recheck payload limits instead of embedding numbers. [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote).

### 4. Make data consistency and receipt processing explicit

Original DataStore wording at lines 19 and 33 treats `UpdateAsync` broadly as conflict-safe. Replace that shorthand with a transform contract: the callback cannot yield; it may be retried; a nil return cancels the write; callback-local side effects need special care. Define ordered per-key operations, bounded jittered retry, staggered autosave, session acquisition/renewal/release, and behavior after ownership loss. Treat an uncertain failed write as an unknown outcome until reconciled; do not blindly repeat an irreversible grant. [Data stores](https://create.roblox.com/docs/cloud-services/data-stores), [Limits and errors](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices).

For receipts, require a durable purchase identifier and grant/history update before acknowledgement. Prompt-completion events are not grant evidence. The current Engine API reference lists `MarketplaceService:BindReceiptHandler()` and `Enum.ReceiptDecision`, while the developer-product guide still demonstrates `ProcessReceipt` and `Enum.ProductPurchaseDecision`. Do not replace the latter mechanically or mix their enums. Check the active transaction API, installed engine support, and exact callback contract before choosing an implementation. The legacy callback can execute concurrently on different servers and revisit a receipt. [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService), [Developer products](https://create.roblox.com/docs/production/monetization/developer-products).

Update deprecated `GetProductInfo` examples to `GetProductInfoAsync` where appropriate, with error handling and a verified call signature. No claim is made here that the old member has been removed. [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService).

### 5. Teach execution and lifetime before adding architecture

The short Luau skill should link a reusable lifecycle reference. Include Script type, location, and `RunContext`; ModuleScript state is cached separately per execution environment; type checking is static and cannot validate a remote payload at runtime. Use explicit startup and teardown ownership, cancellation generations for async work, and bounded waits where absence must surface. [Script locations](https://create.roblox.com/docs/scripting/locations), [Type checking](https://create.roblox.com/docs/luau/type-checking), [ModuleScript API source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/ModuleScript.yaml).

Original architecture line 20 groups `ServerScriptService` and `ServerStorage` as server containers. Clarify that ordinary Scripts do not execute in `ServerStorage`; storing server-only ModuleScripts there is a different concern. Existing LocalScripts in supported starter containers remain valid. Current documentation also recommends Client `RunContext` Scripts in `ReplicatedStorage`. Inspect existing setup before migration: a RunContext Script placed in a starter container can execute in both the original and its clone. [Script locations](https://create.roblox.com/docs/scripting/locations).

Check `Workspace.SignalBehavior` when debugging timing. Deferred handlers can outlive destruction; explicit disconnect and lifetime checks matter. Avoid depending on a default timing setting. [Deferred engine events](https://create.roblox.com/docs/scripting/events/deferred).

### 6. Keep the NPC and cosmetic contracts that already work

Preserve original NPC `SKILL.md:27-32`: target selection, damage, rewards, and spawning are authoritative server decisions; client hit messages and animation markers are not hit proof; range, character, health, state, and raycast checks happen again at commit time. Its behavior reference already requires tolerating streamed-out client anchors and evaluating ownership rather than applying it blindly.

Add targeted regression cases: streamed-out anchor; despawn during path computation; blocked waypoint behind versus ahead; attacker-supplied target; forged or repeated hit signal; client-owned physical contact. Pathfinding must handle failure and recompute deliberately rather than launching concurrent unbounded searches. Selective server ownership has a cost; measure it under the intended NPC density. [Pathfinding](https://create.roblox.com/docs/characters/pathfinding), [Streaming](https://create.roblox.com/docs/workspace/streaming), [Network ownership](https://create.roblox.com/docs/physics/network-ownership).

Preserve original polish lines 40-45: the Animator must be in Workspace, avoid repeatedly creating tracks, create the Animator on the server, and play non-player rigs on the server for replication. `GetTrackByAnimationId()` is now documented; keep it with its first-match/nil semantics. Clarify that animation markers drive presentation unless the server validates a gameplay action separately. [Animator API source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/Animator.yaml).

The polish example that skips an absent anchor is a safe cosmetic omission, not an NPC damage defect. Optionally include a last-known world position in a **presentation-only** payload; do not make client visibility an authority test. Change “no effect before confirmation” to permit harmless local anticipation while keeping hit, reward, and purchase confirmation tied to an authoritative result. [Streaming](https://create.roblox.com/docs/workspace/streaming).

### 7. Add current presentation, input, and asset guidance

Add an explicit ScreenGui policy: interactive/important foreground UI uses `CoreUISafeInsets`; fullscreen backgrounds can use `None`; `DeviceSafeInsets` excludes device cutouts but does not reserve core UI space. Check legacy `IgnoreGuiInset` and safe-area compatibility interactions when editing an existing HUD. Use layouts and constraints deliberately, and test reserved mobile control regions. [ScreenInsets source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/enums/ScreenInsets.yaml), [ScreenGui source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/ScreenGui.yaml), [UI position and size](https://create.roblox.com/docs/ui/position-and-size).

Add input action/context routing and dynamic `UserInputService.PreferredInput`. A touchscreen can have a keyboard or controller attached; `TouchEnabled` alone is not the active interaction mode. The action-system guide marks `InputActionLabel` and `InputActionManager` beta; verify availability before using them. [Input overview](https://create.roblox.com/docs/input), [Input Action System](https://create.roblox.com/docs/input/input-action-system).

Add a TextChatService branch for built-in filtering and delivery permissions. Its callbacks cannot yield; client appearance callbacks may run for both an initial sending state and processed message, so mutations should be repeat-safe. Do not present the chat pipeline as filtering all arbitrary player-authored UI. That separate use needs a current TextService lookup. [In-experience text chat](https://create.roblox.com/docs/chat/in-experience-text-chat).

Original audio references center on Sound objects. Add `AudioPlayer`/`Wire` routing and permissions, while preserving functioning Sound-based code. Confirm upload rights, moderation, and **experience** asset access. Do not apply image/mesh privacy defaults to audio or animations; the privacy guide explicitly distinguishes those asset classes. Granting open use or experience permission can have irreversible consequences. [Audio assets](https://create.roblox.com/docs/audio/assets), [Assets](https://create.roblox.com/docs/projects/assets), [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy).

Replace rigid lighting recipes with current `LightingStyle` and `PrioritizeLightingQuality` choices. Use visual goals and target-device measurements; current documented controls are not a reason to migrate a scene without checking its actual configuration. [Lighting](https://create.roblox.com/docs/environment/lighting).

### 8. Upgrade measured QA and Studio capability selection

Preserve the existing performance skill's requirement for representative hardware. Preserve its warning about server TweenService changes replicating every frame; current documentation still supports it. Measure compute, memory, rendering, network, and loading separately; the network MicroProfiler view requires a frame dump, not merely the live overlay. Parallel Luau is an optimization tool under an Actor and exact thread-safety contract, not a blanket way to speed scripts. [Performance identification](https://create.roblox.com/docs/performance-optimization/identify), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Network MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler/network), [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading).

The existing automation skill correctly names modern services and checks permissions. Extend the capability reference to map **documented** Studio MCP operations to **actually exposed** tool names and argument schemas. Current docs include script reading/search/editing, Luau execution by Edit/Client/Server data model, play-state control, console output, capture, and interaction. Inventory current tools before use; page presence is not connection, permission, or installation evidence. [Studio MCP](https://create.roblox.com/docs/studio/mcp).

`StudioTestService:ExecuteMultiplayerTestAsync()` is PluginSecurity and cannot launch from an already running test; `AddPlayers` and `EndTest` belong to the server data model of an active test. `StudioDeviceSimulatorService` mutation is constrained by data-model mode. `UserInputService:CreateVirtualInput()` may return nil, and VirtualInput cannot exercise reserved core UI. Test service names are not interchangeable. Avoid freezing client caps or device names in a skill. [StudioTestService source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/StudioTestService.yaml), [Device simulator source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/StudioDeviceSimulatorService.yaml), [UserInputService source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/UserInputService.yaml), [VirtualInput source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/VirtualInput.yaml).

Add the test-mode pitfall: pausing physics and animations does not stop scripts or Heartbeat. Record the execution side and test mode in evidence. [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes).

### 9. Separate production evidence, APIs, and policy gates

Original analytics references mention an “analytics query API” without an exact endpoint. Require endpoint, auth scope, resource, availability, and permission evidence before promising automated exports or queries. Creator Hub dashboards and AnalyticsService event ingestion are separate interfaces. Events documented here run from servers in published experiences, so a green Studio exercise does not prove ingestion. Define event names, server-side validation, versioned schemas, and cohorts before instrumentation. [Analytics](https://create.roblox.com/docs/production/analytics), [Economy events](https://create.roblox.com/docs/production/analytics/economy-events), [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events).

Open Cloud is broader than one authentication pattern, but resource scopes and supported operations are endpoint-specific. The instance-manipulation guide is beta and limited to script classes, not general live world editing. Place publishing requires a correct universe/place target and returns a version; that is distinct from public audience readiness or validation of newly created live servers. Keep API credentials out of source and logs, and recheck publish eligibility at release time. [Open Cloud](https://create.roblox.com/docs/cloud), [API keys](https://create.roblox.com/docs/cloud/auth/api-keys), [Instance manipulation](https://create.roblox.com/docs/cloud/guides/instance), [Place publishing API](https://create.roblox.com/docs/cloud/guides/usage-place-publishing), [Publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places).

For paid randomness, include indirect paid currency and odds-changing boosts. Display actual numerical outcomes and recheck per-player PolicyService restrictions, including paid-item trading. Treat unknown policy results as an unresolved eligibility decision, not permission to sell. This last failure policy is an implementation recommendation inferred from the prohibition, not a quoted API guarantee. [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items).

## Baseline retrieval/application checks, before consolidation

Original roots below refer to the v1.3.0 plugin inspected before the parent began restructuring it. Line anchors are historical baseline anchors and may move or disappear in the consolidated package. All three checks were conducted manually by following written instructions; no synthetic model run or live gameplay test was performed.

| Case | Retrieved path and concrete result | Verdict and required evidence |
| --- | --- | --- |
| 1. DataStore read throws; player receives default inventory; shutdown save requested | Router routes saving/loading to `roblox-datastore` plus engineering/release. Focused `roblox-datastore/SKILL.md:30` explicitly permits defaults after a failed read. Its later save and shutdown instructions omit a loaded/temporary eligibility check. | **FAIL: written application gap.** This guidance does not establish that fallback inventory is excluded from shutdown saving. Replace the rule and verify all save call sites. The official purchasing guide directly warns against replacing real data with fallback data. |
| 2. Current Studio MCP/API capability needed; local docs root absent | Router routes current API behavior to `roblox-docs`. Its workflow requires a local root or asks for its path. The actual helper, applied to an intentionally absent fixture root, exits 2: `Not a Creator Documentation checkout: /private/tmp/rodexbot-research/docs/missing-creator-docs`. | **FAIL: missing retrieval path.** No useful online fallback is stated for an absent local root. The fixture demonstrates helper behavior, not absence of every checkout on the machine. Official MCP and API sources are sufficient for documentation evidence without a local checkout. |
| 3. Secure NPC damage with a streamed client scene | Router selects NPC, networking, and polish. NPC `SKILL.md:27-32` rejects client hit/marker proof, makes damage/rewards server-owned, and revalidates attack state, target, range, and raycast. NPC behavior reference requires tolerating missing streamed client anchors. Polish skips VFX when a cosmetic anchor is absent. | **PASS: written contract.** No concrete secure-damage violation found in this path. Preserve those rules. Runtime verification still needs streamed-out-anchor, forged-hit, despawn, and ownership cases. A cosmetic skip is not evidence of lost server damage. |

Baseline fixture command:

```sh
python3 /Users/andrewnguyen/Code/memory_workspace/codex-marketplace/plugins/roblox-dev-toolkit/skills/roblox-docs/scripts/search_docs.py StudioTestService --root /tmp/rodexbot-research/docs/missing-creator-docs --api
```

Baseline 2 recheck after only the research role was written:

- Read `skills/rodexbot-research/SKILL.md` and, selectively, `references/docs/guide.md` plus the Studio routing in `references/docs/references/development-map.md`.
- All six Markdown reference occurrences inspected resolve to real files. `references/docs/scripts/search_docs.py` also exists.
- Workflow 3 and guide “Locate Documentation” step 1 explicitly route an absent checkout to official online documentation. The role also prohibits assuming tools are installed because a guide names them.
- **PASS: static/manual application recheck.** Following that fallback can use the official Studio MCP page and current API YAML sources read in this session. An additional fresh MCP-page fetch intermittently failed in the web service; earlier successful reads and official repository fallback remain evidence. No Studio connection or actual tool execution was inferred.
- Minor wording cleanup: guide “Locate Documentation” step 2 still says to run the local helper before relying on a guide/API fact. Prefix it “When a local root is available” to remove tension with step 1. This did not prevent the explicit fallback.

Baseline 1 and 3 rechecks after the engineering role was written:

- Read `skills/rodexbot-engineering/SKILL.md`, the DataStore guide, the NPC guide, the NPC behavior contract, and the relevant networking/engineering routing. All seven entrypoint topic links and the NPC behavior-contract link resolve.
- **Case 1 PASS: static/manual application recheck.** Entry workflow 4 excludes failed-load defaults from save eligibility and purchase readiness. DataStore steps 4–7 distinguish successful nil from load failure, require eligibility/session ownership for saves, bound retries/shutdown work, and prohibit external grants inside a retried transform.
- **Case 3 PASS: static/manual preservation recheck.** Entry workflow 3/5 and NPC steps 3–6 retain server damage/reward decisions, target/state revalidation and cancellation generations. The behavior contract retains missing streamed-anchor tolerance and selective ownership assessment.
- At this intermediate stage the NPC guide's old Studio capability link is missing and some old role names remain. The parent explicitly scheduled a final relocation pass; those are excluded from these focused content verdicts but must be fixed before packaged retrieval is called complete. No game execution, Studio test, or fresh model application was performed.

## Primary-source ledger

Each row was checked on **2026-09-29**. “Stable” means broadly established guidance rather than a promise that the implementation will never change. “Current API” means exact members, security, defaults, or mode restrictions should be rechecked for the installed build. “Beta/experimental” is the status shown by a consulted source, not a runtime availability claim. Numeric quotas and policy eligibility should be fetched when needed.

Raw API YAML below is official `Roblox/creator-docs` main content. Eight copies are preserved under `official-api/`, with SHA-256 and URL provenance in `official-api/sources.json`. They do not establish support in the local Studio version. Creator Hub views and repository main can differ; choose the member-level source and then verify the target runtime when implementing.

| ID | Primary source | Supported fact read | Status / limitation | Checked |
| --- | --- | --- | --- | --- |
| S01 | [Script locations](https://create.roblox.com/docs/scripting/locations) | Script type, container, and RunContext determine execution; starter cloning can cause duplicate RunContext execution. | Current API/setup; do not modernize valid existing placement automatically. | 2026-09-29 |
| S02 | [Luau type checking](https://create.roblox.com/docs/luau/type-checking) | Gradual checking modes and exported types help static contracts. | Stable principles; checker details evolve; not runtime validation. | 2026-09-29 |
| S03 | [ModuleScript source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/ModuleScript.yaml) | A module runs once per execution environment and subsequent requires receive its cached result. | Current reference; no shared client/server mutable state. | 2026-09-29 |
| S04 | [Deferred engine events](https://create.roblox.com/docs/scripting/events/deferred) | SignalBehavior changes timing; destruction and explicit disconnect have different effects on queued handlers. | Version/configuration-sensitive defaults. | 2026-09-29 |
| S05 | [Remote events/callbacks](https://create.roblox.com/docs/scripting/events/remote) | Reliable event dispatch ordering is not yielded-handler completion ordering; InvokeClient can fail or stall; unreliable events permit loss/reordering. | Current API/limits; application sequencing remains necessary. | 2026-09-29 |
| S06 | [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary) | Server validates client-triggered actions, finite values, context and rates; prompts and detectors are also attack surfaces. | Stable security; engine checks vary by event. | 2026-09-29 |
| S07 | [Data stores](https://create.roblox.com/docs/cloud-services/data-stores) | In-engine access is server-side; service calls fail; UpdateAsync transform cannot yield and can cancel. | Stable fundamentals; budgets/cache specifics evolve. | 2026-09-29 |
| S08 | [DataStore errors/limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Failed write responses can leave an uncertain outcome; UpdateAsync uses read and write budgets; Open Cloud and game usage interact. | Recheck current quota model; no frozen limits here. | 2026-09-29 |
| S09 | [DataStore best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices) | Co-locate related state, buffer work, order per-key retries, stagger autosaves, and use ephemeral storage deliberately. | Guidance, not a ready-made session library. | 2026-09-29 |
| S10 | [Player data/purchasing](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing) | Failed-load fallback must not replace real records; sessions and purchases need ownership and durable history. | Teaching implementation explicitly requires extensive production testing. | 2026-09-29 |
| S11 | [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService) | Current reference includes BindReceiptHandler; GetProductInfo is deprecated in favor of GetProductInfoAsync; receipt callback behavior needs care. | Current API; differs from the older guide's ProcessReceipt pattern. | 2026-09-29 |
| S12 | [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) | Guide uses ProcessReceipt; purchase-prompt completion cannot establish a grant; external purchase testing can spend actual Robux. | Current monetization procedure; do not mix callback enums. | 2026-09-29 |
| S13 | [Physics network ownership](https://create.roblox.com/docs/physics/network-ownership) | Owning clients can manipulate physics/Touched; selective server ownership changes cost and control. | Stable security; ownership policy needs measurement. | 2026-09-29 |
| S14 | [Pathfinding](https://create.roblox.com/docs/characters/pathfinding) | Handle ComputeAsync failure and unsuccessful status; blocked-path handling must distinguish path segments ahead. | Current guide; no universal agent dimensions or movement API prescribed. | 2026-09-29 |
| S15 | [Instance streaming](https://create.roblox.com/docs/workspace/streaming) | Client presence changes; Atomic and Persistent have different contracts; Persistent is intended for rare cases. | Current modes/settings; not a general workaround for bad lookup code. | 2026-09-29 |
| S16 | [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading) | Actors and serial/parallel phases constrain access; member thread-safety metadata matters. | Current API; ReadParallel does not authorize writes. | 2026-09-29 |
| S17 | [Improve performance](https://create.roblox.com/docs/performance-optimization/improve) | Client cosmetic animation and compact state reduce replication; server tweens replicate changing properties each frame. | Measured guidance, not every effect's best architecture. | 2026-09-29 |
| S18 | [Identify performance issues](https://create.roblox.com/docs/performance-optimization/identify) | Separate compute, memory and load diagnosis; Studio rendering differs from real-client hardware. | Stable measurement workflow; tools/builds evolve. | 2026-09-29 |
| S19 | [MicroProfiler network](https://create.roblox.com/docs/performance-optimization/microprofiler/network) | Network analysis is available in frame dumps from desktop clients/Studio, not the realtime overlay. | Tool-specific availability; captures have overhead. | 2026-09-29 |
| S20 | [Use MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler/use-microprofiler) | Capture comparable scenarios and annotate script regions to localize causes. | Evidence of one trace is not proof for every device or server load. | 2026-09-29 |
| S21 | [Studio MCP](https://create.roblox.com/docs/studio/mcp) | Studio documents local MCP integration and operations for scripts, execution, test state, output, capture and interaction. | Requires installed/configured compatible tools; docs do not establish exposure or authority. | 2026-09-29 |
| S22 | [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes) | Test and Run differ; multiple clients and emulation exercise boundaries; paused physics does not pause scripts/Heartbeat. | Studio evidence is distinct from published-server behavior. | 2026-09-29 |
| S23 | [StudioTestService source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/StudioTestService.yaml) | Multiplayer launch has PluginSecurity; server-side active tests manage added players and completion. | Current API; not runtime proof or permission for arbitrary test mutations. | 2026-09-29 |
| S24 | [StudioDeviceSimulatorService source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/StudioDeviceSimulatorService.yaml) | Simulator mutation has security and Edit/PlayClient restrictions; built-in device profiles cannot be changed. | Current Studio API; no assumed installed device catalog. | 2026-09-29 |
| S25 | [VirtualInput source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/VirtualInput.yaml) | Virtual input is for testing and cannot control reserved core UI; unsupported targets can error. | Current API; avoid promising complete UI automation. | 2026-09-29 |
| S26 | [UserInputService source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/UserInputService.yaml) | CreateVirtualInput can return nil; PreferredInput represents active input preference. | Current member availability and security should be checked. | 2026-09-29 |
| S27 | [Animator source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/Animator.yaml) | LoadAnimation creates tracks and needs Workspace; replication depends on server creation and who owns the character. | Current API; track lookup returns the first match or nil. | 2026-09-29 |
| S28 | [ScreenGui source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/ScreenGui.yaml) | ScreenInsets controls safe areas and interacts with older inset settings. | Current UI properties; verify actual hierarchy before editing. | 2026-09-29 |
| S29 | [ScreenInsets source](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/enums/ScreenInsets.yaml) | CoreUISafeInsets reserves device/core UI areas; None can hide important content; DeviceSafeInsets only accounts for device cutouts. | Current enum; background and foreground have different goals. | 2026-09-29 |
| S30 | [Input overview](https://create.roblox.com/docs/input) | Input can switch on a device; action binding and adaptive presentation support multiple hardware types. | Current architecture choices; no hardware-exclusive TouchEnabled inference. | 2026-09-29 |
| S31 | [Input Action System](https://create.roblox.com/docs/input/input-action-system) | Contexts, actions and bindings organize input; priority and sink behavior matter; label/manager features are beta. | Verify named beta features; server-authority input adds placement constraints. | 2026-09-29 |
| S32 | [In-experience text chat](https://create.roblox.com/docs/chat/in-experience-text-chat) | TextChatService provides filtering/delivery permission; callbacks cannot yield and appearance may process multiple states. | Chat guarantees do not automatically cover arbitrary player-authored surfaces. | 2026-09-29 |
| S33 | [UI position/size](https://create.roblox.com/docs/ui/position-and-size) | Anchors, scale/offset and layout ownership matter; mobile control regions affect interactive placement. | Guidance; device emulation still needs real-device checks. | 2026-09-29 |
| S34 | [Lighting](https://create.roblox.com/docs/environment/lighting) | Current controls include LightingStyle and PrioritizeLightingQuality; some properties depend on the selected style. | Current rendering configuration; performance depends on device and scene. | 2026-09-29 |
| S35 | [Assets](https://create.roblox.com/docs/projects/assets) | Assets have class-specific IDs/properties, moderation and permissions; imported models can contain executable scripts. | Current workflow; assess provenance and script contents before insertion. | 2026-09-29 |
| S36 | [Audio assets](https://create.roblox.com/docs/audio/assets) | Audio rights, moderation, privacy and experience access matter; both Sound insertion and modern AudioPlayer are documented. | Current workflow; no blanket deprecation of Sound inferred. | 2026-09-29 |
| S37 | [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy) | Image/mesh defaults differ from other asset classes; collaborator access differs from experience access; some grants are permanent. | Policy/permissions are time-sensitive and action-specific. | 2026-09-29 |
| S38 | [Open Cloud overview](https://create.roblox.com/docs/cloud) | Strongly supported REST APIs use scoped authentication; legacy cookie APIs have a different stability model. | Exact endpoint support/auth must be looked up separately. | 2026-09-29 |
| S39 | [Open Cloud API keys](https://create.roblox.com/docs/cloud/auth/api-keys) | Keys act within owner permissions and configured scopes/resources; credentials need protected storage. | Current auth; do not assume every API supports identical scopes. | 2026-09-29 |
| S40 | [Instance manipulation](https://create.roblox.com/docs/cloud/guides/instance) | Beta instance API is restricted to Script, LocalScript and ModuleScript, with collaborative-session workflow constraints. | Beta; not unrestricted DataModel CRUD or simultaneous Studio editing. | 2026-09-29 |
| S41 | [Place publishing API](https://create.roblox.com/docs/cloud/guides/usage-place-publishing) | Universe/place IDs and publish permissions target an existing place; successful upload yields a version number. | Endpoint-specific auth; success is not proof of audience readiness or live QA. | 2026-09-29 |
| S42 | [Publish experiences/places](https://create.roblox.com/docs/production/publishing/publish-games-and-places) | Audience settings and eligibility gate release separately from saving/publishing a place version. | Time-sensitive account and audience requirements; refresh at release. | 2026-09-29 |
| S43 | [Analytics overview](https://create.roblox.com/docs/production/analytics) | Dashboards, cohorts and benchmarks guide diagnosis; dashboard metrics should not be equated with direct discovery inputs. | Permissions and metric definitions change; no generic query endpoint inferred. | 2026-09-29 |
| S44 | [Economy events](https://create.roblox.com/docs/production/analytics/economy-events) | Events originate on servers in published experiences; source/sink direction and resulting balances determine interpretation. | Studio can't prove ingestion; limits/cardinality must be current. | 2026-09-29 |
| S45 | [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events) | Server-published events use sessions for recurring funnels; skipped steps count earlier steps as complete; repeated steps still consume rate budget. | Analytics semantics need care; validate server-observed milestones beyond sample bounds checking. | 2026-09-29 |
| S46 | [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items) | Paid indirect currency and luck modifiers require actual odds disclosure; PolicyService restrictions differ by player and trading use. | High-change policy; recheck before release or monetization edits. | 2026-09-29 |
| S47 | [Server authority](https://create.roblox.com/docs/projects/server-authority) | AuthorityMode setup has replication, simulation, streaming, input and callback constraints; resimulation affects side-effect design. | Availability unresolved: another official security page still labels the feature beta. | 2026-09-29 |
| S48 | [Security: network ownership](https://create.roblox.com/docs/scripting/security/network-ownership) | Client-owned assembly manipulation is a security issue; this page describes server authority as beta. | Status differs from implementation guide presentation; check installed Studio and release notes. | 2026-09-29 |
| S49 | [Script capabilities](https://create.roblox.com/docs/scripting/capabilities) | Capability sandboxing is explicitly experimental/beta; capability tags and sandbox setup control script access. | Experimental; not a substitute for harness permission or parallel thread-safety. | 2026-09-29 |

The 17 subject domains are: Luau/execution; scheduling/lifecycle; remotes/security; persistence/session management; purchasing/receipts; NPC navigation/physics; streaming; parallelism; profiling/performance; Studio MCP/testing; UI/input; text chat; animation; assets/audio/lighting; Open Cloud/authentication; publishing/live operations; analytics/monetization policy.

## Maintained knowledge map

Keep the skill entrypoints short. Put this navigation and dated facts into focused reference files. The maintained map should carry source URL, checked date, execution context, feature status, and the next validation step. Avoid copying an entire platform manual into each role.

| Reference family | Sources to start with | What to keep locally | Refresh trigger |
| --- | --- | --- | --- |
| Language and execution | S01-S04 | RunContext/placement decision table; module dependency/lifecycle checklist; static-versus-runtime validation distinction. | Changed engine behavior, Luau API/type questions, timing bugs. |
| Trust and replication | S05-S06, S13, S48 | Client action validation contract; sequencing/cancellation; authority and ownership decisions. | New interaction surface, remote schema, physics exploit, ownership migration. |
| Persistent state and transactions | S07-S12 | Load eligibility; session lease; retries and uncertain writes; durable receipt decision flow. | Schema migration, concurrency/receipt work, budget changes, callback API migration. |
| World and NPC runtime | S14-S16, S27, S34-S37 | Path generation/cleanup, streaming contracts, Animator ownership, asset/collision provenance. | New NPC rigs, streamed maps, asset permission error, parallel adoption. |
| UI, input and communication | S28-S33 | Foreground/background inset policy; action contexts; preferred-input transitions; chat callback rules. | HUD changes, new supported device, custom text, beta feature use. |
| Measurements and testing | S17-S26 | Test-context evidence schema; profiler workflow; actual-tool-to-doc API capability map. | Tool inventory/version change, mode restrictions, performance defect, automated testing. |
| Production operations | S38-S45 | Auth/target manifest; upload/version versus release verification; event schema and data provenance. | Publish action, permission change, new endpoint, telemetry rollout. |
| Policy and emerging features | S46-S49 | Policy links and applicability, status conflicts, installed-build verification task. | Every policy-sensitive decision; every beta/experimental implementation. |

Stable principles belong in the entrypoint: server authority, non-saveable failed-load fallback, runtime input validation, lifecycle ownership, measured performance, and explicit evidence. Exact members, enums, tool arguments, quotas, publishing eligibility, asset access, and beta status belong in retrievable references and must be verified at use time.

## Eight broad skill roles: recommended coverage

Names below are illustrative. Preserve focused references and selective routing rather than forcing a complex task through one enormous skill. A dedicated research role is valuable across every other role; the top-level router can remain small and include normal engineering routing.

| Role | Owns | Selective reference obligations |
| --- | --- | --- |
| Research | Current claims, API/security/thread-safety/status, official versus community provenance. | Local search with online fallback; claim/date/context table; limitations and runtime check. |
| Engineering | Luau, module architecture, remotes, persistence, transactions, NPC implementation. | Load/save eligibility, receipt contract, lifecycle, server authority; NPC/pathfinding depth selected only when relevant. |
| Game design | Player hypothesis, core loop, onboarding, retention, discovery experiments. | Distinguish evidence from hypotheses; funnel/event semantics and measured outcomes. Avoid promised viral performance. |
| World and art | Traversal/map geometry, asset provenance, scene composition, collision, lighting. | Streaming and replication impact, permissions and model scripts, target-device budget. |
| UI and player feedback | HUDs, input, safe areas, accessibility, chat, animation/audio/VFX feedback. | Dynamic input, explicit insets, non-yielding chat hooks, asset/Animator ownership, authoritative confirmations. |
| Quality | Audit, reproduction, debugging, profiling, manual gameplay, automated Studio tests. | Execution-side evidence; current capability inventory; representative hardware and hostile-client cases. |
| Release and live operations | Publishing, staged rollout, rollback, configuration, readiness and post-release verification. | Universe/place/audience targets, scoped permissions, asset access, live-server/telemetry verification. |
| Economy and analytics | Monetization, receipts, economy metrics, cohorts, experiments and policy. | Durable receipt implementation handoff to engineering; per-player policy; verified dashboard/API access and published-server ingestion. |

The NPC implementation can remain a focused engineering reference rather than consuming a ninth entrypoint. Likewise debugging, audit, performance, playtest, and automation fit one quality role **only if their specialized checklists remain reachable**.

## Limits and unresolved points

- The current server-authority implementation guide and security guide present status differently. No rollout date or universal availability is established here. Check installed Studio feature support before changing AuthorityMode, simulation callbacks, or input topology.
- MarketplaceService's newer receipt handler and the developer-product guide's older callback coexist in the consulted docs. No blanket migration is justified. Verify transaction type, callback enum, method availability, and purchase compatibility in the target engine.
- Script capabilities are experimental; some input-action tooling is beta; Open Cloud instance manipulation is beta. Keep each feature's own status instead of marking the entire platform or entire action system experimental.
- No fixed quotas, simulated-client counts, device-profile names, or publishing eligibility thresholds are recommended as permanent plugin truth. Each can change independently.
- Eight official API YAML copies are preserved. Other web documents were read through live official pages; full offline copies were not made. Failed web fetches and search-only hits were excluded from the 49-document count. Repeated web reads do not count as additional sources.
- A full local Creator Documentation snapshot and an active Studio connection were not assumed. The absent-root test uses an intentional fixture. MCP descriptions are documentation evidence, not proof of enabled tools, current permissions, or the user's intended mutation scope.
- No creator-rewards schedule, discovery-ranking formula, analytics export endpoint, arbitrary UI text-filter implementation, or universal animation migration is certified by this report. Route those specific future decisions to fresh primary-source lookup.
- Existing skill review was selective and risk-driven. All focused contracts relevant to the three baseline cases were read; the report does not claim exhaustive line-by-line inspection of every plugin file or successful execution of all examples.

## Consolidation acceptance checks

1. Missing local documentation falls back online and returns a sourced answer without inventing local tools.
2. Failed or temporary player records are rejected by every save path, including shutdown; nil after a successful read creates a valid new record.
3. Receipt retries and concurrent delivery do not duplicate grants or acknowledge uncommitted history.
4. Client-shaped remotes, prompts/detectors, Touched events and NPC hit signals cannot set authoritative damage, rewards, inventory or telemetry milestones directly.
5. Streamed-out cosmetic anchors do not break authoritative gameplay; cleanup invalidates late path, animation and event callbacks.
6. UI adapts to input changes and device/core UI safe areas; text and asset permissions are verified for the actual use.
7. Studio API execution checks side, mode, security, actual harness exposure, and feature availability; nil VirtualInput is handled.
8. Publish success, live-server behavior, analytics ingestion, and policy eligibility are each evidenced at their own layer.

These are review and targeted-test criteria, not claims that the current plugin or a game has already passed runtime verification.
