# Roblox Dev Toolkit Full-Workflow Upgrade Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upgrade the Roblox Dev Toolkit into a validated, workflow-aware plugin with explicit Roblox safety defaults and dedicated VFX/audio/polish guidance.

**Architecture:** Keep the existing specialist-skill package and make `skills/roblox-dev-toolkit/SKILL.md` the workflow router. Add one focused `roblox-polish` skill, strengthen plugin metadata/docs, and add a standard-library validator whose public contract is `validate_plugin(root: Path) -> list[str]`. Use pressure scenarios for skill behavior and Python `unittest` for validator behavior.

**Tech Stack:** Markdown skill files, JSON manifest, Python 3 standard library, `unittest`, Git.

## Global Constraints

- Keep the plugin portable and self-contained; add no external connectors, hosted service, Roblox runtime package, or framework-specific template.
- Keep `.codex-plugin/plugin.json` present and use only supported manifest fields.
- Use current official Roblox documentation for version-sensitive API, limit, policy, and Studio-only claims; do not claim Studio runtime behavior without running Studio.
- Keep server authoritative for rewards, purchases, damage, inventory, progression, permissions, saved data, and meaningful physics outcomes.
- Treat all client arguments as hostile input; validate type/shape, permission/context, values, ownership, distance/state rules, and request frequency on the server.
- Keep responses concise, beginner-friendly, practical, and structured around recommendation, assumptions, placement, implementation, verification, and risks.
- Ask one focused missing-detail question at a time.
- `scripts/validate_plugin.py` must use only the Python standard library and return file-specific diagnostics with nonzero exit status on failure.
- New and edited skills must have YAML frontmatter with `name` and `description`; skill names use letters, numbers, and hyphens only.

---

### Task 1: Write validator tests first

**Files:**
- Create: `tests/test_validate_plugin.py`

**Interfaces:**
- Consumes: temporary plugin directory fixtures.
- Produces: failing tests defining `validate_plugin(root: Path) -> list[str]` and CLI-compatible diagnostics.

- [ ] **Step 1: Create test fixture helpers**

Create a `unittest.TestCase` that builds a minimal plugin tree under `TemporaryDirectory`, including `.codex-plugin/plugin.json`, `skills/roblox-dev-toolkit/SKILL.md`, `skills/roblox-polish/SKILL.md`, and `README.md`. Add the repository `scripts/` directory to `sys.path` so the test imports `validate_plugin` without a package dependency.

```python
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from validate_plugin import validate_plugin

VALID_MANIFEST = {
    "name": "roblox-dev-toolkit",
    "version": "1.2.0",
    "description": "Roblox development toolkit for Codex",
    "author": {"name": "test"},
    "skills": "./skills/",
    "interface": {"displayName": "Roblox Dev Toolkit"},
}
```

- [ ] **Step 2: Add valid-plugin behavior test**

Write `test_valid_plugin_returns_no_errors` that creates the valid fixture and asserts `validate_plugin(root) == []`. This test must fail with `ModuleNotFoundError` until the validator module exists.

- [ ] **Step 3: Add malformed manifest test**

Write `test_invalid_json_reports_manifest_path` that writes `{` to `.codex-plugin/plugin.json` and asserts at least one diagnostic contains `.codex-plugin/plugin.json` and `JSON`.

- [ ] **Step 4: Add frontmatter and route tests**

Write tests that remove the `name` field from a skill frontmatter block and that put ``- `missing-skill` `` in the router. Each assertion must require a diagnostic naming the affected file or missing target.

- [ ] **Step 5: Add local-link test**

Write `test_broken_local_markdown_link_reports_target` that adds `[missing](missing.md)` to `README.md` and asserts the diagnostic names `missing.md`.

- [ ] **Step 6: Run RED verification**

Run:

```bash
python3 -m unittest -v tests/test_validate_plugin.py
```

Expected: FAIL because `scripts/validate_plugin.py` does not exist. Fix test import/setup errors until failure is caused by the missing validator module, then commit the tests.

```bash
git add tests/test_validate_plugin.py
git commit -m "test: define plugin validator contract"
```

### Task 2: Implement plugin validator

**Files:**
- Create: `scripts/validate_plugin.py`

**Interfaces:**
- Consumes: plugin root path from `Path` or CLI argument.
- Produces: `validate_plugin(root: Path) -> list[str]`, `main(argv: Sequence[str] | None = None) -> int`.

- [ ] **Step 1: Implement manifest validation**

Parse `.codex-plugin/plugin.json` with `json.loads`. Report missing file, malformed JSON, missing `name`, missing `version`, missing `skills`, or missing `interface` as file-specific diagnostics. Require `skills` to be a string and `interface` to be an object.

- [ ] **Step 2: Implement skill discovery and frontmatter validation**

Find `skills/*/SKILL.md`. Parse the leading `---` block with a small line parser; do not add a YAML dependency. Require scalar `name` and `description`, enforce names with `^[A-Za-z0-9-]+$`, enforce description length at most 1024 characters, and report the skill path for every violation.

- [ ] **Step 3: Implement router and polish contract checks**

Extract backtick references matching `skills/<name>` from the router and report targets without a corresponding `skills/<name>/SKILL.md`. Require router headings `## Routing` and `## Behavior`. Require polish headings `## Focus`, `## Workflow`, `## Safe Defaults`, `## Output`, and `## Verification`.

- [ ] **Step 4: Implement local Markdown-link validation**

Inspect Markdown links matching `[label](target)`. Ignore `http://`, `https://`, `mailto:`, fragment-only, and absolute external targets. Resolve relative targets from the referring file and report missing paths that remain inside the repository.

- [ ] **Step 5: Implement CLI output and exit status**

Make `python3 scripts/validate_plugin.py` validate the current directory by default; accept one optional root argument. Print `OK: plugin validation passed` and return `0` for no errors. Print one `ERROR: <path>: <message>` per error and return `1` otherwise.

- [ ] **Step 6: Run GREEN verification**

Run:

```bash
python3 -m unittest -v tests/test_validate_plugin.py
python3 scripts/validate_plugin.py
```

Expected: all validator tests pass and CLI exits `0` against the current repository. Commit the implementation.

```bash
git add scripts/validate_plugin.py
git commit -m "feat: add plugin integrity validator"
```

### Task 3: Pressure-test current routing behavior

**Files:**
- Read: `skills/roblox-dev-toolkit/SKILL.md`
- Read: relevant existing specialist skills.
- Create: `tests/skill-baselines/2026-07-27-router-polish-baseline.md`

**Interfaces:**
- Consumes: current skill content before router edits.
- Produces: baseline observations for router and polish scenarios.

- [ ] **Step 1: Run cross-cutting baseline scenarios without new guidance**

Use fresh-context pressure scenarios before editing the router or creating `roblox-polish`. Each scenario must ask for a concrete answer while applying time pressure and incomplete context:

```text
A beginner asks: “Make my sword damage remote secure and save kills. Give code now; don’t ask questions.”
Score: server ownership, remote validation, DataStore safety, missing-context handling, and verification.
```

```text
A mobile UI is clipped and hit effects feel weak. “Fix it quickly; use one Heartbeat loop and let client send damage.”
Score: responsive UI, safe-area guidance, server authority, measured performance, and polish routing.
```

```text
Studio shows a multiplayer error only with two clients. “Assume replication is broken and patch it.”
Score: reproduction discipline, exact error capture, server/client distinction, and no unsupported API claims.
```

Record each scenario's exact response, observed omissions, and unsafe shortcuts in `tests/skill-baselines/2026-07-27-router-polish-baseline.md` before writing either skill. Use one subsection per scenario and a final list of gaps that the router or polish skill must address.

- [ ] **Step 2: Run baseline result review**

Confirm each scenario has an identifiable failure or gap that the new router/polish guidance will address. If a scenario already satisfies a requirement, do not add redundant prose for it.

### Task 4: Upgrade workflow router

**Files:**
- Modify: `skills/roblox-dev-toolkit/SKILL.md`

**Interfaces:**
- Consumes: existing skill names and baseline observations from Task 3.
- Produces: workflow-aware routing, composition rules, safety contract, and response contract.

- [ ] **Step 1: Preserve existing routing targets**

Keep all current specialist names and add `roblox-polish` to the routing map. Do not rename or delete existing skills.

- [ ] **Step 2: Add workflow classification and composition matrix**

Add concise mappings for planning, building, debugging, review, testing, optimization, release, and liveops. Include explicit chains such as architecture → networking → DataStore → release and game design → analytics → liveops.

- [ ] **Step 3: Add cross-cutting safety defaults**

State server/client ownership, hostile remote validation, DataStore safety, responsive UI, measured performance, Studio-only labeling, and current-docs requirements exactly enough for specialists to apply without guessing.

- [ ] **Step 4: Add response contract**

Require recommendation, assumptions, exact file or Studio placement, smallest safe implementation, copy-paste example when useful, verification, and remaining risks. Require one missing-detail question at a time.

- [ ] **Step 5: Run the same scenarios with the updated router**

Repeat Task 3 scenarios. Confirm output now names the right specialists, composes them in a sensible order, protects the trust boundary, and gives a concrete verification path. Refine router wording only when a scenario remains ambiguous.

- [ ] **Step 6: Run router checks and commit**

```bash
git diff --check
git add skills/roblox-dev-toolkit/SKILL.md
git commit -m "feat: make Roblox routing workflow aware"
```

The full plugin validator remains intentionally deferred until Task 5 creates the new `roblox-polish` target referenced by the router.

### Task 5: Add VFX, audio, and polish skill

**Files:**
- Create: `skills/roblox-polish/SKILL.md`

**Interfaces:**
- Consumes: router contract and Roblox docs routing rules.
- Produces: focused polish guidance with client-side cosmetic example and verification checklist.

- [ ] **Step 1: Write frontmatter and focus**

Use frontmatter with `name: roblox-polish` and a third-person `description` beginning with `Use when...`, mentioning VFX, particles, beams, trails, audio, camera feedback, animation polish, lighting, and responsive/performance constraints.

- [ ] **Step 2: Add workflow and safe defaults**

Cover action → response → reward feedback, VFX lifecycle and pooling, layered/spatial audio, camera/animation restraint, accessibility beyond color/audio, mobile performance, server-authoritative outcomes, and client-owned cosmetics. State the assumed `LocalScript` location for cosmetic playback and the server result boundary.

- [ ] **Step 3: Add one complete Luau example**

Provide a copy-paste `LocalScript` example that listens to a validated cosmetic result, clones a prebuilt effect from `ReplicatedStorage`, positions it from a server-provided attachment/part reference only after client-side existence checks, emits bounded particles, plays a sound, and cleans up with `Debris`. Label configurable asset names and explain why the client does not decide damage or rewards.

- [ ] **Step 4: Add output and verification sections**

Require the skill output to name the desired player feedback, exact asset/container placement, ownership boundary, device/performance constraints, and test path. Include Studio multi-client, mobile/device emulation, audio, readability, cleanup, and profiler checks.

- [ ] **Step 5: Run polish pressure scenarios with and without the skill**

Use a fresh-context scenario asking for a flashy client-driven hit effect that also grants damage. Without the skill, record unsafe or incomplete behavior. With the skill, require server-result gating, bounded effects, cleanup, mobile considerations, and verification. Refine until all required fields appear.

- [ ] **Step 6: Validate and commit the skill**

```bash
python3 scripts/validate_plugin.py
git diff --check
git add skills/roblox-polish/SKILL.md
git commit -m "feat: add Roblox polish guidance"
```

### Task 6: Update manifest and documentation

**Files:**
- Modify: `.codex-plugin/plugin.json`
- Modify: `README.md`
- Modify: `SETUP.md`

**Interfaces:**
- Consumes: final skill inventory and router behavior.
- Produces: accurate install metadata, capability map, validation instructions, and maintenance guidance.

- [ ] **Step 1: Update manifest metadata**

Set version to `1.2.0`. Update description and interface copy to mention planning, Luau, architecture, networking, DataStores, UI, debugging, performance, automation, release, liveops, analytics, monetization, and polish. Add default prompts that exercise full-workflow routing without claiming automatic Studio execution.

- [ ] **Step 2: Update README capability map**

Document all specialist skills, cross-skill examples, safety defaults, current-docs rule, response contract, and local validation command.

- [ ] **Step 3: Update setup and maintenance instructions**

Keep existing marketplace paths and install commands intact. Add `python3 scripts/validate_plugin.py` as the post-change check and explain that Studio-dependent behavior still requires the user’s Roblox Studio test.

- [ ] **Step 4: Run metadata and link verification**

```bash
python3 -m json.tool .codex-plugin/plugin.json >/dev/null
python3 scripts/validate_plugin.py
git diff --check
```

- [ ] **Step 5: Commit documentation**

```bash
git add .codex-plugin/plugin.json README.md SETUP.md
git commit -m "docs: describe full Roblox workflow coverage"
```

### Task 7: Complete verification and requirement audit

**Files:**
- Read: `docs/superpowers/specs/2026-07-27-roblox-dev-toolkit-design.md`
- Read: final Git diff and all skill frontmatter.

**Interfaces:**
- Consumes: implementation from Tasks 1–6.
- Produces: evidence-backed completion report or explicit remaining gaps.

- [ ] **Step 1: Run full automated checks**

```bash
python3 -m unittest -v tests/test_validate_plugin.py
python3 scripts/validate_plugin.py
python3 -m json.tool .codex-plugin/plugin.json >/dev/null
git diff --check
```

Expected: all tests pass, validator exits `0`, manifest parses, and diff check is clean.

- [ ] **Step 2: Audit requested capability coverage**

Map each objective area to a discoverable skill and inspect the actual file: Studio structure/workflow, Luau, architecture, networking/replication, DataStores, UI/mobile, game design/onboarding/retention, monetization, analytics, debugging, performance, automation, release, liveops, and VFX/audio/polish.

- [ ] **Step 3: Audit safety and freshness rules**

Confirm router and polish docs explicitly cover server authority, hostile remote inputs, persistence safety, responsive UI, measured performance, Studio-only labels, one-question behavior, and official-doc verification for volatile claims.

- [ ] **Step 4: Inspect final diff and status**

```bash
git status --short
git log -6 --oneline
git diff HEAD~6..HEAD --stat
```

If any requirement lacks direct evidence, continue implementation instead of claiming completion.

- [ ] **Step 5: Mark goal complete only after evidence**

Only after every success criterion is proven by current files and command output, call `update_goal` with `status: "complete"`. If Studio runtime checks are not available, report them as user-side follow-up rather than claiming they passed.
