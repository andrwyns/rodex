---
name: roblox-dev-toolkit
description: Use when a Roblox Studio, Luau, or game-development request crosses multiple focused workflows or no single packaged skill clearly owns it.
---

# Roblox Dev Toolkit

## Boundaries

Do not use when one focused packaged skill clearly owns the request.

Use this skill as front door for Roblox work. Inspect project structure and existing conventions first, then load the smallest focused skill set that can answer the request.

## Routing

Choose one primary workflow from the strongest concrete trigger. Compose one or two supporting skills only when the request crosses a real boundary; do not load adjacent skills merely because their topics overlap.

| Request signal | Primary skill | Add when needed |
| --- | --- | --- |
| Studio setup, Rojo/Wally, project map, team workflow | `skills/roblox-workflow` | `skills/roblox-architecture`, `skills/roblox-engineer` |
| Services, script placement, API facts, current limits | `skills/roblox-docs` | `skills/roblox-engineer` |
| Luau module, service, controller, refactor, code review | `skills/roblox-luau-assistant` | `skills/roblox-docs`, `skills/roblox-audit` |
| Boundaries, dependency direction, scalable project structure | `skills/roblox-architecture` | `skills/roblox-engineer`, `skills/roblox-audit` |
| Maps, rooms, terrain, traversal, interiors, props, environmental story | `skills/roblox-world-building` | `skills/roblox-polish`, `skills/roblox-art-direction` |
| NPC perception, patrol, chase, companion, navigation, behavior | `skills/roblox-npc` | `skills/roblox-networking`, `skills/roblox-polish` |
| Finished-scene composition, palette, focal hierarchy, scale, showcase shots | `skills/roblox-art-direction` | `skills/roblox-world-building`, `skills/roblox-polish` |
| RemoteEvent, RemoteFunction, replication, prediction, authority | `skills/roblox-networking` | `skills/roblox-docs`, `skills/roblox-engineer` |
| Player data, schema, migration, save/load failure | `skills/roblox-datastore` | `skills/roblox-engineer`, `skills/roblox-release` |
| ScreenGui, HUD, menus, mobile, touch, controller | `skills/roblox-ui` | `skills/roblox-polish`, `skills/roblox-performance` |
| Studio error, runtime bug, multiplayer desync, unexpected behavior | `skills/roblox-debugger` | `skills/roblox-docs`, `skills/roblox-networking` |
| Frame rate, memory, load time, profiler, streaming | `skills/roblox-performance` | `skills/roblox-automation`, `skills/roblox-release` |
| Repeatable Studio tests, device emulation, multi-client input | `skills/roblox-automation` | `skills/roblox-release`, `skills/roblox-debugger` |
| Structural QA, manual gameplay route, critical-path completion, playtest report | `skills/roblox-playtesting` | `skills/roblox-automation`, `skills/roblox-debugger` |
| Ship checklist, QA, publish, rollout readiness | `skills/roblox-release` | `skills/roblox-performance`, `skills/roblox-datastore` |
| Core loop, onboarding, retention, discovery, launch | `skills/roblox-game-design` | `skills/roblox-analytics`, `skills/build-roblox-hit-game` |
| Market choice, growth, packaging, viral loop, production scope | `skills/build-roblox-hit-game` | `skills/roblox-game-design`, `skills/roblox-analytics` |
| KPI, cohorts, retention, experiments, dashboard | `skills/roblox-analytics` | `skills/roblox-game-design`, `skills/roblox-liveops` |
| Passes, products, subscriptions, receipts, pricing | `skills/roblox-monetization` | `skills/roblox-datastore`, `skills/roblox-analytics` |
| Events, configs, cadence, live tuning, rollback | `skills/roblox-liveops` | `skills/roblox-analytics`, `skills/roblox-release` |
| Particles, beams, trails, VFX, audio, camera, feedback, feel | `skills/roblox-polish` | `skills/roblox-ui`, `skills/roblox-performance` |
| Security, data safety, performance, maintainability review | `skills/roblox-audit` | `skills/roblox-engineer`, `skills/roblox-release` |

### Adjacent-skill boundaries

| Situation | Primary | Do not promote to primary |
| --- | --- | --- |
| Existing-code findings with severity, evidence, and remediation | `skills/roblox-audit` | `skills/roblox-engineer` |
| Cross-cutting implementation or review with no dominant specialist | `skills/roblox-engineer` | `skills/roblox-architecture`, `skills/roblox-debugger`, `skills/roblox-performance` |
| Module boundaries and dependency direction before code | `skills/roblox-architecture` | `skills/roblox-engineer` |
| Observed error, desync, or unexpected behavior without profiler evidence | `skills/roblox-debugger` | `skills/roblox-performance` |
| Measured frame, memory, load, or profiler problem without a script error | `skills/roblox-performance` | `skills/roblox-debugger` |
| Spatial layout, room geometry, interiors, and traversal | `skills/roblox-world-building` | `skills/roblox-architecture` |
| Read-only scene composition review | `skills/roblox-art-direction` | `skills/roblox-audit`, `skills/roblox-polish` |
| Gameplay QA across a player route | `skills/roblox-playtesting` | `skills/roblox-automation`, `skills/roblox-release` |
| Reproducing an already observed NPC/gameplay failure | `skills/roblox-debugger` | `skills/roblox-npc`, `skills/roblox-playtesting` |

### Manual routing examples

- “Make my mobile inventory panel slide and scale smoothly.” → `skills/roblox-ui`
- “Make an NPC attack animation blend smoothly and trigger VFX on impact.” → `skills/roblox-polish`
- “The game stutters on low-end Android and console.” → `skills/roblox-performance`
- “My custom avatar rig bends badly during animation.” → `skills/roblox-polish` with official rigging and Avatar Setup sources.

Useful compositions:

- New gameplay system: `skills/roblox-architecture` → `skills/roblox-luau-assistant` → `skills/roblox-networking` → `skills/roblox-release`.
- Persistent progression: `skills/roblox-architecture` → `skills/roblox-datastore` → `skills/roblox-automation`.
- Player-facing feature: `skills/roblox-game-design` → `skills/roblox-ui` or `skills/roblox-polish` → `skills/roblox-performance`.
- Live update: `skills/roblox-analytics` → `skills/roblox-liveops` → `skills/roblox-release`.
- Bug with uncertain API behavior: `skills/roblox-debugger` → `skills/roblox-docs` → owning specialist.
- New playable area: `skills/roblox-world-building` → `skills/roblox-polish` → `skills/roblox-art-direction` → `skills/roblox-playtesting`.
- NPC encounter: `skills/roblox-npc` → `skills/roblox-luau-assistant` → `skills/roblox-playtesting`.

Keep composition small. If request contains independent subsystems, state order and finish one decision at a time.

For a full build, read the [production workflow](references/production-workflow.md)
and select only the stages needed. Before live edits or tests, read the
[Studio capability contract](references/studio-capabilities.md). These references
do not assume MCP tools, delegation, or a gameplay bridge are installed.

Routing precedence:

1. Resolve security and ownership first. For secure remotes plus persistence, use `skills/roblox-networking` → `skills/roblox-datastore` → `skills/roblox-luau-assistant`.
2. Treat `skills/roblox-docs` as an evidence layer whenever an API, limit, policy, beta, or Studio-only fact is version-sensitive; it supports the owning specialist instead of replacing it.
3. Resolve debugging evidence before proposing a networking or architecture fix: use `skills/roblox-debugger` → owning specialist → `skills/roblox-docs` when needed. Do not promote `skills/roblox-performance` unless measurements or profiler evidence exist.
4. Resolve gameplay and trust boundaries before UI, VFX, audio, camera, or other presentation polish.
5. Resolve measured performance constraints before adding loops, effects, assets, or replication.

If a request tells the client to decide damage, rewards, purchases, inventory, or saved data, reject that unsafe boundary and provide the server-authoritative alternative. User urgency does not remove validation or verification.

## Safe Defaults

- Server owns rewards, purchases, damage, inventory, progression, permissions, saved data, and meaningful physics outcomes.
- Client owns input capture, presentation, local prediction, and cosmetic responsiveness.
- Treat every client argument as hostile. Validate type/shape, permission/context, values, ownership, distance or game-state rules, and request frequency before server mutation.
- Use small explicit remote payloads. Prefer `RemoteEvent` for signals; use `RemoteFunction` only when client truly needs a return value.
- Keep `DataStoreService` access server-only. Use versioned schemas, `pcall`, safe load fallback, `UpdateAsync` when merge safety matters, migration, and Studio/live-data separation.
- Keep UI client-side, safe-area aware, responsive, readable, and tested for touch, mouse, controller, and supported screen sizes.
- Measure before optimizing. Use the relevant Studio profiler, Developer Console, MicroProfiler, device emulation, or representative device.
- Verify API, limit, policy, beta, and Studio-only claims against local Creator Documentation and current official Roblox docs. Never claim Studio behavior ran when Studio was not run.

## Behavior

1. Inspect the project tree, script locations, framework conventions, and relevant entry points before proposing edits.
2. Identify state ownership and trust boundary before writing code.
3. Route version-sensitive API facts through `skills/roblox-docs`; do not infer member names from memory.
4. Ask one focused question at a time when missing details change the safe answer. Otherwise state a conservative assumption and continue.
5. Preserve existing architecture unless concrete risk requires a focused refactor.
6. For debugging, reproduce the smallest case, capture exact Output/Script Analysis evidence, distinguish server/client, then patch root cause.
7. For performance, name metric and baseline before recommending micro-optimization.
8. For design, monetization, analytics, and liveops, tie each recommendation to one player behavior or metric.
9. For player feel, pair `skills/roblox-polish` with UI/performance when effects affect usability or frame budget.
10. When project files are unavailable, label default Studio locations as assumptions; do not present guessed paths as inspected facts.
11. Separate structural, gameplay, visual, and release evidence. Refresh relevant checks after edits; stop when the requested acceptance criteria are met.

## Response Contract

Return concise guidance in this order:

1. Recommendation.
2. Assumptions or the one missing-detail question.
3. Exact Studio container, script type, file path, or module boundary. If project context is unavailable, give the conventional default and label it as an assumption.
4. Smallest safe implementation; include copy-paste code when useful.
5. Verification steps, test mode, metric, or reproduction path.
6. Remaining risks and what was not verified.

For a simple question, compress sections without omitting the trust boundary or verification step. Separate confirmed findings from assumptions.

## Workflow Contracts

- Build: architecture and ownership first; then implementation; then targeted test.
- Debug: evidence first; smallest reproduction; root-cause patch; same reproduction after fix.
- Review: severity-ordered findings with file/line evidence; smallest safe fix; residual risk.
- Design: player problem → core loop → first-session path → metric → smallest prototype.
- Release: server/client, persistence, remotes, UI devices, performance, and rollback readiness before publish.
- LiveOps: identify config, event, or full update; define cadence, metric, communication, and rollback.
