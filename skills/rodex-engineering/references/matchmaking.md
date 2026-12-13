# Cross-server matchmaking and teleports

Use this topic when lobby servers queue players for a separate match place. A single-server round loop belongs in [rounds and generation](rounds-and-generation.md). [Matchmaker](../../../roblox/src/server/Matchmaker.luau) implements the design below; its specs simulate memory stores and teleports in Lune and are not engine evidence.

Evidence labels: `(Docs)` stated by Creator Docs, checked 2026-12-13; `(Spec)` enforced by a Lune spec; `(Unverified)` design choice or starting value, measure it in a published test experience.

## Architecture

1. **Tickets.** Each party is one entry in a per-mode sorted map: key = ticket ID, sort key = enqueue time, so an ascending range read returns the oldest tickets first. Sorted maps order numeric sort keys first, followed by string sort keys, followed by items with no sort key (Docs). The owning lobby refreshes the entry's expiration every heartbeat; a crashed lobby's tickets expire on their own.
2. **Why not a queue.** Creator Docs suggest queues for skill-based matchmaking, but `MemoryStoreQueue:RemoveAsync()` removes the items of one `ReadAsync` call by its read ID, and a call after the invisibility timeout has no effect (Docs). Unprocessed items reappear after that timeout, 30 seconds by default (Docs). There is no per-item cancel or expiration refresh, so leftovers from a partial match and players who leave the lobby cannot be handled per ticket. Sorted maps give per-key updates, removal and a 200-item range read (Docs).
3. **One matcher per mode.** Every lobby tries to take a lease entry for the mode with a sorted-map `UpdateAsync` that aborts when another holder is present. The lease's own expiration frees it after a crash, so no cross-server clock comparison is needed. The holder ID is a GUID, because `JobId` is empty in Studio Test mode (Docs).
4. **Claims are the safety guarantee.** A lease can outlive a paused server, so each ticket is claimed with a sorted-map `UpdateAsync` that only accepts a `waiting` ticket of the expected party size. A changed key reruns the transform with the latest value and returning `nil` cancels the write (Docs), so a ticket joins at most one match (Spec).
5. **Reservation before claims.** The matcher generates `matchId` and a reserved server ID on the server, writes the match record (`forming`, members, place) keyed by that ID, claims the tickets, then marks the record `ready`. Any failure releases its own claims and deletes the record (Spec).
6. **Hand-off.** Each lobby teleports only its own players once its ticket is claimed and the record is `ready`. It sets `TeleportOptions.ReservedServerId` to the stored ID; the first teleport with a new ID creates the server and later ones join it (Docs), so retries and other lobbies reach the same server. A group teleport is limited to 50 players per call (Docs). The ticket is removed only after its players have left the lobby.
7. **Destination.** `Matchmaker.receive` reads the record by `game.PrivateServerId`, which equals the `ReservedServerId` in production (Docs). It admits listed members, rejects everyone else and calls `onReady` when all members arrive or `arrivalTimeout` passes with `minPlayers`; otherwise `onAbandon`. Start a [RoundService](../../../roblox/src/server/RoundService.luau) from `onReady` with `isEligible = receiver:isAdmitted`.

## Failure modes

| Failure | Handling | Bound (defaults) |
| --- | --- | --- |
| Lobby crashes | Its tickets stop being refreshed and expire | `ticketTtl` 30 s |
| Matcher crashes mid-match | Lease expires; owning lobbies return unconfirmed claims to `waiting` with the original sort key | `leaseTtl` 15 s, `claimTimeout` 30 s |
| Stalled matcher resumes | Its claims fail on tickets already matched; it releases and deletes its record | A record write, one failed claim and a delete |
| `TeleportAsync` errors | Retried; then the party is requeued at its original place | `teleportAttempts` 3, `retryDelay` 2 s |
| `TeleportInitFailed` | Retried per player with the event's options; `Flooded` waits longer; other results requeue | `floodDelay` 15 s |
| Player never leaves | Re-sent after `departTimeout`, then requeued | `departTimeout` 30 s |
| Partial party arrives | Missing members never block the round; the destination starts or abandons at the timeout | `arrivalTimeout` 60 s |
| Stale or malformed entries | Expiration removes them; the matcher skips non-`waiting` or malformed values | `ticketTtl` |
| Memory store outage | Enqueue fails closed; heartbeats recreate an expired waiting ticket with its original sort key | Next heartbeat |

`TeleportInitFailed` fires once per player for a failed group teleport, and its options are a new object populated with the necessary parameters to retry the teleport and send the player to the exact same destination (Docs). A match can therefore start short-handed; decide per game whether to backfill or end it.

## Quotas

Memory stores share one game-wide budget: the memory quota is 64 KB + 1.2 KB per user and the request quota is 1000 + 120 per concurrent user per minute; expirations must be 0 to 3,888,000 seconds (Docs). Range reads consume units based on the number of returned items (Docs). A sorted map or queue resides on a single partition, where throttling can begin around 30,000 request units per minute (Docs, an estimate Roblox may change); keep one ticket map per mode and shard a mode before it nears that rate.

The design's cost per lobby server and heartbeat is one unit per ticket and one per mode lease, plus a range read for the lease holder. A formed match adds about 2 + 2 × tickets units: the record write and confirmation, one claim per ticket and one record read per owning lobby (Unverified). With a 5-second heartbeat a solo ticket costs 12 units per minute, a tenth of its player's 120-unit share. Keep values small; sorted maps have a key size limit of 128 characters, a value size limit of 32 KB, and a sort key size limit of 128 characters (Docs).

## Teleport data privacy

Teleport data is visible to the client and unencrypted (Docs), and a destination reads it with `Player:GetJoinData()`. That data is guaranteed to have been sent by a Roblox server in the past 48 hours with that player, yet as this data is transmitted by the client, it can still potentially be abused by an exploiter (Docs). Send only `matchId` and mode as a logging hint. Keep reserved server IDs, rosters, teams and entitlements in the match record; Roblox advises generating IDs on the server to prevent clients from predicting or controlling reserved server IDs (Docs). The match record is the only admission authority (Spec).

## Acceptance criteria

1. No ticket appears in two `ready` match records: 0 duplicates over 1,000 logged matches in a published test experience; the stalled-matcher spec covers the simulated case.
2. Tickets of a stopped lobby disappear within `ticketTtl` + 5 s; a new matcher takes over within `leaseTtl` + one heartbeat.
3. A failed teleport returns the party to `waiting` with its original sort key within `teleportAttempts` × (`retryDelay` + teleport time), or `floodDelay` when flooded.
4. The destination admits 0 players outside the record, including players with forged or stale teleport data, and calls `onReady` or `onAbandon` within `arrivalTimeout` + 1 s.
5. Request units stay below 25% of the budget for the 10-ticket spec. Live, the memory store observability dashboard shows no `TotalRequestsOverLimit` or `PartitionRequestsOverLimit` at target concurrency.
6. Team Test: two lobbies send one match to one reserved server. These values can differ in Team Test, though they match in production (Docs), so pass `serverId` to `Matchmaker.receive` explicitly there.

Not covered: backfill, pagination past the oldest 200 tickets per mode, queue sharding and region detection.

Sources: [Memory stores](https://create.roblox.com/docs/cloud-services/memory-stores), [Memory store queue](https://create.roblox.com/docs/cloud-services/memory-stores/queue), [Memory store sorted map](https://create.roblox.com/docs/cloud-services/memory-stores/sorted-map), [MemoryStoreQueue](https://create.roblox.com/docs/reference/engine/classes/MemoryStoreQueue), [MemoryStoreSortedMap](https://create.roblox.com/docs/reference/engine/classes/MemoryStoreSortedMap), [Teleport between places](https://create.roblox.com/docs/projects/teleport), [Teleport to private servers](https://create.roblox.com/docs/projects/teleport-private-servers), [TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService), [Player:GetJoinData](https://create.roblox.com/docs/reference/engine/classes/Player#GetJoinData).
