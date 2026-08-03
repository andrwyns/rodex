# Roblox Dev Toolkit Full-Workflow Upgrade Design

**Status:** Approved for specification review

**Goal:** Make the Roblox Dev Toolkit a dependable, beginner-friendly assistant for the full Roblox game-development lifecycle, from concept and project structure through implementation, testing, launch, and live updates.

## Scope

This upgrade is a content-first plugin improvement. It changes the plugin manifest, router, README/setup documentation, existing specialist skills, and validation tooling. It adds one specialist skill for VFX, audio, camera, and moment-to-moment polish.

The plugin stays portable and self-contained. It does not add external connectors, a hosted service, a Roblox runtime package, or a framework-specific project template. Roblox API claims remain subject to the local Creator Documentation source and current official Roblox documentation when the local snapshot may be stale.

## Current Context

The repository already contains:

- `.codex-plugin/plugin.json` at version `1.1.0`.
- A router skill at `skills/roblox-dev-toolkit/SKILL.md`.
- Specialist skills for hit-game design, analytics, architecture, auditing, automation, DataStores, debugging, docs, engineering, game design, liveops, Luau, monetization, networking, performance, release, UI, and workflow.
- Local Roblox docs search tooling at `skills/roblox-docs/scripts/search_docs.py`.

Current gaps are inconsistent response contracts, shallow cross-skill composition, incomplete explicit guidance for visual/audio polish, limited plugin integrity checks, and manifest/readme copy that does not advertise the full workflow.

## Design Decisions

### 1. Workflow-aware router

`skills/roblox-dev-toolkit/SKILL.md` remains the front door. It will:

1. Inspect the available Roblox project structure and existing conventions before proposing changes.
2. Classify each request by primary intent: plan, build, debug, review, test, optimize, release, or live operate.
3. Select the smallest set of specialist skills that covers the request, normally one to three.
4. Sequence specialists for cross-cutting work, such as architecture → networking → DataStore → release.
5. Ask one focused question at a time only when missing information changes the safe recommendation.
6. Route version-sensitive API or policy questions through `roblox-docs`.
7. Return practical guidance with a recommendation, assumptions, exact placement, safe implementation boundary, verification step, and remaining risks.

The router will include a compact routing matrix mapping common request phrases to specialist skills. It will explicitly call out that `roblox-polish` pairs with UI, performance, game design, or release when the request affects player-facing feel.

### 2. Consistent specialist skill contract

Existing specialist skills will keep their focused purpose and names. Each edited skill will use the following compact structure where relevant:

- `Focus`: the decisions the skill owns.
- `Workflow`: ordered steps from context inspection to recommendation or implementation.
- `Safe defaults`: server/client boundaries, current-docs requirements, data safety, and platform constraints.
- `Output`: the minimum useful answer shape.
- `Verification`: the smallest test, Studio mode, metric, or review that proves the advice worked.

Skills will cross-reference other skill names rather than duplicate long workflows. Guidance will use observable conditions and output contracts when shaping behavior; it will avoid vague reminders that can be ignored under implementation pressure.

### 3. New `roblox-polish` specialist

Create `skills/roblox-polish/SKILL.md` with discovery-oriented frontmatter and concise guidance for:

- VFX: particles, beams, trails, emitters, impact bursts, readability, pooling, and cleanup.
- Lighting and environment: contrast, color scripting, atmosphere, post-processing, and mood without sacrificing performance.
- Audio: layered feedback, spatial placement, priority/ducking, one-shot cleanup, and mobile-friendly loudness.
- Camera and animation: anticipation, hit-stop-like feedback where appropriate, camera motion limits, tweening, and cancelable effects.
- Player feedback: action → response → reward, first-session clarity, accessible cues beyond color and sound, and UI integration.
- Ownership and performance: server-authoritative gameplay outcomes; client-side cosmetic presentation; bounded emitters, pooled effects, and measured frame/memory impact.

The skill will give one complete Luau example for a client-side cosmetic effect triggered by a validated server result. It will state exact script/container assumptions and identify which values should be configured rather than hard-coded.

### 4. Cross-cutting Roblox safety contract

The router and relevant specialists will converge on these defaults:

- Server owns rewards, purchases, damage, inventory, progression, permissions, saved data, and meaningful physics outcomes.
- Client owns input capture, presentation, local prediction, and cosmetic responsiveness.
- Client arguments are hostile input. Remote handlers validate type/shape, permission/context, values, ownership, distance or state rules, and request frequency before mutation.
- Remote payloads are small and explicit. `RemoteEvent` is preferred for signals; `RemoteFunction` is used only when a return value is genuinely required.
- DataStore access stays server-only. Schemas are versioned; reads/writes handle failure; merge-style writes use `UpdateAsync` when concurrency matters; migrations and Studio/live separation are explicit.
- UI is client-side, safe-area aware, responsive, and tested for touch, mouse, controller, and supported screen sizes.
- Performance recommendations begin with a measured baseline using the relevant Studio profiler, Developer Console, MicroProfiler, device emulation, or representative device.
- Current API, limit, policy, and Studio-only claims cite or defer to official Roblox documentation instead of relying on memory.

### 5. Static plugin validation

Add `scripts/validate_plugin.py` as a standard-library-only validator. It will validate observable plugin contracts, not merely grep for desired prose:

- Parse `.codex-plugin/plugin.json` and verify required manifest fields and supported value shapes.
- Discover every `skills/*/SKILL.md` and validate YAML frontmatter has `name` and `description`, names use supported characters, and descriptions are bounded.
- Verify every router target points to an existing skill directory.
- Verify local Markdown links resolve to files inside the plugin.
- Verify every specialist skill has the required sections appropriate to its role, with router and polish-specific section checks.
- Exit nonzero with file-specific messages when validation fails; print a concise success summary otherwise.

The validator will be tested first with controlled temporary plugin trees, including malformed JSON, missing frontmatter, broken routes, broken links, and a valid fixture. It will not require Roblox Studio or third-party Python packages.

### 6. Documentation and metadata

Update:

- `.codex-plugin/plugin.json`: version, description, long description, capabilities, and default prompts to reflect the full workflow.
- `README.md`: capability map, routing examples, safety defaults, docs freshness rule, validation command, and contribution/maintenance notes.
- `SETUP.md`: what the installed plugin now covers and how to run validation after local changes.

The README and manifest will describe the plugin as an assistant for Roblox development guidance, not as a replacement for Studio or a guarantee that Studio-only behavior was executed.

## Data Flow

```text
User request
    ↓
roblox-dev-toolkit router
    ├─ inspect project/context
    ├─ choose primary workflow
    ├─ compose focused specialist skills
    └─ require roblox-docs for volatile API/policy facts
            ↓
Practical response or scoped implementation plan
    ├─ ownership and trust boundary
    ├─ exact Studio/file placement
    ├─ copy-paste example when useful
    ├─ verification path
    └─ remaining risks/assumptions
```

For implementation tasks, the response must preserve the existing project architecture unless a concrete risk justifies a focused refactor. For review/debug tasks, confirmed findings must be separated from assumptions. For game-design and liveops tasks, recommendations must name the metric or player behavior that should change and how to observe it.

## Error Handling and Safety

- Missing project context: ask one question, starting with the detail that changes the safe implementation most.
- Missing current API evidence: search the local docs source; if unavailable or stale, state the limitation and use official Roblox documentation before asserting a fact.
- Ambiguous server/client ownership: default sensitive state to the server and explain the boundary.
- Studio-only behavior: label it Studio-only and do not claim live-experience availability.
- Persistence failure: recommend safe fallback, retry/backoff where appropriate, and never suggest treating a failed save as success.
- Automation failure: preserve the smallest reproduction and rerun the same scenario after a fix.
- Performance uncertainty: recommend measurement before micro-optimization.

## Testing and Verification

The implementation will follow TDD for validation code and pressure-test the new/edited skill behavior before claiming completion:

1. Run baseline response scenarios against the current router/skill content for a cross-cutting remote/DataStore task, a mobile UI task, a Studio debugging task, and a VFX/audio task. Record missing or unsafe behavior.
2. Write failing validator tests before implementing `scripts/validate_plugin.py`.
3. Implement the smallest validator that makes those tests pass, then add malformed-fixture coverage.
4. Update one skill at a time and pressure-test its output shape and safety boundary before moving to the next skill.
5. Run static checks for all skill frontmatter and local references.
6. Run `python3 scripts/validate_plugin.py` from the repository root.
7. Run JSON parsing and Markdown/reference checks.
8. Use `git diff --check` and inspect the final diff against every requirement in this spec.

No verification will claim Roblox Studio runtime behavior unless Studio itself was run. The final report will distinguish static plugin validation from Studio-dependent checks that remain for the plugin user.

## File Map

Create:

- `skills/roblox-polish/SKILL.md`
- `scripts/validate_plugin.py`
- `tests/test_validate_plugin.py`
- `docs/superpowers/plans/2026-07-27-roblox-dev-toolkit-full-workflow.md`

Modify:

- `.codex-plugin/plugin.json`
- `README.md`
- `SETUP.md`
- `skills/roblox-dev-toolkit/SKILL.md`
- Relevant existing specialist `SKILL.md` files to align routing, safety, output, and verification contracts.

Do not modify:

- Existing Roblox docs snapshots or copied reference material unless validation identifies a broken local reference.
- User game projects; this repository contains the plugin only.

## Success Criteria

- All requested workflow areas have discoverable specialist coverage, including VFX/audio/polish.
- Router can compose specialists for cross-cutting Roblox tasks and asks one question at a time when necessary.
- Safety defaults are explicit for server authority, remotes, replication, DataStores, UI, performance, automation, and Studio-only claims.
- Responses have concise, repeatable output and verification patterns.
- Manifest, README, and setup instructions describe the actual plugin.
- Validator and tests catch malformed plugin structure and broken routing/link contracts.
- Fresh static verification passes with no unresolved required work.
