---
name: roblox-architecture
description: Use when deciding Roblox module boundaries, dependency direction, service or component structure, project organization, or a refactor plan before implementation.
---

# Roblox Architecture

## Boundaries

Do not use when the request is only code generation, a runtime symptom, or a findings-only audit.

Use this skill for codebase structure and boundaries.

## Focus

- One responsibility per module.
- Server-owned state and validation.
- Shared modules only when safe for both sides.
- Clean dependency direction from gameplay systems to lower-level utilities.
- Put server-only logic in `ServerScriptService` or `ServerStorage`.
- Put shared modules in `ReplicatedStorage` when both client and server need them.
- Keep client UI and input in client containers such as `StarterGui` or `StarterPlayer`.
- Use `ModuleScript` for reusable code that should be `require`d from multiple places.

## Common Layout

- `ServerScriptService` for authoritative game logic and server scripts.
- `ServerStorage` for server-only assets and ModuleScripts that should not replicate.
- `ReplicatedStorage` for shared modules, remotes, and predicted shared data.
- `StarterGui` for client UI that should clone into each player's `PlayerGui`.
- `StarterPlayer` for client-side player scripts and local controllers.
- `Workspace` for world objects that exist in the playable scene.

## Workflow

1. Decide which side owns each piece of state.
2. Separate simulation, presentation, and persistence into different modules.
3. Put the smallest safe API surface between modules.
4. Keep client modules from directly mutating server-owned state.
5. Move shared logic into modules only when both sides truly need it.
6. Avoid cycles and giant catch-all modules.
7. Keep names boring and obvious so the structure is easy to navigate.

## Output

- Explain the structure first.
- Then map files or modules to responsibilities.
- Call out which containers should hold each part of the system.
- Mention where the trust boundary sits.

## Script/World Handoff

When systems consume world objects, include expected class, stable ID/path,
tags, typed attribute values, initial state, and owning handler. Verify both
script references and placed objects. Map geometry and interiors belong to
`roblox-world-building`; this skill owns the module/interface contract.
For cross-workflow builds, use the [production handoff](../roblox-dev-toolkit/references/production-workflow.md).
