# Routing Benchmarks

This directory stores aggregate routing benchmark artifacts only.

- Keep raw provider responses, API keys, and credentials out of the repository.
- Save committed benchmark summaries as versioned JSON reports produced by `scripts/evaluate_routing.py`.
- `routing-baseline.json` records the first independent routing pass over all 84 cases.

Benchmark provenance:

- Date: 2026-08-03
- Source: independent Codex blind forward test
- Context: no provider was called, and no provider or API credentials were used.
- Input: a derived view containing only each case `id`, `prompt`, and `tags`, plus the packaged skill frontmatter and router descriptions.
- All primary and optional supporting selections were completed before evaluator expectations were inspected.
- The existing evaluator scored all 84 cases and produced the versioned metrics in `routing-baseline.json`.
