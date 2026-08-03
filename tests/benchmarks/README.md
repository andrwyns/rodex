# Routing Benchmarks

This directory stores aggregate routing benchmark artifacts only.

- Keep raw provider responses, API keys, and credentials out of the repository.
- Save committed benchmark summaries as versioned JSON reports produced by `scripts/evaluate_routing.py`.
- `routing-baseline.json` is intentionally absent until an independent routing pass selects primaries from prompt text plus packaged skill descriptions/router, without reading `expected_primary` during selection.

Status on 2026-08-03:

- Task 2 implemented evaluator report generation and baseline comparison.
- First real 84-prompt baseline is still blocked for this task handoff.
- No benchmark metrics were fabricated or committed.
- Any temporary oracle-derived baseline artifact should remain uncommitted.
