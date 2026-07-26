---
name: roblox-docs
description: Develop, debug, and review Roblox experiences and Luau scripts using the local Roblox Creator Documentation source. Use for Roblox Studio or Luau work involving engine APIs, services, client-server replication, RemoteEvents and RemoteFunctions, DataStores, UI, input, physics, characters, performance, security, testing, or Studio diagnostics. Consult the local documentation and Engine API reference before making factual API claims or implementation changes.
---

# Roblox Docs

Use the local Creator Documentation as the primary source of truth. Treat the Engine API reference as read-only but authoritative for class members, event signatures, types, security, tags, and thread-safety metadata.

## Locate Documentation

1. Find the documentation root. Prefer the current repository when it contains `content/en-us`; otherwise ask for its path. The expected checkout is `creator-docs`.
2. Use `scripts/search_docs.py <query> --root <docs-root>` before relying on a guide or API fact. Add `--api` for class/member searches and `--paths` to return only candidate files.
3. Read the matched source before implementing. Use the development map in [references/development-map.md](references/development-map.md) to start in the right area.
4. Search the API YAML for a class, member, event, enum, datatype, library, or global. Do not infer member names or availability from memory.
5. State relevant execution assumptions when they affect the answer: Script type and location, client/server/parallel context, replication boundary, and expected input/output.

## Routing

- Use scripting pages for new Luau code, script setup, and organization questions.
- Use services pages when the user asks which Roblox service to use or where common functionality lives.
- Use module-script pages when the user needs reusable code structure or `require()` behavior.
- Use container-service documentation when the question is about `ServerScriptService`, `ServerStorage`, `ReplicatedStorage`, `StarterGui`, or similar placement.
- Use engine API pages when a specific class, property, method, or event needs exact syntax.

## Develop Features

1. Identify ownership first. Put authoritative state, validation, persistence, rewards, and irreversible actions on the server. Keep input capture, presentation, local prediction, and cosmetic responsiveness on the client.
2. Follow the documented data-model and script-location patterns. Use ModuleScripts for shared abstractions with explicit dependencies.
3. Add Luau types when they clarify nontrivial module or remote contracts. Preserve strictness settings already present in the codebase.
4. Design remote contracts as hostile input boundaries. Validate permission/context, type/shape, values, instance ownership, distance or game-state rules, and request frequency on the server.
5. Keep UI and input adaptive across supported devices. Filter player-entered text where documentation requires it.
6. Prefer documented services and APIs over custom workarounds. Separate reusable gameplay logic from instances and one-off UI wiring.
7. When in doubt, search the exact doc page before making claims about behavior or placement.

## Debug Systematically

1. Reproduce in the smallest Studio test that includes the relevant execution side. Use multi-client and network emulation for replication or latency defects.
2. Read Output errors and Script Analysis diagnostics. Capture the exact error, script location, call path, and whether it occurs on server, client, or both.
3. Verify script placement and RunContext before changing logic. Then inspect object lifetime, `WaitForChild` assumptions, event connections, yielding, and remote direction.
4. For state desyncs, inspect server authority, replication, ownership, and the remote payload. Do not fix a security flaw by trusting client state.
5. For intermittent behavior, inspect task scheduling, deferred events, concurrency, and cleanup. Consider parallel Luau only after confirming thread-safety requirements.
6. For performance issues, measure with documented Studio profiling and test on representative devices. Avoid speculative micro-optimizations.

## Review Checklist

Check each applicable item before finishing:

- Confirm the API and member names against the local reference.
- Confirm execution side, script type, and instance location.
- Keep the server authoritative for security-sensitive state and outcomes.
- Validate every client-triggered action and rate-limit abuse-prone remotes.
- Handle absent or delayed instances deliberately; avoid indefinite yields where failure must surface.
- Disconnect or otherwise clean up connections and transient objects when their owner ends.
- Use appropriate error handling and retries for persistence or service failures.
- Test client-server behavior with more than one simulated client when applicable.
- Consider keyboard, touch, controller, UI scaling, and text filtering when relevant.
- If the page says a feature is Studio-only, do not describe it as available in live experiences.

## Sources and Limits

Use local documents as evidence for repository-backed questions. This checkout is a snapshot, so search official Roblox documentation for facts that may have changed since the snapshot, such as beta availability, current limits, policies, or newly released APIs. Do not claim that an API exists merely because a similarly named API exists.

Read [references/development-map.md](references/development-map.md) for task-to-document routing and [references/debugging-playbook.md](references/debugging-playbook.md) for focused diagnostic flows.
