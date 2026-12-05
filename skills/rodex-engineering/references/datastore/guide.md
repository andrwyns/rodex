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

## Limits, retries and verification

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

- Per-server standard read and write budgets each default to 60 + numPlayers × 40 per minute, and an `UpdateAsync` call spends from both (Docs). Spread autosaves with a random initial offset per player.
- A key name holds at most 50 characters and a value 4,194,304 characters; one key allows 25 MB per minute of reads and 4 MB per minute of writes across all servers (Docs). Keep each player in one record well under the value limit.
- Retry transient failures with exponential backoff plus random jitter, cap both delay and attempts, and do not retry invalid requests (Docs). Keep retries ordered per key so an older write cannot land after a newer one.
- A failed write response does not prove the write was rejected. Reconcile from the stored value before repeating non-idempotent work.
- Keep one authoritative record per player. A locked profile plus a separate blob for part of the state diverged in an inspected game (Field note). Put related state in the locked record, or commit a pointer to it through that record.
- Mark a daily reward or quest claim in the same in-memory update that credits it (Field note).

Verification matrix: failed first load, missing key, timeout after a write, overlapping saves, lock loss, duplicate receipt, crash after a grant, rejoin on another server, shutdown with a write pending, and old, malformed and future schema versions. Run the persistence cases in a separate test experience, never against production data.

Sources: [Data store limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [Data store best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices), [Player data and purchasing](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing), `memory_workspace/wiki/roblox/91-shared-references/reference/persistence-transactions.md`, `memory_workspace/wiki/roblox/08-scripting-and-apis/research/2026-10-30-roblox-development-handbook/README.md`.

## Output

- Say what data is saved, how it is keyed, and who owns it.
- Show the save/load shape in plain terms.
- Call out any migration or recovery risk.
- Mention whether the data should be checked in Studio or through the Creator Hub tools.
