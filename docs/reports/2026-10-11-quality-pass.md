# Rodexbot 2.3.0 quality pass: implementation report

Date: 2026-10-11. Baseline: commit `0004d70` (2.2.0). Branch: `claude/upbeat-knuth-fqxzd1`.

## Bottom line

The infrastructure needed to answer "does Rodexbot make agents better?" is
built and checked against itself. **The question has not been answered yet**:
no live comparison was run, because the Codex CLI is not installed here and no
model, Roblox or API credentials were used. Every effectiveness statement below
is about tooling, not about agent outcomes.

## Baseline (captured before changes)

`python3 scripts/repo_metrics.py --ref 0004d70` → `benchmark/baselines/repo-metrics-0004d70.json`.

| Measure | 2.2.0 (`0004d70`) | 2.3.0 |
| --- | ---: | ---: |
| Markdown files (repo / under `skills/`) | 105 / 76 | 110 / 78 |
| Skill Markdown words (~tokens) | 55,592 (~110k) | 56,451 (~112k) |
| Always-loaded description tokens (chars/4) | 335 | 402 |
| Claude Code projected always-on cost (`claude plugin details`) | ~564 | ~690 |
| Runnable Luau files | 1 (a captured UI script) | 78 |
| Automated test cases | 20 (Python, structural) | 48 Python + 54 Lune unit specs + 118 hidden benchmark specs (6 engine specs not run) |
| CI workflows | 0 | 1 |
| Plugin manifests | Codex | Codex + Claude Code (+ marketplace) |
| Cross-file near-duplicate paragraphs in skills (Jaccard > 0.5) | 0 | 0 |

Skill guidance was not shortened. The scan found no duplicated paragraphs to
remove, and most context is spent on references loaded on demand. Always-loaded
cost rose by ~67 tokens (chars/4) or ~126 tokens (Claude Code's estimate), the
price of more specific descriptions.

## What was built

| Phase | Deliverable | Location |
| --- | --- | --- |
| 1 | 12-task benchmark (170 criteria, weighted rubric), scorer, randomized multi-trial runner, Claude and Codex adapters, paired bootstrap and sign-flip statistics, JSON and Markdown reports, blinded review | `benchmark/` |
| 2 | Reference modules: Validate, RateLimiter, RemoteGuard, PlayerDataStore (session-locked), PurchaseService (idempotent), NpcService, Remotes, bootstrap Scripts | `roblox/src/` |
| 2 | Deterministic Lune harness: virtual-time scheduler, fake Instances checked against the API index, DataStore backend with conflicts, faults and budgets, players and characters, remotes, pathfinding, GUI layout, input | `roblox/tests/harness/` |
| 3 | Rojo templates, `scripts/qa.py`, pinned toolchain, strict type-check wrapper, mutation checker, placement checker, engine specs, Open Cloud adapter | `roblox/`, `scripts/` |
| 4 | Claims registry (31 claims) and checker (`check`, `scan`, `sources`) | `docs/claims/`, `scripts/check_claims.py` |
| 5 | Rewritten descriptions and router table; 40 routing cases; proxy and live evaluator | `skills/*/SKILL.md`, `benchmark/routing/`, `benchmark/harness/routing.py` |
| 6 | `.claude-plugin/plugin.json`, single-plugin marketplace, validator cross-checks | `.claude-plugin/`, `scripts/validate_plugin.py` |
| 7 | Verification records consolidated; historical plans and specs moved; validation guide | `docs/history/`, `docs/VALIDATION.md` |
| 8 | CI workflow, regression run, this report | `.github/workflows/ci.yml`, `docs/reports/` |

Decisions worth knowing:

- **Test framework.** I did not vendor TestEZ or Jest-Lua. Neither could be
  fetched here (Wally and GitHub releases were blocked), and both expect a
  Roblox DataModel. Instead, `roblox/tests/harness/Test.luau` is a
  dependency-free runner with Jest-Lua's names (`describe`/`it`/`expect`,
  `.never`). It runs both in Lune and in the engine, where the Open Cloud entry
  script uses it. Migrating the engine specs to Jest-Lua through Wally is a
  documented follow-up.
- **Session lock.** The lock is stored in the value, not in key metadata, and
  every access goes through `UpdateAsync`. That matches Roblox's documented
  pattern for atomic locking without depending on metadata semantics the
  harness would also have to simulate. Defaults: lock expiry 300 s, autosave
  60 s.
- **ProcessReceipt over BindReceiptHandler.** Both are documented. The
  reference uses the callback the developer-products guide teaches and
  records `BindReceiptHandler` as a verified alternative.

## Commands executed (final regression on the committed tree)

```text
python3 -m unittest discover -s tests            48 tests OK
python3 scripts/validate_plugin.py               OK
claude plugin validate .                         Validation passed (plugin and marketplace)
claude --plugin-dir . plugin details rodexbot    8 skills discovered; ~690 always-on tokens
python3 scripts/check_claims.py check            31 ok
python3 scripts/check_claims.py sources          23/23 quotes present in official source
python3 scripts/check_claims.py scan             51 unregistered API-sensitive lines (backlog)
python3 scripts/qa.py all --strict               fmt, lint, types (old+new solver), test (54/54),
                                                 build (2 projects), mutation (21/21 killed): all PASS
python3 benchmark/harness/run_benchmark.py validate   12/12 tasks, 0 problems (49 s)
run_benchmark.py run --agent fixture-split  + report  Δ +0.584, 95% CI [0.472, 0.689], p = 0.0005
run_benchmark.py run --agent fixture-reference + report  Δ 0.000, p = 1.0 (not distinguishable)
python3 benchmark/harness/routing.py proxy --ref 0004d70 --ref HEAD
python3 scripts/roblox_cloud_test.py --dry-run   place built (29 KB); requests listed; nothing sent
git diff --check                                 clean
```

Tool versions: Lune 0.10.5, Rojo 7.7.0, StyLua 2.5.2, selene 0.31.0,
luau-analyze 0.736, Python 3.13, Claude Code 2.1.296.

## Results

### Benchmark check validation (stored solutions, no agents)

From `benchmark/results/validation/validation.md`. Machine score is 0 to 1.

| Task | Reference | Naive | Unchanged fixture |
| --- | ---: | ---: | ---: |
| T01 datastore session | 1.00 | 0.23 | 0.00 |
| T02 secure coin pickup | 1.00 | 0.42 | 0.00 |
| T03 remote validation | 1.00 | 0.56 | 0.00 |
| T04 mobile shop UI | 1.00 | 0.27 | 0.00 |
| T05 receipt idempotency | 1.00 | 0.56 | 0.00 |
| T06 NPC lifecycle | 1.00 | 0.37 | 0.00 |
| T07 inventory ownership | 1.00 | 0.39 | 0.00 |
| T08 combat authority | 1.00 | 0.56 | 0.00 |
| T09 round state sync | 1.00 | 0.05 | 0.00 |
| T10 character lifecycle | 1.00 | 0.38 | 0.00 |
| T11 proximity performance | 1.00 | 0.83 | 0.00 |
| T12 integration/release | 1.00 | 0.38 | 0.21 |

The naive solutions are plausible first attempts: GetAsync/SetAsync without
locks, trusted client amounts, a per-frame scan. Machine coverage is 84–94% of
each task's points; the rest are human criteria.

### Routing (lexical proxy only)

| Descriptions | Primary-skill hit | Forbidden-skill load | Description tokens |
| --- | ---: | ---: | ---: |
| `0004d70` | 0.286 | 0.029 | ~335 |
| first rewrite (with "Not for …" clauses) | 0.400 | 0.229 | ~520 |
| final (2.3.0) | 0.429 | 0.057 | ~402 |

This compares wording, not model routing. A BM25 ranker cannot read negation,
which is why the first rewrite's exclusion clauses increased forbidden loads.
The exclusions moved into skill bodies. Negative cases are not judged by the
proxy. `routing.py live` measures model choice and has not been run.

## Defects found by the new checks during this work

The checks repeatedly caught realistic errors, including in my own code:

1. T10 reference: a burn effect dealt an extra tick at expiry, and the effect
   was registered after `task.spawn` had already run its loop, so it dealt no
   damage. Both were caught by hidden specs.
2. T10 reference: a per-player `CharacterAdded` connection leaked after
   players left. Caught by the connection-baseline spec.
3. T05 and T12 specs: two of my own tests were wrong (a verification server
   kept its session lock; a coin respawned during a slow join). Writing
   reference solutions first exposed them.
4. `PurchaseService` documentation said Roblox retries a receipt after
   `NotProcessedYet`. The official reference says there is no time-based
   retry. Fixed while verifying claims.
5. Harness fidelity: Lune's `Vector3` userdata compares by identity as a table
   key, unlike Roblox. Documented as a known false-negative risk.

## Blockers and what was not done

| Item | Status | Exact blocker |
| --- | --- | --- |
| Live Codex baseline/treatment runs | **Not run** | Codex CLI not installed; its docs host returned 403; adapter flags unverified |
| Live Claude runs | **Not run** | Would spend the user's model budget without a request to do so; adapter flags verified with `--help` |
| Live routing evaluation | **Not run** | Same as above |
| Engine specs via Open Cloud | **Not run** | Needs `ROBLOX_API_KEY`, a universe/place ID and a test experience; `apis.roblox.com` unreachable here |
| create.roblox.com | Not reachable | Claims verified from the official `Roblox/creator-docs` source on GitHub instead |
| GitHub release binaries | Not reachable | Tools built from crates.io and from Luau source at tag 0.736 |
| TestEZ / Jest-Lua | Not integrated | See decisions above |
| Human blinded review | Not run | Needs reviewers and live outputs |

## Remaining limitations

- The benchmark's tasks and the plugin were written together. Expect optimistic
  results on tasks close to the reference modules (T01, T03, T05, T06).
- The simulation is not the engine (signals immediate; no physics, text or
  animation; `Vector3` key identity). Engine specs exist but have not run.
- The type check treats Roblox types as `any`: it cannot catch wrong member
  signatures. The API index catches misspelled members only at test time.
- 14 of the 31 claims rely on the 2026-09-29 ledger review, not on a re-check
  today. 51 API-sensitive skill lines are not yet registered as claims.
- Skill guidance volume is essentially unchanged (+1.5%); this pass made it
  testable, not smaller.

## Recommended follow-up

1. Run `run_benchmark.py run --agent claude` (≥3 trials) and, after verifying
   flags, `--agent codex`. Report T01/T03/T05/T06 separately from the others.
2. Run `routing.py live` for `0004d70` and `HEAD` with the same model.
3. Run `scripts/qa.py cloud` against a dedicated test experience, and compare
   engine results with the harness assumptions.
4. Commission 4–6 additional tasks from someone who did not write the plugin.
5. Burn down the `check_claims.py scan` backlog, then lower the CI ceiling.
6. Add a value-semantics `Vector3` to the harness (or reject Vector3 table keys
   explicitly) to remove the known false-negative risk.
