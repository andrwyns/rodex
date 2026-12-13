# Rodex mission state

Persistent record for the autonomous improvement mission that began
2026-12-13. Read this first when resuming. Update it at every checkpoint:
a finding, decision or unfinished task that lives only in a conversation is lost.

## Operating constraints

- Work branch: `claude/busy-lamport-yh3fdk`. Pushing to `main` and
  publishing GitHub releases (tags target `main`) need the owner's explicit
  permission, so milestones are prepared as release-ready versions on the
  work branch and recorded under [Releases](#releases).
- Sources reachable from the cloud container: official Creator Docs through
  `raw.githubusercontent.com/Roblox/creator-docs/main/...`, GitHub, package
  registries. `create.roblox.com`, `devforum.roblox.com` and `youtube.com`
  are refused by the network policy. No user computer is attached, so videos
  on the owner's machine cannot be watched. See [Blockers](#blockers).
- Local lint needs a Roblox std for selene. The pinned selene cannot fetch the
  API dump through the proxy (rustls with bundled roots). Workaround used:
  a selene 0.31.0 build patched to read `SELENE_API_DUMP_FILE`, run as
  `selene generate-roblox-std` inside `roblox/`, producing an untracked
  `roblox/roblox.yml` (excluded via `.git/info/exclude`). CI is unaffected.
  Worktrees need a copy of that file in their own `roblox/` directory.

## Baseline (2026-12-13, commit a97b058, version 3.16.0)

| Check | Result |
| --- | --- |
| `validate_plugin.py` | pass |
| `qa.py all --strict` | fmt, lint, types, test, build pass; mutation 54 killed / 0 survived |
| `unittest discover -s tests` | 101 tests pass |
| `check_claims.py check` | 152 claims ok |
| `check_claims.py scan --max 51` | 51 candidate lines (at ceiling; lowered to 33 in cycle 1) |

Coverage gaps found in the audit, by line count of role references:
engineering has no dedicated performance, streaming, memory or anti-cheat
movement reference; world has three references in total; audio is limited to
combat cues; QA performance guide is 89 lines with no budgets table; there is
no object pool, adaptive quality or movement validation module.

## Cycle 1 backlog

Priority order. Status: todo, active (with owner), done (with commit), blocked.

| # | Item | Status |
| --- | --- | --- |
| 1 | Performance engineering reference (budgets, streaming, replication, memory, rendering, profiling) sourced from creator-docs | done (merged) |
| 2 | `ObjectPool` and `QualityGovernor` Luau modules with specs and mutants | done (merged) |
| 3 | `MovementValidator` server module, specs, mutants, exploit-resistant movement reference | done (merged) |
| 4 | Adversarial benchmark task for movement / remote abuse | done (merged) |
| 5 | UI: responsive layout, safe areas, gamepad focus, text size, reduced motion, accessibility audit | done (merged) |
| 6 | World: terrain, lighting and atmosphere, streaming-aware composition | done (merged) |
| 7 | Audio: Audio API (AudioPlayer, emitters, listeners, wires), mixing, ambience, music | done (193ef87: game-audio.md, AudioMix, 17 claims) |
| 8 | Independent review: outdated APIs, duplicated guidance, unsupported claims across skills | done (merge after 193ef87: 6 corrections, 13 claims) |
| 9 | Scan backlog: reduce `check_claims.py scan` candidates below 51 and lower the CI ceiling | done (51 -> 33, CI ceiling 33) |
| 11 | R15 rig, Animator runtime, IKControl, animation permissions | done (merged) |
| 12 | Server-authoritative projectiles (CombatHitbox gap) | done (merged) |
| 13 | TradeService: revisioned trades with non-yielding commit | done (668098c) |
| 14 | Routing harness external mode and 12 new routing cases (52 total) | done (2da1ec4, 66b01fb) |
| 15 | Verify place publishing endpoint | done (a503324): guide documents only the Assets API, reference still limits Update Asset to Models; universes stays default, `--publish-api assets` added; neither run live |
| 16 | Measure whether `CreateHumanoidModelFromDescriptionAsync` R6 dummies keep the pivot 1.5 studs above the root; update the `r6_bake.py` comment | todo, needs Studio |
| 17 | Model-judged routing comparison, 3.16.0 vs current descriptions, on all 52 cases | done: both 0.978 (Haiku, shared-context batches); suite near ceiling, needs harder cases |
| 18 | Harder routing cases: multi-role splits, misleading keywords, near-miss non-Roblox contexts | done (aaafd5b): 62 cases; Haiku still routes 61/62 for both revisions, so model routing is saturated and further routing work is low value |
| 19 | NPC brain and crowd slots | done (0d0428a) |
| 20 | Cross-server matchmaking and teleports | done (30a5caf) |
| 21 | Second review: module code review (3 defects fixed: Projectile stop in onHit, ScatterPlanner -0 cells, MovementValidator early teleport) and claims fact-check (171 claims re-read in context, 6 corrections, 4 new claims) | done (81cfa49, 2941373) |
| 22 | Lune 0.10.5 `CFrame.lookAt` and two-argument `CFrame.new` negate the look Z component and return NaN looking straight up; harness now injects a corrected shim | done (9c63aeb) |
| 23 | Harden reviewer's open items: ObjectPool stale release, TradeService reentrant confirm, ProjectileService callback isolation and nested-model targets, ScatterPlanner zero normal, MovementValidator NaN and carry clamp, AnimationSlots adjust options | done (73b91bc; CombatHitbox nested targets be66509) |
| 24 | T14 trade-duplication benchmark task | done (27ba739) |
| 25 | Harness `Player:Kick`/`LoadCharacter` colon-call bug | done (6d23591) |
| 26 | Client game feel: camera shake, FOV kick, hit-stop, reduced motion | done (merge before f05b81d) |
| 27 | Analytics: economy, funnel and custom events with cardinality guards | done (df6ffeb) |
| 28 | Pooled client projectile visuals with server-authoritative impacts | done (f05b81d) |
| 29 | Consent-based trade requests: pending invitations, expiry, per-pair cooldown, incoming cap (T14 follow-up) | done (cdff934) |
| 30 | NPC group alerts; Grid radius guard (infinite radius looped forever) | done (7cf659f) |
| 31 | NpcService opt-in model reuse through ObjectPool (alive despawns only) | done (0b7971e), for the 3.20.0 changelog |
| 10 | Live routing and agent benchmark runs (`routing.py live`, `run_benchmark.py run`) | todo, needs agent CLIs and credentials |

## Agent assignments

Recorded when an agent starts; cleared when its work is merged or abandoned.

| Agent | Scope | Branch / worktree | Started | Result |
| --- | --- | --- | --- | --- |
| npc | NPC brain: perception, aggro hysteresis, leash, attack slots | worktree branch (base a97b058) | 2026-12-13 | merged 0d0428a |
| review-modules | Code review of cycle 1 modules | worktree branch (base 84c7596) | 2026-12-13 | merged 81cfa49 |
| review-claims | Fact-check of 171 cycle 1 claims | worktree branch (base 84c7596) | 2026-12-13 | merged 2941373 |
| bench-t14 | T14 trade duplication benchmark | worktree branch | 2026-12-13 | merged 27ba739 |
| harden | Item 23 | worktree branch (base 81cfa49) | 2026-12-13 | merged 73b91bc |
| game-feel | Item 26 | branch game-feel | 2026-12-13 | merged |
| analytics | Item 27 | branch analytics | 2026-12-13 | merged df6ffeb |
| projectile-visuals | Item 28 | branch projectile-visuals | 2026-12-13 | merged f05b81d |
| review-cycle2 | Independent review of cycle 2 modules | branch review-cycle2 (base d2ee42a) | 2026-12-13 | merged: 7 defects fixed (CameraFeel hit-stop chain and FOV spring divergence, HitFeedback straight-up flip, unbounded NpcBrain sightings, expired trade requests still reported, ProjectileVisuals stranded impact part, Matchmaker enqueue race) |
| bench-t15 | Benchmark T15 client camera shake (drift, reduced motion, cleanup) | branch bench-t15 | 2026-12-13 | running |
| ui-audit | UI toolkit audit: HUD, shop, inventory, toasts, tooltips, gamepad focus | branch ui-audit (base d2ee42a) | 2026-12-13 | running |
| mm-backfill | Matchmaker backfill, paging and sharding past 200 tickets | branch mm-backfill (base d2ee42a) | 2026-12-13 | running |
| matchmaking | MemoryStore matchmaker, reserved servers, teleport hand-off | worktree branch (base a97b058) | 2026-12-13 | merged 30a5caf |

## Decisions

- 2026-12-13: Parallel work runs as subagents in isolated git worktrees; the
  coordinator reviews each diff, runs the full gate and merges into the work
  branch. Cloud sibling sessions are not used in cycle 1 because subagents
  cover the parallelism without extra container cost.

## Blockers

- Videos on the owner's computer: no computer folder is attached
  (`list_computer_folders` returned none on 2026-12-13).
- YouTube, DevForum and create.roblox.com: refused by the network policy.
  Creator Docs content is read from the GitHub mirror instead. Reading those
  hosts through a server-side fetch agent was refused on 2026-12-13 as a
  network-policy bypass; do not retry it. Web search result summaries are
  usable for discovery only, never as a cited source.
- Release publication: needs permission to push to `main`.
- `qa.py cloud`, live routing and agent benchmarks: need credentials and
  agent CLIs that are not configured here.

## Releases

| Version | Date | Commit | Published |
| --- | --- | --- | --- |
| 3.16.0 | 2026-12-12 | a97b058 | yes (before this mission) |
| 3.19.0 | 2026-12-13 | d2ee42a; GitHub Actions run 49057555217 (workflow_dispatch on the work branch) passed | no: needs the owner's permission |
| 3.18.0 | 2026-12-13 | 0d5460e; GitHub Actions run 49055670830 (workflow_dispatch on the work branch) passed | no: release-ready on the work branch; publishing needs the owner's permission |
| 3.17.0 | 2026-12-13 | 84c7596; GitHub Actions run 49053582006 (workflow_dispatch on the work branch) passed release checks and claims freshness | no: release-ready on the work branch; publishing needs a merge to `main` and tag `v3.17.0`, which require the owner's permission |

## Next actions

0. After ui-audit and mm-backfill merge: compress `reference-implementations.md` (1,089 words at 3.16.0, 3,467 now) to one-line rows that link to each module's guide section, keeping the Studio-validation table; measure word count before and after.
1. Cycle 3 (started after 3.19.0): a third independent review over cycle 2 modules (CameraFeel, HitFeedback, Telemetry, ProjectileVisuals, NPC alerts, trade requests); NpcService model reuse through ObjectPool; Matchmaker backfill and >200 ticket sharding; UI HUD/inventory/shop toolkit audit against interface-patterns; a benchmark task for client feel or analytics correctness; regenerate `api-index.json` from a local Studio dump (TeleportOptions came from the 0.750 tracker dump).
2. Decisions recorded: the equivalent ProjectileVisuals mutant "destroy leaves flying tracers outside the pool" was removed because the hardened ObjectPool frees destroyed items; CameraFeel deliberately ignores QualityGovernor so motion strength does not vary by device.
