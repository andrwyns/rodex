---
name: roblox-architecture
description: Design Roblox project structure, system boundaries, and code organization. Use when the user wants scalable architecture or a refactor plan.
---

# Roblox Architecture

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
