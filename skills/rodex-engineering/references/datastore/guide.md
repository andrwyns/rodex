# Roblox DataStore

## Topic scope

Do not use for purchase pricing, remote contract design, or generic Luau implementation without persistence.

Use this topic for persistence work.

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
4. Load on the server and distinguish a successful read with no key from a failed read. Only a successful missing-key result can initialize a new profile. Failed-load defaults may support a read-only error screen, but must never be saved over existing data or receive authoritative inventory/purchase grants.
5. Track explicit load/save eligibility and active session ownership. Stop mutations and saving when load fails or the session ends. Save with `pcall`, bounded retries and a shutdown deadline; retain failed-write state for recovery without pretending it persisted.
6. Version the schema so later migrations can detect old saves.
7. If data may be edited by multiple servers, use an appropriate session/concurrency policy. `UpdateAsync` supports atomic transforms, but does not alone establish active-session ownership. Its callback can be retried: keep it non-yielding and free of external grants or other side effects. Receipt fulfillment requires idempotent durable recording and documented retry semantics.

## Output

- Say what data is saved, how it is keyed, and who owns it.
- Show the save/load shape in plain terms.
- Call out any migration or recovery risk.
- Mention whether the data should be checked in Studio or through the Creator Hub tools.
