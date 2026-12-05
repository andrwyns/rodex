# Current Roblox knowledge map

Platform review, December 1, 2026. The [engine release notes](https://create.roblox.com/docs/release-notes/release-notes-749) cover version 749. The [weekly rollout](https://create.roblox.com/docs/updates/2026-11-30) distinguishes live fixes from pending changes. Use this index to find the right evidence, then refresh
changing APIs, permissions, limits, policies and release status before applying
them. The [official review](../../../docs/research/official-docs-review.md) covers
the September baseline of 49 primary documents across 17 areas. Its
[source ledger](../../../docs/research/official-source-index.json) records claims,
context/limitations and check dates. It is a bounded review, not the entire platform.

## December release checks

- **Engine 749.** The December 1 notes list `ControlState` input replication and the fix for replicated `AnimationTrack.Ended` as pending. Before relying on either, check the current rollout and test the relevant client/server path. [Release 749](https://create.roblox.com/docs/release-notes/release-notes-749)
- **UI production.** Upgraded gradients, shadows, individual corner radii and stroke scaling are released. For decorative effects, `ParticleEmitter2D` was announced as a Studio-only beta. Keep a publishable effect for live shops. [UI construction guide](../../rodex-ui/references/replication/roblox-ui-facts.md) · [Roblox announcement](https://devforum.roblox.com/t/4996850)
- **Pass trials.** Roblox announced December 2 player availability for opted-in passes. A trial can satisfy a session access check. Verify purchased ownership on the server before granting a permanent reward. [Trial workflow](../../rodex-design/references/monetization/guide.md#pass-trials) · [Roblox rollout](https://devforum.roblox.com/t/4995943)
- **Publishing.** A place version can exist before its intended audience can join. Verify access and content ratings for the target audience in Creator Dashboard under **Publish settings → Manage Audience**. [Release games](https://create.roblox.com/docs/production/publishing/publish-games-and-places#release-games)
- **Studio QA.** Use Team Test collaborator logs for cross-client failures. For an animation or UI flicker, inspect the capture tools exposed by the current Studio bridge for playtest video support. [Testing modes](https://create.roblox.com/docs/studio/testing-modes) · [Studio MCP](https://create.roblox.com/docs/studio/mcp)

## Execution and lifecycle

Identify Script type, location and RunContext before diagnosing startup.
Ordinary Scripts do not execute in ServerStorage; server-only ModuleScripts can
be stored there and required by running server code. Shared modules run in
separate server/client environments. Static types do not validate remote input.
Inspect solver/mode, deferred event timing, yielding and cleanup ownership.
Explicitly disconnect subscriptions and invalidate late asynchronous work.
[Locations](https://create.roblox.com/docs/scripting/locations),
[deferred events](https://create.roblox.com/docs/scripting/events/deferred),
[type checking](https://create.roblox.com/docs/luau/type-checking).

## Trust, remotes and physics

Validate permission/context, shapes, finite numbers, ownership, range, state
and application rate before mutation. Prompts, detectors, touch events and
client-owned physics are client influence surfaces too. Keep confidential code
and meaningful outcomes on the server. Reliable message dispatch order does
not guarantee callback completion order after yielding. Avoid server
`InvokeClient` dependencies: an unresponsive client can stall it indefinitely.
Use request IDs/generations when replies overlap. Unreliable events suit
replaceable cosmetics/snapshots, never the sole inventory/purchase transition.
[Boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary),
[remotes](https://create.roblox.com/docs/scripting/events/remote),
[ownership](https://create.roblox.com/docs/physics/network-ownership).

## Data and transactions

Successful missing-key load and failed load are different states. Failed-load
defaults are non-saveable; every mutation/save/grant checks valid load and
active session ownership. Session loss invalidates access immediately. Bound
retries/shutdown, stagger autosaves and reconcile unknown write outcomes.
`UpdateAsync` callbacks cannot yield and may rerun; external side effects do not
belong inside them. Atomic per-key transforms are not multi-key transactions.

Receipts require durable idempotency and ownership-safe grant/history changes
before acknowledgment. StandardRead and StandardWrite each default to 60 requests per minute per server plus 40 per player. Other request types have different rates. Read the remaining budget for the specific request type at runtime and account for separate experience-wide limits. [DataStore limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

The checked API reference lists `BindReceiptHandler`,
while the developer-product guide uses `ProcessReceipt`. Verify transaction
type, available API, callback and decision enum in the target engine; never mix
the contracts or migrate mechanically. `GetProductInfoAsync` is the current
replacement for deprecated `GetProductInfo`; check error handling/signature.
[Player data](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing),
[limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits),
[MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService),
[developer products](https://create.roblox.com/docs/production/monetization/developer-products).

## NPCs, streaming and performance

Path computation needs current target/generation, bounded failure/repath,
forward-blocked-waypoint checks and cleanup. Streaming changes client instance
availability; Atomic/Persistent modes have different guarantees, and blanket
Persistent use defeats memory goals. Cosmetic omission of a streamed-out anchor
does not invalidate authoritative gameplay. Inspect server ownership cost.
Use Actors/parallel phases only after profiling and checking each member's
thread-safety; parallel code is not general write permission. Preserve client
cosmetic animation and avoid high-frequency server replication where unnecessary.
[Pathfinding](https://create.roblox.com/docs/characters/pathfinding),
[streaming](https://create.roblox.com/docs/workspace/streaming),
[parallel Luau](https://create.roblox.com/docs/scripting/multithreading),
[performance](https://create.roblox.com/docs/performance-optimization/improve).

## UI, input and communication

Use core/device safe insets for foreground controls and deliberate full-bleed
background policy; device cutouts and Roblox core UI are separate constraints.
Use `PreferredInput` and action contexts for dynamic hardware, not TouchEnabled
alone. Released IAS concepts and beta helper widgets have separate status.
TextChatService handles its chat pipeline; arbitrary player-authored UI text
needs its own documented filtering path. Non-yielding chat callbacks and
repeat-safe appearance behavior matter. Verify accessibility preference APIs.
[Input](https://create.roblox.com/docs/input),
[IAS](https://create.roblox.com/docs/input/input-action-system),
[chat](https://create.roblox.com/docs/chat/in-experience-text-chat),
[ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui).

## Animation, audio, lighting and assets

Animator replication depends on its server creation and character ownership;
non-player rigs have server playback requirements. Avoid repeatedly loading
duplicate tracks. Markers drive presentation until the server validates a
gameplay outcome. Preserve valid Sound code; modern audio can use AudioPlayer
and Wire. Check rights, moderation and experience access separately from
collaborator permission; asset classes have different privacy rules. Inspect
imported models for scripts. Use current LightingStyle and project goals rather
than old fixed Technology presets. Measure actual scene/device results.
[Animator](https://create.roblox.com/docs/reference/engine/classes/Animator),
[audio](https://create.roblox.com/docs/audio/assets),
[privacy](https://create.roblox.com/docs/projects/assets/privacy),
[lighting](https://create.roblox.com/docs/environment/lighting).

## Studio tests, cloud and production

Discover actual tool arguments, Studio ID, model side and permissions.
StudioTestService launch is plugin-context work; active test management has
server/client restrictions. CreateVirtualInput may return nil and cannot cover
reserved CoreGui. Simulator APIs do not establish hardware performance.
Paused physics/animations do not stop all scripts/Heartbeat. Every result names
build, mode, side, device/client count and evidence.

Open Cloud endpoints have specific auth, scopes and targets. Instance editing
has beta/class constraints; it is not unrestricted live-world editing.
Place-version upload, audience release, live server behavior and published-server
analytics ingestion are separate evidence. A generic "analytics query API"
requires a verified endpoint and permissions before it is promised.
[Studio MCP](https://create.roblox.com/docs/studio/mcp),
[testing](https://create.roblox.com/docs/studio/testing-modes),
[Open Cloud](https://create.roblox.com/docs/cloud),
[publishing](https://create.roblox.com/docs/production/publishing/publish-games-and-places),
[analytics](https://create.roblox.com/docs/production/analytics).

## Policy and feature status

Check paid-random-item odds and per-player restrictions, including indirect paid
currency and odds-changing boosts. Unknown eligibility remains unresolved.
Experimental script capabilities do not replace application validation or
harness permission. Roadmap dates are plans. Server Authority is released and opt-in. Verify the required Workspace properties and test shared simulation under latency. [Server Authority release](https://devforum.roblox.com/t/4727993) Setting `Workspace.AuthorityMode` to `Server` turns it on and automatically sets the five other required Workspace properties; `Automatic` is the traditional distributed model. The setup page carries no beta notice on 2026-12-05. (Docs) [Server authority model](https://create.roblox.com/docs/projects/server-authority)

Roblox still describes InputActionLabel as a non-publishable Studio beta. Keep a shippable binding-hint fallback. StyleQuery is released. [InputActionLabel announcement](https://devforum.roblox.com/t/4779420) Use the latest dated evidence for each feature.
[Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items),
[capabilities](https://create.roblox.com/docs/scripting/capabilities),
[DevForum status review](../../../docs/research/devforum-review.md).

## Discovery, audience and roadmap

Labels: (Docs) Creator Docs, verified 2026-12-05; (Unverified) Roblox announcement or roadmap target, not a release.

- **Kids and Select.** Evaluation completes at 100 unique plays by highly engaged age-checked users within a 60-day window. Recheck the page before a timed launch. (Docs) Older guidance said 500, then 250 from August 19, 2026; both are superseded (Unverified, DevForum). [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select) · [August change](https://devforum.roblox.com/t/4820164)
- **Discovery signals.** Roblox announced the removal of qPTR on June 15, 2026, replacing it with play-through rate and first-play bounce rate. Qualified play sessions per user remain a separate signal. Treat qPTR advice and older six-signal charts as historical. (Unverified, DevForum; the current Discovery page no longer lists qPTR) [Discovery](https://create.roblox.com/docs/discovery) · [June announcement](https://devforum.roblox.com/t/4684575)
- **Diagnosis order.** When impressions drop, check play-through rate, play days per user, playtime per user and first-play bounce first, across D1, D2–D7 and D8–D28; then co-play days, qualified sessions and spend. (Docs)

**Roadmap, dated September 18, 2026.** Plan against these targets; do not depend on them. Confirm the build, beta setting, docs and release announcement before adoption. (Unverified)

| Capability | Announced target | Plan for now |
| --- | --- | --- |
| Orthographic camera, animated image containers, sprite-sheet import | Late 2026 | Prototype with available tools |
| Client sessions and logs, observability platform | Late 2026 | Keep current logs and profiling |
| Branch and merge, Studio teleports, player-data management | Early 2027 | Keep today's collaboration, deployment and persistence safeguards |
| Native UI blur, new primitive parts | Early 2027 | Isolate replaceable presentation and collision code |
| Offline play, material layering, terrain scattering | Mid 2027 | Optional future work, never a launch dependency |

Sources: [Fall roadmap update](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208), `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/discovery-reference.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/discovery-signals.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/platform-priorities.md`.

## Refresh procedure

For the requested topic: select relevant sources → read current official page
and exact API metadata → check dated release/status evidence → record URL/date,
context and differences → update only applicable guidance → rerun its scenario.
Keep community suggestions separate from API guarantees. Missing/conflicting
evidence stays explicit; verify in the actual target environment when needed.
