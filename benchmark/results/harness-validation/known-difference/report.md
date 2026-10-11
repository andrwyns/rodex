# Rodexbot benchmark report

Generated 2026-10-11T03:18:52+00:00. Agent: `fixture-split` (version n/a), model ``, effort `high`, plugin commit `n/a`, seed 7.

> **No live agent runs.** These results come from fixture adapters that copy stored solutions. They validate the harness and statistics; they say nothing about Rodexbot's effect on an agent.

## Summary

- Paired tasks: 12; minimum trials per task and condition: 2
- Mean machine-score difference (treatment − baseline): 0.5838
- Tasks improved / regressed: 12 / 0
- 95% bootstrap CI over tasks: [0.4723, 0.6888]; sign-flip p: 0.0005
- Verdict: **difference distinguishable from zero at 95%**
- Human-reviewed runs: 0

| Category | Mean difference |
|---|---:|
| functional | +0.441 |
| security | +0.949 |
| reliability | +0.753 |
| architecture | +0.222 |
| performance | +0.900 |
| maintainability | +0.292 |

## Per task

| Task | Baseline mean (sd, n) | Treatment mean (sd, n) | Δ | Regressed criteria | Mean duration B/T (s) | Cost B/T (USD) |
|---|---:|---:|---:|---|---:|---:|
| T01-datastore-session | 0.23 (0.0, 2) | 1.0 (0.0, 2) | 0.77 | – | 0.0 / 0.0 | 0 / 0 |
| T02-secure-coin-pickup | 0.4222 (0.0, 2) | 1.0 (0.0, 2) | 0.5778 | – | 0.0 / 0.0 | 0 / 0 |
| T03-remote-validation | 0.5632 (0.0, 2) | 1.0 (0.0, 2) | 0.4368 | – | 0.0 / 0.0 | 0 / 0 |
| T04-mobile-shop-ui | 0.2662 (0.0, 2) | 1.0 (0.0, 2) | 0.7338 | – | 0.0 / 0.0 | 0 / 0 |
| T05-receipt-idempotency | 0.5556 (0.0, 2) | 1.0 (0.0, 2) | 0.4444 | – | 0.0 / 0.0 | 0 / 0 |
| T06-npc-lifecycle | 0.37 (0.0, 2) | 1.0 (0.0, 2) | 0.63 | – | 0.0 / 0.0 | 0 / 0 |
| T07-inventory-ownership | 0.3944 (0.0, 2) | 1.0 (0.0, 2) | 0.6056 | – | 0.0 / 0.0 | 0 / 0 |
| T08-combat-authority | 0.5556 (0.0, 2) | 1.0 (0.0, 2) | 0.4444 | – | 0.0 / 0.0 | 0 / 0 |
| T09-round-state-sync | 0.05 (0.0, 2) | 1.0 (0.0, 2) | 0.95 | – | 0.0 / 0.0 | 0 / 0 |
| T10-character-lifecycle | 0.3786 (0.0, 2) | 1.0 (0.0, 2) | 0.6214 | – | 0.0 / 0.0 | 0 / 0 |
| T11-proximity-performance | 0.8333 (0.0, 2) | 1.0 (0.0, 2) | 0.1667 | – | 0.0 / 0.0 | 0 / 0 |
| T12-integration-release | 0.375 (0.0, 2) | 1.0 (0.0, 2) | 0.625 | – | 0.0 / 0.0 | 0 / 0 |

Machine scores exclude human-reviewed criteria and checks that could not run. A difference is reported as meaningful only when the bootstrap interval excludes zero; with few tasks or trials, treat any difference as a hypothesis.
