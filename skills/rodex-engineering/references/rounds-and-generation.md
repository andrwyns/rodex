# Rounds, matchmaking and procedural generation

Use this topic for round-based games, intermissions, map rotation, lobby-to-match teleports, cross-server queues, seeded randomness, loot rolls and generated maps. Combat rules live in [actions and game feel](production/actions-and-game-feel.md).

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

## Round state machine

Run lobby and match in one server first. Use a separate match place only when maps are too large to keep loaded or the game needs matching across servers.

- Drive `Waiting → Intermission → Playing → Results` from one server state machine updated each Heartbeat, so timers live in one place and tests can advance time without waiting. [RoundService](../../../roblox/src/server/RoundService.luau) implements these states on [StateMachine](../../../roblox/src/shared/StateMachine.luau).
- Publish `RoundState` and `RoundEndsAt = workspace:GetServerTimeNow() + duration` as attributes when the state changes. Clients count down locally, so no remote fires each second.
- Lock participants at round start. Late joiners spectate or wait. Death or leaving eliminates a participant; also treat a player whose `Parent` is `nil` as gone.
- Count only players whose data loaded as eligible for rewards. Decide whether a timeout rewards every survivor or none. Grant rewards through the profile owner and checkpoint the save at round end, not only on leave.
- The map is part of the round. Clone it from ServerStorage on round start, own it and every round connection with one [Cleanup](../../../roblox/src/shared/Cleanup.luau), destroy it on round end, and respawn players in the lobby. Rotate maps from an ordered list without repeating the last one.
- Round reset must also remove projectiles, effects, temporary welds and connections, or they leak into the next round (Unverified).
- Clear per-round flags such as `InBattle` after the return teleport or respawn, not before it (Field note).

## Cross-server matchmaking

- **Reserved match servers.** On the lobby server, set `TeleportOptions.ReservedServerId` to `HttpService:GenerateGUID(false)` and call `TeleportService:TeleportAsync`. The first teleport with a new ID creates the server; reusing the ID routes later players there (Docs). `ReserveServer` is deprecated (Docs).
- `TeleportAsync` can be called only from server scripts (Docs). Wrap it in `pcall` and retry a bounded number of times. A teleport can still fail without an error and fire `TeleportInitFailed` (Docs), so keep players in the lobby flow until they actually leave.
- Teleport data is visible to the client and unencrypted (Docs). Pass only small, non-secret hints; the match server re-reads profiles and entitlements itself.
- Cross-lobby queues fit memory store queues or sorted maps: the memory quota is 64 KB + 1.2 KB per user and the request quota is 1000 + 120 per concurrent user per minute, both game-wide (Docs). Let one server at a time form matches by claiming entries atomically.
- Give every memory store entry the shortest workable expiration; the allowed range is 0 to 3,888,000 seconds, which is 45 days (Docs). Short expirations stop crashed servers from leaving ghost entries.
- MessagingService messages are capped at 1 kB, usually arrive within 1-2 seconds, and delivery is best effort (Docs). Never use a message as the only record of anything important.
- [Matchmaking](matchmaking.md) describes the tested queue, matcher lease, teleport hand-off and arrival checks built on these facts, with failure modes and acceptance criteria.

Check current quotas through [rodex-research](../../rodex-research/references/current-platform.md) before building on them.

## Seeded generation

- Use one `Random.new(seed)` object per purpose, such as layout, loot or weather. Do not reseed the global `math.random` for gameplay: other scripts share it and results stop being reproducible.
- Generate on the server and replicate the result. Clients may rebuild cosmetic detail from the same seed; gameplay geometry and loot come from the server.
- Prefer assembling authored rooms or tiles from ServerStorage, snapped by grid or attachment, over generating raw parts. Authored pieces keep collision, lighting and art quality under control.
- Weighted roll: sum the weights, draw `rng:NextNumber() * total`, subtract weights until the draw reaches zero, and fall back to the last entry for float edge cases.
- After placing rooms, check that the spawn reaches every goal before opening the round. A breadth-first search over the grid is enough for tiles; use a computed path only for the final check.
- Budget the work. Build each chunk outside the DataModel, parent it once, then yield with `task.wait()` before the next chunk. Chunk voxel terrain writes the same way ([terrain generation](../../rodex-world/references/terrain/guide.md#generate-terrain-from-noise)); prop scattering and placement validation are in [procedural environments](../../rodex-world/references/procedural/guide.md).
- Normalize stacked modifiers with an explicit combination table, so two effects that merge into a third always resolve the same way, and index eligible objects per owner instead of scanning descendants (Unverified).

```lua
local function roll(rng: Random, entries: { { id: string, weight: number } }): string
	local total = 0
	for _, entry in entries do
		total += entry.weight
	end
	assert(total > 0, "roll needs a positive total weight")
	local pick = rng:NextNumber() * total
	for _, entry in entries do
		pick -= entry.weight
		if pick < 0 then
			return entry.id
		end
	end
	return entries[#entries].id
end
```

## Tests

1. Round spec: Waiting and Intermission swap on player churn, last one standing ends the round, and the loop restarts.
2. Two clients: one leaves during intermission, one leaves mid-round, one joins mid-round.
3. After every round end, Workspace has the same instance count as before.
4. Client countdowns agree with the server attributes within a frame under added latency.
5. The same seed gives the same layout and loot sequence twice; 1,000 rolls match the weights within tolerance.
6. Generation does not freeze the server, every generated map passes the connectivity check, and cleanup leaves no orphan instances.

None of the generation code above was run in Studio (Unverified).

Sources: [Teleport between places](https://create.roblox.com/docs/projects/teleport), [Teleport service reference](https://create.roblox.com/docs/reference/engine/classes/TeleportService), [Memory stores](https://create.roblox.com/docs/cloud-services/memory-stores), [Cross-server messaging reference](https://create.roblox.com/docs/reference/engine/classes/MessagingService), [Workspace:GetServerTimeNow](https://create.roblox.com/docs/reference/engine/classes/Workspace#GetServerTimeNow).
