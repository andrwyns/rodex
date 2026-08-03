---
name: roblox-datastore
 description: Use when designing Roblox player-data schemas, saving or loading, migrations, inventory persistence, UpdateAsync usage, or Studio/live-data separation.
---

# Roblox DataStore

## Boundaries

Do not use for purchase pricing, remote contract design, or generic Luau implementation without persistence.

Use this skill for persistence work.

## Focus

- Server-only access through `DataStoreService`.
- Long-term state such as progress, inventory, and settings.
- Safe reads and writes with `pcall`.
- `UpdateAsync` for merge-style updates when multiple servers may touch the same key.
- `SetAsync` only when you intentionally want a direct overwrite.
- Stable keys, versioned data shapes, and migration plans.
- Studio access only in test environments, never against live production data.
- Data Stores Manager and Open Cloud when you need to inspect or manage data outside the game.

## Workflow

1. Decide what data truly needs to persist between sessions.
2. Pick the store type: standard store for player data, ordered store for rankings.
3. Define the schema and key format before writing data.
4. Load on the server, validate, and fall back to defaults if the read fails.
5. Save with `pcall` and handle write failures without corrupting state.
6. Version the schema so later migrations can detect old saves.
7. If data may be edited by multiple servers, prefer `UpdateAsync` for conflict-safe writes.

## Output

- Say what data is saved, how it is keyed, and who owns it.
- Show the save/load shape in plain terms.
- Call out any migration or recovery risk.
- Mention whether the data should be checked in Studio or through the Creator Hub tools.
