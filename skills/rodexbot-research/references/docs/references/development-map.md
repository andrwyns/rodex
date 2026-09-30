# Roblox Development Map

Use this map to select documents before implementation. Paths are relative to the Creator Documentation repository root.

## Core Script Design

- Luau syntax, data structures, functions, type system, and native code generation: `content/en-us/luau/`.
- Script types, locations, services, ModuleScripts, scheduler, multithreading, attributes, debounce, and capabilities: `content/en-us/scripting/`.
- Signals, RemoteEvents/RemoteFunctions, BindableEvents/BindableFunctions, and deferred signal behavior: `content/en-us/scripting/events/`.
- Data model, object placement, replication containers, and client/server boundaries: `content/en-us/projects/data-model.md`, `content/en-us/projects/client-server.md`.

## Security and Networking

- Trust boundaries, remote validation, rate limiting, text and instance risks: `content/en-us/scripting/security/client-server-boundary.md`.
- Defensive design, network ownership, server-side detection, access control, and third-party risks: `content/en-us/scripting/security/`.
- Server authority, prediction, rollback/resimulation, state sync, and debugging simulations: `content/en-us/projects/server-authority/`.

## Gameplay Systems

- Physics, constraints, collision groups, network ownership, and assemblies: `content/en-us/physics/`, `content/en-us/workspace/collisions.md`.
- Raycasts, CFrames, camera, streaming, and Workspace: `content/en-us/workspace/`.
- Characters, humanoids, pathfinding, emotes, and health/name display: `content/en-us/characters/`.
- Input actions, mobile, gamepad, and mouse/keyboard: `content/en-us/input/`.
- Animation, sounds, chat, effects, and environment: `content/en-us/animation/`, `content/en-us/audio/`, `content/en-us/chat/`, `content/en-us/effects/`, `content/en-us/environment/`.

## UI and Player-Facing Behavior

- Screen UI, layouts, sizing, buttons, text input, filtering, proximity prompts, and viewport frames: `content/en-us/ui/`.
- Cross-platform behavior: `content/en-us/projects/cross-platform.md` plus the relevant input and UI guide.

## Persistence, Services, and Publishing

- Search for current `DataStore`, `MemoryStore`, `Teleport`, `MarketplaceService`, or cloud service guidance within `content/en-us/`; then verify members in `content/en-us/reference/engine/`.
- Experience configuration, assets, group ownership, collaboration, updates, and teleports: `content/en-us/projects/`.

## Testing and Diagnostics

- Studio test modes, multi-client, network/device emulation, and scripted tests: `content/en-us/studio/testing-modes.md`.
- Output, Script Analysis, autocomplete, and debugger/editor features: `content/en-us/studio/output.md`, `content/en-us/studio/script-editor.md`.
- Performance: `content/en-us/performance-optimization/`; search for MicroProfiler, Script Profiler, memory, and native-code-generation guidance.

## Engine API Reference

- Overview and format: `content/en-us/reference/engine/README.md`, `content/en-us/reference/engine/overview.md`.
- Classes: `content/en-us/reference/engine/classes/*.yaml`.
- Enums: `content/en-us/reference/engine/enums/*.yaml`.
- Datatypes, libraries, and globals: the matching subfolders under `content/en-us/reference/engine/`.

Read the YAML directly when a task depends on a particular API signature, member security, tags, category, parameter, return type, or thread-safety value.
