# Roblox Engineering Reference

Compact synthesis of the supplied Roblox DevForum sources. Use it as a decision aid, not as a substitute for current Roblox Creator documentation.

## 1. Architecture goals

- Keep explicit bootstrappers responsible for startup order and dependency wiring.
- Separate server services, client controllers, shared types/constants, components, and configuration. Name modules by responsibility, not vague containers such as `Utils` or `Manager`.
- Keep domain rules testable without Instances where practical. Keep Roblox-service and remote adapters at the boundary.
- Choose modular structure for ownership, testing, and change isolation, not because a framework is fashionable. A custom bootstrapper is valid.

Typical shape:

```text
ReplicatedStorage/Shared/{Types, Config, Constants, Net}
ServerScriptService/Server/{Bootstrap, Services, Components}
StarterPlayer/StarterPlayerScripts/Client/{Bootstrap, Controllers, Components}
ServerStorage/ServerOnly
```

## 2. Module boundaries and state

- Give each ModuleScript one primary responsibility and a narrow public API.
- Avoid hidden mutable globals and circular `require` dependencies. Pass dependencies into constructors or initialize in a known order.
- Model meaningful gameplay phases with explicit state machines or state managers. Define valid transitions and reject impossible actions.
- Use CollectionService for behavior attached to many tagged instances; use object-oriented instances only when per-object state and lifecycle justify them.
- Keep shared modules safe for both sides. Never place secrets or server-only mutation logic in replicated code.

## 3. Clean Luau

- Use `--!strict` where practical, typed exports, typed parameters/returns, guard clauses, early returns, and descriptive names.
- Keep side effects obvious. Avoid deeply nested conditionals, duplicated validation, magic numbers, and broad catch-all modules.
- Prefer `task.spawn`, `task.defer`, and `task.wait` to legacy scheduling APIs. Do not replace polling with faster polling without measuring.

## 4. Server authority

- The client may request an action; the server decides whether it is legal and applies the result.
- Validate player identity from the callback, action type, argument count/types, finite numeric bounds, ownership, permissions, state, cooldown, distance, line of sight where relevant, and rate limits.
- Recompute prices, damage, rewards, inventory deltas, hit results, and progression on the server. Never accept claimed success, amount, target outcome, or position as truth.
- For competitive movement or physics, balance responsiveness with authority. Use prediction/reconciliation where appropriate, reconcile against server state, and constrain network ownership. Never assume a client-owned assembly is trustworthy.
- Server-authority features are version-sensitive; confirm current Studio configuration and limitations.

## 5. Remote security

Treat every RemoteEvent and RemoteFunction as a public API exposed to an adversarial client.

- Prefer one clear request contract per remote or a typed allowlisted routing layer.
- Validate schemas, nested tables, finite numbers, bounded strings, and Instances belonging to expected services/players.
- Add per-player and, when needed, global rate limits. Protect server work and game rules, not merely rapid input.
- Use idempotency or deduplication for purchases, claims, trades, and retried state changes.
- Avoid RemoteFunctions for expensive or attacker-controlled work. Use bounded request/response flows.
- Use reliable remotes for state-changing actions. Use UnreliableRemoteEvent only for disposable high-frequency effects where drops and reordering are acceptable.
- Keep payloads small and bounded; do not use remotes as a database or replication substitute.

## 6. Anti-exploit practice

- Design secure rules first; detection is secondary. A server that rejects invalid state is stronger than a client detector that reports it.
- Log useful server-side evidence with throttling. Avoid automatic bans from one noisy heuristic; account for latency, physics edge cases, and false positives.
- Client checks can improve UX or telemetry but are bypassable. Never let them authorize rewards, purchases, damage, or saved state.

## 7. Player data

- Assign one clear owner to live player data and mutate it through controlled APIs.
- Use session locking or an equivalent profile lifecycle so two servers cannot write the same profile concurrently. Handle load failure, release, shutdown, and retry paths explicitly.
- Validate and migrate stored schemas. Save only authoritative server state. Make currency/item operations atomic at the domain level and retry-safe.
- Prefer a maintained profile/data library when it fits, but explain its lifecycle and operational tradeoffs instead of dropping it in blindly.

## 8. Performance and streaming

- Measure server/client time, memory, network traffic, instance count, and frame impact before optimizing. Use MicroProfiler, Script Performance, logs, and counters where available.
- Prefer event-driven work, bounded loops, batching, caching, and pooling for genuinely repeated high-cost objects. Avoid creating/destroying many Instances per frame.
- StreamingEnabled means clients may lack descendants temporarily or permanently. Handle streaming in/out and never use client visibility as an authority signal.
- Reduce replication with ServerStorage and compact state changes rather than large snapshots.
- Parallel Luau and Actors require thread-safety and scheduling awareness. Use them only for measured CPU-bound work that fits their communication constraints.

## 9. Cleanup and audio

- Every event connection, task, promise, instance, and temporary resource needs an owner and cleanup path when players, rounds, components, or tools leave scope.
- Use a cleanup abstraction only if it makes ownership and cancellation clearer. Weak references do not replace lifecycle cleanup.
- Watch for connections created repeatedly inside callbacks, closures retaining player/instance graphs, and loops outliving their subject.
- Centralize audio policy and reuse sound assets. Avoid per-frame sound creation and uncontrolled client replication.

## 10. Testing and delivery

- Unit-test pure rules and validators; integration-test service boundaries and remote contracts; play-test replication, streaming, respawns, shutdown, and reconnects.
- Test hostile inputs: wrong types, missing arguments, huge tables/strings, invalid Instances, out-of-range numbers, repeated requests, stale state, and cross-player targets.
- Reproduce Rojo/Wally workflows in CI with formatting, linting, type checks, builds, and tests. Keep Studio-only checks explicit.
- Open Cloud or external execution tools require current API, permission, and secret-handling verification.

## 11. Source map

The supplied discussions cover server authority; remote security, rate limits, schemas, and payloads; architecture, clean code, state machines, and CollectionService; ProfileStore/DataStore safety; strict Luau; testing and CI; StreamingEnabled; memory leaks; audio; networking libraries; parallel Luau; prediction; network ownership; and authoritative projectiles. Use the original URLs from the user request for topic-specific attribution and prefer official Creator documentation for normative API claims.
