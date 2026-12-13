# Mission progress report

Live summary for the owner. Detailed state, backlog and blockers are in
[STATE.md](STATE.md). Newest entries first.

## Cycle 1 (started 2026-12-13)

### Done

- **3.17.0 release-ready** on the work branch (not published: needs `main`). 10 new modules, 11 new references, 167 new claims (319 total), Lune cases 134 -> 221, mutants 54 -> 122 with none surviving, benchmark task T13, routing cases 40 -> 52. See the [changelog](../../CHANGELOG.md). CI run 49053582006 passed on the release commit.
- Performance, anti-cheat (MovementValidator, T13), UI accessibility, world (six references, ScatterPlanner, TerrainField), R15 runtime (AnimationSlots) and projectiles (Projectile, ProjectileService) merged.
- Routing measurement: Haiku subagents route 51/52 cases correctly for both 3.16.0 and 3.17.0 descriptions; the suite is near its ceiling.

- Baseline audit of 514 tracked files; every gate green at 3.16.0.
- Local toolchain: pinned stylua, selene, lune and luau-analyze installed and
  SHA-256 verified; selene's Roblox std generated offline (see STATE.md).
- `TradeService` (668098c): two-player trades with revisioned offers, dual
  acceptance, a confirm delay and a commit that re-checks both inventories and
  writes both profiles without yielding. 8 Lune specs, 9 new mutants, 63 of 63
  mutants killed. Not yet checked in Studio or against live DataStores.

- Game audio (193ef87): one canonical [game audio guide](../../skills/rodex-art/references/production/game-audio.md)
  covering the Audio API versus legacy Sounds, a client bus graph, ducking,
  spatial settings, adaptive music, footsteps, cleanup, upload limits and
  privacy; `AudioMix` module (6 mutants); 17 claims checked against Creator Docs.
- Accuracy review: receipt-handler migration corrected, ProximityPrompt event
  trust (only `Triggered` is distance-checked on the server), paid random item
  policy added, deprecated `CreateHumanoidModelFromDescription` replaced,
  duplicated discovery guidance consolidated, 13 claims. Claims scan backlog
  51 -> 33 and the CI ceiling lowered to match.
- Routing: 12 new gold cases (52 total) and an external scoring mode for
  replies collected without an agent CLI.
- Validators now skip hidden directories so agent worktrees cannot break them.

### Active

Two workstreams: NPC combat AI (perception, aggro, leash, attack slots) and
cross-server matchmaking with teleports.

### Research sources

Official Creator Docs only (GitHub mirror of `Roblox/creator-docs`). No videos
were watched: no computer is attached and YouTube is blocked by the network
policy. DevForum is blocked too.

### Blocked

Release publication to `main`, live agent benchmarks (no API key or agent CLI
credentials), `qa.py cloud` (no Open Cloud credentials), videos and DevForum.
