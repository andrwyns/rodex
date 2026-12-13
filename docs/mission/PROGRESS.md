# Mission progress report

Live summary for the owner. Detailed state, backlog and blockers are in
[STATE.md](STATE.md). Newest entries first.

## Cycle 1 (started 2026-12-13)

### Done

- **3.20.0 release-ready** (not published). Seven UI logic modules (number formatting, virtual inventory grid, server-driven purchase states, toasts, tooltip placement, gamepad focus, input hints), Matchmaker backfill and sharded paging, NPC model reuse, 7 defects fixed by a second review, benchmark T15 (camera shake), engineering index cut from 3,574 to 1,463 words. 395 Lune cases, 314 mutants killed, 366 claims, 15 benchmark tasks.
- **3.19.0 release-ready** (not published). Camera and hit feel (`CameraFeel`, `HitFeedback`, reduced-motion aware), analytics instrumentation (`Telemetry`, purchase hook), pooled client projectile visuals, NPC group alerts, consent-based trade requests. 340 Lune cases, 236 mutants killed, 357 claims. Docs conflict found: AnalyticsService currency limit is 5 in two pages and 10 in a third.
- **3.18.0 release-ready** (not published: needs `main`). Matchmaking (`Matchmaker`), T14 trade-duplication benchmark, hardening of 9 reviewer findings, two harness bugs fixed (`CFrame.lookAt`, `Player:Kick`), Open Cloud publish route check. 294 Lune cases, 168 mutants killed, 337 claims.
- Earlier in the same release: NPC brain and crowd attack slots (`NpcBrain`, `NpcCrowd`) merged. An independent code review found and fixed 3 real defects (a projectile kept damaging targets after `onHit` stopped it; a scatter prop at `-0` failed to block neighbours; a teleport right after spawn was undone by the movement validator). A fact-check re-read all 171 new claims against Creator Docs and corrected 6 overstated passages (for example `DistanceAttenuationBounds` is ignored in the default `Custom` rolloff mode, and default characters jump with `JumpPower` 50, not `JumpHeight`). The Lune harness now corrects a Lune 0.10.5 bug where `CFrame.lookAt` faces the wrong way on Z. 327 claims, 141 mutants killed, 0 survived.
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

Cycle 4: review of cycle 3 additions and a server-driven shop purchase benchmark.

### Research sources

Official Creator Docs only (GitHub mirror of `Roblox/creator-docs`). No videos
were watched: no computer is attached and YouTube is blocked by the network
policy. DevForum is blocked too.

### Blocked

Release publication to `main`, live agent benchmarks (no API key or agent CLI
credentials), `qa.py cloud` (no Open Cloud credentials), videos and DevForum.
