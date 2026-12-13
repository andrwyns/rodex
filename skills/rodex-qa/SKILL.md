---
name: rodex-qa
description: Use when reviewing Roblox code changes or verifying a game through bug and desync diagnosis, security audits, measured performance profiling, automated checks (Lune specs, place exports, lint, Open Cloud tests), playtests and release-readiness checks.
---

# Rodex QA

Choose the evidence mode before choosing a fix. Structural inspection,
observed gameplay, visual review, profiling and release readiness are separate results.

## References

| Signal | Primary topic |
| --- | --- |
| Observed error, desync, stale Play logs, cloned scripts or latency baselines | [Debugger](references/debugger/guide.md) |
| Code review, saved-data compatibility, player-text filtering and severity-ordered findings | [Audit](references/audit/guide.md) |
| Frame budgets, MicroProfiler and Developer Console captures, memory leaks, load or server cost | [Performance](references/performance/guide.md) |
| Repeatable input, device or multi-client control | [Automation](references/automation/guide.md) |
| Lint, types, Lune specs, place export, mutation and Open Cloud checks | [Executable QA](references/automation/executable-qa.md) |
| Can a player complete the intended route? Does loading release the controls? | [Playtesting](references/playtesting/guide.md) |
| Launch/update blockers, feature flags, data-safe rollout, rollback and incident order | [Release](references/release/guide.md) |
| Fixture evidence, integration acceptance, production handoff | [Validation and handoff](references/production/validation-and-handoff.md) |

Check the [platform map](../rodex-research/references/current-platform.md)
for Studio API security/modes, profiler distinctions and published telemetry.

## Workflow

1. Name the requested scope and mode: diagnosis, read-only audit, profiling,
   test plan, executed playtest or release readiness. A plan does not execute
   tests; an audit does not authorize edits or publication.
2. Record place/build, execution side, test mode, initial state, inputs, devices,
   client count and exact expected result. Discover current tool permissions.
   Missing capabilities yield explicit unrun coverage and project-specific next steps.
3. Diagnose an observed failure before architecture changes. Reproduce the
   smallest case, capture Output/Script Analysis and server/client differences,
   then trace ownership, lifetime, yields and payloads. Engineering implements
   the smallest root-cause fix; rerun the same reproduction afterward.
   For pause/timing failures, compare affected gameplay, animation/blend, movement,
   effect and round clocks.
4. For performance, establish a device/scene baseline and profiler evidence.
   Change one measured bottleneck and compare equivalent runs. Studio emulation
   tests layout/input; real hardware establishes memory and thermal behavior.
5. Check structure against actual contracts, then complete the player route
   with normal controls. Disclose injected state/test hooks as fixtures; keep
   isolated checks separate from natural-route completion.
6. Automation requires current supported capabilities and fresh observations
   tied to run, character and action IDs. Bound recovery; cancel/quarantine old
   actions on reset or respawn. Unknown outcomes stay incomplete until inspected.
7. Cover the relevant adversarial cases: invalid remotes, failed loads/writes,
   repeated receipts, teardown, respawn, streaming, multiple clients and inputs.
8. For release, require fresh scoped evidence, blockers and a rollback plan.
   Publishing needs authorization for the exact target; preparation alone does
   not grant it. Retest affected checks after every relevant change.

## Boundaries

Art owns view-based scene review; design owns product metrics and live-event
strategy; engineering owns implementation. Keep test helpers isolated from
production and never bypass server validation to claim a test passed.

## Output

Mode and scope → findings with repro/path evidence → tests actually run and
their separate verdicts → smallest fix/handoff → remaining coverage. Use
`INCOMPLETE` for missing evidence, not an invented success or bug. Distinguish
historical claims from fresh checks; report runtime, device input, audible mix
and performance coverage separately.
