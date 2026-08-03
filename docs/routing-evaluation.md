# Routing Evaluation

The routing corpus measures whether a prompt maps to the intended primary skill without over-triggering adjacent skills.

## Fixture format

Fixtures live in `tests/fixtures/routing_cases.json` and use version 1:

```json
{
  "id": "debugger-vs-performance-01",
  "prompt": "My Roblox server throws an unexpected nil error after respawn.",
  "expected_primary": "roblox-debugger",
  "allowed_supporting": ["roblox-docs"],
  "forbidden": ["roblox-performance"],
  "tags": ["boundary"]
}
```

Every packaged skill must have positive and boundary coverage. The current corpus has 84 cases: three canonical prompts and one boundary prompt per packaged skill, plus four cases for the architecture/engineer/audit/debugger/performance cluster.

## Dependency-free validation

Run from the plugin root:

```bash
python3 scripts/evaluate_routing.py \
  --fixtures tests/fixtures/routing_cases.json \
  --validate-only
```

This validates JSON shape, unique IDs, known skills, coverage, and contradictory expectations. It does not invoke a model.

## Optional forward-test scoring

An external model or subagent can produce predictions keyed by fixture ID:

```json
{
  "debugger-vs-performance-01": {
    "primary": "roblox-debugger",
    "supporting": ["roblox-docs"]
  }
}
```

Score predictions with:

```bash
python3 scripts/evaluate_routing.py \
  --fixtures tests/fixtures/routing_cases.json \
  --predictions predictions.json
```

Write a reusable report file with:

```bash
python3 scripts/evaluate_routing.py \
  --fixtures tests/fixtures/routing_cases.json \
  --predictions predictions.json \
  --report report.json
```

Compare the report against a committed baseline with:

```bash
python3 scripts/evaluate_routing.py \
  --fixtures tests/fixtures/routing_cases.json \
  --predictions predictions.json \
  --baseline tests/benchmarks/routing-baseline.json
```

Report schema:

```json
{
  "version": 1,
  "cases_total": 84,
  "cases_scored": 84,
  "primary_accuracy": 0.0,
  "forbidden_trigger_rate": 0.0,
  "supporting_precision": 0.0,
  "missing_predictions": 0
}
```

Evaluator rejects malformed prediction files before scoring. Reports are written as sorted, indented JSON and also echoed to stdout.

Baseline comparison policy:

- Fail when `primary_accuracy` drops by more than `0.05`.
- Fail when `forbidden_trigger_rate` rises by more than `0.02`.
- `supporting_precision` is reported always and becomes a gate only once the baseline covers all 84 prompts with zero missing predictions.
- Do not store credentials or raw provider responses in the repository.

## Interpretation

- Primary accuracy measures whether the intended owner was selected.
- Forbidden-trigger rate measures whether a boundary exclusion was violated by the primary or supporting selection.
- Supporting precision measures whether selected supporting skills were explicitly allowed.
- Fixture validation is a CI gate. Model scores are an evidence report until a representative baseline is recorded.
