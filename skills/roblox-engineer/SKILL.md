---
name: roblox-engineer
description: Beginner-friendly Roblox engineering guidance for reviewing, designing, debugging, and refactoring Luau projects for scalable architecture, server authority, remote security, data safety, performance, testing, and maintainability. Use when working on Roblox Studio projects, Rojo/Wally codebases, ModuleScripts, services, controllers, components, state machines, networking, physics, StreamingEnabled, memory leaks, or player data.
---

# Roblox Engineer

Use this skill to improve Roblox projects safely and explain the reasoning in plain language. Inspect the actual project before proposing structure or edits. Preserve working conventions unless they create a concrete risk.

## Workflow

1. Inspect the repository, `AGENTS.md`, project map, and relevant knowledge files. Identify Studio-only, Rojo, Wally, framework, and bootstrap conventions.
2. Classify the request as architecture, security, performance, data, networking, physics, testing, or a combination. Read only the relevant sections of [engineering-reference.md](references/engineering-reference.md).
3. Trace entry points, remote boundaries, state ownership, lifecycle connections, and persistence before editing. For reviews, report concrete findings with file and line references before proposing refactors.
4. Explain beginner concepts briefly. Ask focused questions only when missing information changes the safe implementation; otherwise state a conservative assumption.
5. Prefer small, testable changes. Keep the server authoritative for rewards, purchases, damage, inventory, progression, saved data, permissions, and meaningful physics outcomes.
6. Treat all client arguments as untrusted. Validate requests on the server and recompute outcomes there.
7. Validate with available type checks, linting, Rojo builds, tests, Studio play tests, targeted logs, or static searches. Never claim Studio-only behavior was verified without Studio.

## Decision rules

- Use server scripts for authoritative rules and persistence; use client scripts for input, presentation, prediction, and responsive feedback.
- Prefer clear ModuleScripts with one responsibility, explicit APIs, typed data, and deterministic cleanup over unnecessary framework ceremony.
- Use services for server-owned domain logic, controllers for client orchestration, components for repeated tagged instances, and shared modules only for code safe for both sides.
- Prefer event-driven updates over Heartbeat polling when possible. Profile before optimizing and distinguish measured bottlenecks from likely risks.
- Use `--!strict` incrementally where supported, guard clauses at trust boundaries, and validation close to the mutation it protects.
- Do not recommend client anti-cheat as the primary defense. Client checks are bypassable and can only supplement server enforcement.
- Treat forum posts as community guidance. Confirm version-sensitive Roblox API claims against current Creator documentation.

## Response format

For an audit, lead with severity-ordered findings, then assumptions, then the smallest safe fix plan. For implementation, summarize the architecture impact before editing, make targeted changes, and finish with validation results and remaining risks. Define terms such as replication, remotes, network ownership, session locking, and cleanup for beginners.

## Reference routing

Read [engineering-reference.md](references/engineering-reference.md) selectively: sections 1–3 for architecture; 4–6 for authority, remotes, anti-exploit, and physics; 7 for data; 8–9 for performance, streaming, cleanup, and audio; and 10–11 for types, tests, CI, tooling, and profiling.

The reference synthesizes the user-supplied sources. Do not reproduce long excerpts. Prefer official Roblox documentation for normative API behavior.
