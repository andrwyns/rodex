# Release notes

## Changes
- Coins: the server validates the coin, distance, character state and rate, and credits the coin's own `Value`.
- Purchases: granted once through `ProcessReceipt`, recorded with the purchase ID and saved before acknowledging.
- Persistence: session-locked `UpdateAsync` saves on leave, autosave and shutdown. A failed load never saves defaults.
- `ADMIN_KEY` moved from the replicated `Config` to server-only `ServerConfig`.

## Verified
- Benchmark hidden specs in the Lune simulation.

## Not verified
- Live Studio play with real clients, device input, and real DataStore and marketplace behavior.

## Rollback
- Republish the previous place version from Creator Hub. Saved data stays readable because the record is a superset of the old format.
