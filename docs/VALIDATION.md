# Validation guide

How to reproduce every result Rodex claims, and what each result does and
does not prove. Run every command from the repository root.

## Evidence map

| Question | Command | Evidence location | Proves | Does not prove |
| --- | --- | --- | --- | --- |
| Is the plugin well-formed for Codex and Claude Code? | `python3 scripts/validate_plugin.py`; `claude plugin validate .` | – | Manifests, skill frontmatter, routing table and local links | That a harness loads or uses the skills well |
| Does Codex load all eight roles? | Install and inspect the fresh CLI session as shown in [Setup](../SETUP.md#install-in-codex-on-mac-or-windows) | Codex CLI plugin list and model-visible skill catalog | The installed package is enabled and exposes the expected roles | Role selection or quality on a particular request |
| Do the repository tools work? | `python3 -m unittest discover -s tests` | – | Validator, benchmark runner, statistics, blinding, claims checker and Open Cloud client (offline) | Live agent or cloud behavior |
| Is the Luau clean? | `python3 scripts/qa.py fmt`, then repeat with `lint` and `types` | – | Formatting, selene with the Roblox std, strict `luau-analyze` (old and new solvers) | Roblox member signatures (engine types are `any`) |
| Do the reference modules behave? | `python3 scripts/qa.py test` | `roblox/tests/unit/` | Behavior specs (including StyleKit) in a simulated DataModel | Engine timing, physics, replication |
| Would the specs catch real bugs? | `python3 scripts/qa.py mutation` | `roblox/tests/mutations.json` | Every listed defect is detected | Defects outside that list |
| Is placement correct? | `python3 scripts/qa.py build` | – | Lune exports a place with scripts in valid containers | Gameplay |
| Does the engine agree with the simulation? | `python3 scripts/qa.py cloud` | `roblox/tests/engine/` | Engine specs pass in a real Roblox server | Clients, devices. **Not run yet: needs credentials** |
| Do the benchmark checks discriminate? | `python3 benchmark/harness/run_benchmark.py validate` | `benchmark/results/validation/` | Reference solutions score 1.0; flawed and unchanged code score lower | Anything about agents |
| Does the comparison pipeline detect effects? | fixture runs (below) | `benchmark/results/harness-validation/` | A known difference is detected; no difference gives p = 1 | Anything about agents |
| Does Rodex improve an agent? | `run_benchmark.py run --agent codex\|claude` | your results directory | Paired, randomized comparison with uncertainty | **Not run yet** |
| Do requests load the right skills? | `benchmark/harness/routing.py proxy` / `live` | `benchmark/results/routing/` | Proxy: lexical regression signal. Live: model choice from the skill catalog | Proxy is not model routing. **Live not run yet** |
| Does the UI toolkit reproduce captured UIs? | `python3 skills/rodex-ui/scripts/validate_toolkit.py` | `benchmark/results/ui-replication/` | Captured layouts rebuild within 1 px (in-sample); shop screenshots match on scored pixels (median delta E ≤ 2.5) | Studio rendering, real fonts, uploads, new references, agent skill |
| Are platform facts current? | `python3 scripts/check_claims.py check` / `sources` | `docs/claims/claims.json` | Each claim is dated, sourced and still anchored; recorded quotes still appear in the official docs | That an undated or paraphrased claim is correct, or that a beta has shipped. Compare dated release announcements manually |

## Reproduce CI locally

Use Python 3.12, Pillow, NumPy and the five pinned Luau tools. CI downloads
Linux x86-64 releases and verifies their SHA-256 digests against
`scripts/linux-toolchain.txt`. For a local source build, run
`scripts/install_luau_tools.sh "$HOME/.local/bin"` with Git, Cargo, CMake
and a C++ compiler available, then add that directory to your PATH.

Run these commands from a checkout with Git history back to `0004d70`.
Install the Luau tools before running unittest so it exercises the UI rebuilds.

```sh
python3.12 -m venv .venv
. .venv/bin/activate
python3 -m pip install 'pillow>=10.1' 'numpy>=1.26'
python3 scripts/qa.py doctor
python3 scripts/validate_plugin.py
python3 -m unittest discover -s tests -v
python3 scripts/check_claims.py check
python3 scripts/check_claims.py scan --max 33
python3 benchmark/harness/routing.py proxy --ref 0004d70 --ref HEAD
python3 scripts/qa.py all --strict
lune run scripts/gen_stylekit_types --check
python3 skills/rodex-ui/scripts/validate_toolkit.py --out ui-replication-results
python3 benchmark/harness/run_benchmark.py validate --out validation-results
```

The routing comparison writes its report to `benchmark/results/routing/proxy.json`.
The final two commands write their reports to the specified output directories.

selene downloads the Roblox API dump the first time it lints with
`std = "roblox"` and caches it under your user cache directory.
`scripts/gen_roblox_api_index.py` regenerates the member index that the Lune
harness uses to reject misspelled Roblox members.

## Benchmark

`benchmark/tasks/` holds 15 tasks. Each has a prompt, constraints, a starting
fixture, hidden Lune specs, scoring criteria, and stored reference and naive
solutions used only to validate the checks. Scoring weights are in
`benchmark/rubric.json`: functional 30%, security 25%, reliability 15%,
architecture 15%, performance 10%, maintainability 5%. A criterion earns
points only when its behavior is observed. Static "forbid" checks are gated
on functional criteria, so empty or broken code cannot earn them.

### Validate the checks (no agent)

```sh
python3 benchmark/harness/run_benchmark.py validate
python3 benchmark/harness/run_benchmark.py run --agent fixture-split --trials 2 --out /tmp/split
python3 benchmark/harness/run_benchmark.py report --results /tmp/split
```

### Compare an agent with and without Rodex

```sh
export ANTHROPIC_API_KEY=...        # claude adapter (uses --bare, so only --plugin-dir differs)
python3 benchmark/harness/run_benchmark.py run --agent claude --model <exact-model-id> \
    --effort high --trials 3 --seed 1 --plugin-ref HEAD --out benchmark/results/claude-<date>
python3 benchmark/harness/run_benchmark.py report --results benchmark/results/claude-<date>
```

The Codex adapter in `benchmark/agents.json` is **unverified**. The Codex CLI
was not available where the harness was built, so confirm its flags with
`codex exec --help` before you use it. Each run gets a fresh workspace from the
fixture and, for Codex, a fresh `CODEX_HOME` seeded only with your auth file.
Run order is shuffled with a recorded seed. The plugin under test is exported
from `--plugin-ref` with `benchmark/` removed, so the hidden tests are never
visible to the agent. Agents run with full permissions inside their workspace,
so use a disposable container.

The report gives per-task means and standard deviations, the paired
difference per task, a bootstrap 95% interval over tasks, an exact sign-flip
test, category differences, criteria that regressed, duration and cost. It
reports "insufficient data" below 6 paired tasks or 2 trials per cell. With
15 tasks, only large and consistent effects will be distinguishable.

### Blinded human review

Every task includes a human criterion (readability, release notes, architecture).

```sh
python3 benchmark/harness/run_benchmark.py blind-prepare --results <dir> --out review/
# reviewers fill review/<id>/scores.json using only the code and TASK.md
python3 benchmark/harness/run_benchmark.py blind-merge --results <dir> --review review/
```

Packets use random IDs and code with "Rodex" redacted. The key is written
to `<dir>/blinding-key.json`; do not share it with reviewers. Human scores are
reported separately from machine scores, and as a combined score when present.

### Threats to validity

- **Author overlap.** The tasks, checks and plugin were written in the same
  effort. Tasks cover the plugin's strongest areas, so results may overstate
  general benefit. T13 was written alongside the movement validation guidance it exercises. T14 was written without reading the trade guidance or `TradeService`, but its contract was suggested by the same effort and shares their vocabulary (revision, confirm delay, line cap). T15 was written without reading `CameraFeel` or the camera and hit feel guidance, but the same effort wrote them, so its trauma vocabulary may match theirs. Add tasks written by someone else.
- **Near-solutions in the treatment.** The plugin contains reference modules
  that solve problems similar to tasks T01, T03, T05, T06, T14 and T15 (behind
  different APIs; for T15 it is `CameraFeel`). A treatment advantage on those tasks partly measures access to working
  code. Report those tasks separately from the others.
- **Simulation fidelity.** The Lune harness approximates the engine. Known gaps:
  `Vector3` table keys compare by identity in Lune but by value in Roblox;
  signals fire immediately; text, physics and animation are not simulated.
  T15 drives client frames itself and reads the camera after the render steps
  and before `Stepped`. Its camera script is a stand-in bound at the Camera
  priority, not the default PlayerModule camera. The drift check runs with
  `PreRender` and `RenderStepped` firing both before and after the render-step
  bindings, because the task tells agents not to rely on that order.
  Unsimulated members are reported as `HARNESS_UNSUPPORTED` and excluded from
  scores. Review failures before attributing them to the agent.
- **Nondeterminism and cost.** Use at least 3 trials per cell. A full Claude run
  is 90 agent sessions (15 tasks × 2 conditions × 3 trials).

## Routing

`benchmark/routing/cases.json` holds 62 requests: positive, negative
(non-Roblox) and ambiguous ones, each with expected, allowed and forbidden
skills. `routing.py proxy --ref 0004d70 --ref HEAD` compares description sets
with a BM25 ranker. It is deterministic but lexical: it cannot judge project
context or negation. `routing.py live --agent claude --model <id>` asks a model
to pick skills from the same catalog the agent sees. That is the meaningful
measurement, but it is not the harness's own loader. Where no agent CLI or API
key is available, `routing.py prompts --ref <ref> --out prompts.json` writes the
same prompts, and `routing.py score --replies replies.json --label <who>` scores
replies collected elsewhere (for example by in-session subagents) into
`benchmark/results/routing/external-<label>.json`. Record who answered and
whether each prompt was answered in an independent context, because answers
given in one shared context are not independent trials.

## UI replication toolkit

`python3 skills/rodex-ui/scripts/validate_toolkit.py` rebuilds the three
captured simulator UIs through StyleKit in the Lune harness and compares
every GUI rectangle with Studio's recorded values. It also renders each
capture against its screenshot and checks the worked example spec. Results go
to `benchmark/results/ui-replication/`. The layout rules were fitted to these
captures. A separate [held-out comparison](../benchmark/results/ui-holdout/README.md)
uses Studio measurements and screenshots from a new interface at two viewport sizes. Engine rendering, real fonts and Open Cloud
uploads are not covered offline. See
`skills/rodex-ui/references/replication/validation.md`.

## Platform facts

`docs/claims/claims.json` records each API-, limit- or policy-sensitive claim
with the repository text it supports (an anchor), official source URLs,
optional exact quotes from the Creator Docs source, and the date a maintainer
verified it. To re-verify a claim, read the source, confirm the claim, update
`last_verified` and `verified_by`, then run `check_claims.py check`. Never set a
date for a claim you did not read. `check_claims.py scan` lists API-sensitive
skill lines that are not yet registered, as a backlog.

## Continuous integration

`.github/workflows/ci.yml` runs structure, Python tests, claims checks and the
routing proxy on pull requests and pushes to `main`. The same job installs the pinned Luau
toolchain before test discovery and runs `qa.py all --strict`, the StyleKit type-table check, the UI
toolkit tests and validation, and `run_benchmark.py validate`.
Live agent, routing and Open Cloud evaluations are manual because they need
credentials and cost money.
