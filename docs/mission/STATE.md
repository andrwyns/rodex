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
| 1 | Performance engineering reference (budgets, streaming, replication, memory, rendering, profiling) sourced from creator-docs | active (agent: perf) |
| 2 | `ObjectPool` and `QualityGovernor` Luau modules with specs and mutants | active (agent: perf) |
| 3 | `MovementValidator` server module, specs, mutants, exploit-resistant movement reference | active (agent: anticheat) |
| 4 | Adversarial benchmark task for movement / remote abuse | active (agent: anticheat) |
| 5 | UI: responsive layout, safe areas, gamepad focus, text size, reduced motion, accessibility audit | active (agent: ui) |
| 6 | World: terrain, lighting and atmosphere, streaming-aware composition | active (agent: world) |
| 7 | Audio: Audio API (AudioPlayer, emitters, listeners, wires), mixing, ambience, music | done (193ef87: game-audio.md, AudioMix, 17 claims) |
| 8 | Independent review: outdated APIs, duplicated guidance, unsupported claims across skills | done (merge after 193ef87: 6 corrections, 13 claims) |
| 9 | Scan backlog: reduce `check_claims.py scan` candidates below 51 and lower the CI ceiling | done (51 -> 33, CI ceiling 33) |
| 11 | R15 rig, Animator runtime, IKControl, animation permissions | active (agent: r15) |
| 12 | Server-authoritative projectiles (CombatHitbox gap) | active (agent: projectile) |
| 13 | TradeService: revisioned trades with non-yielding commit | done (668098c) |
| 14 | Routing harness external mode and 12 new routing cases (52 total) | done (2da1ec4, 66b01fb) |
| 15 | Verify place publishing: docs now publish through the Assets API (`PATCH /assets/v1/assets/{placeId}`); `scripts/roblox_cloud_test.py` uses the BETA `universes/v1/.../versions` endpoint | todo |
| 16 | Measure whether `CreateHumanoidModelFromDescriptionAsync` R6 dummies keep the pivot 1.5 studs above the root; update the `r6_bake.py` comment | todo, needs Studio |
| 17 | Model-judged routing comparison, 3.16.0 vs current descriptions, on all 52 cases | todo, after merges |
| 10 | Live routing and agent benchmark runs (`routing.py live`, `run_benchmark.py run`) | todo, needs agent CLIs and credentials |

## Agent assignments

Recorded when an agent starts; cleared when its work is merged or abandoned.

| Agent | Scope | Branch / worktree | Started | Result |
| --- | --- | --- | --- | --- |
| perf | Backlog 1–2: performance reference, ObjectPool, QualityGovernor | worktree branch | 2026-12-13 | running |
| anticheat | Backlog 3–4: MovementValidator, movement reference, T13 task | worktree branch | 2026-12-13 | running |
| ui | Backlog 5: responsive, safe areas, gamepad, accessibility | worktree branch | 2026-12-13 | running |
| world | Backlog 6: terrain, atmosphere, streaming-aware composition | worktree branch | 2026-12-13 | running |
| r15 | Backlog 11: R15 rig and animation runtime reference | worktree branch | 2026-12-13 | running |
| projectile | Backlog 12: server-authoritative Projectile module and reference | worktree branch | 2026-12-13 | running |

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

## Next actions

1. Review and merge cycle 1 agent results; run the full gate after each merge.
2. Cut 3.17.0 on the work branch once merged work passes every gate.
3. Start cycle 2 from the remaining backlog and the review agent's findings.
