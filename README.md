# roblox-dev-toolkit

Manual-use Codex plugin for Roblox game-development guidance: plan, structure, build, debug, test, optimize, polish, release, and operate live games.

## Capability map

- `roblox-dev-toolkit`: workflow router, cross-skill composition, safety defaults, and concise response contract.
- `roblox-workflow`, `roblox-architecture`, `roblox-engineer`: Studio organization, project structure, boundaries, refactoring strategy, and maintainability.
- `roblox-world-building`: maps, traversal geometry, room blueprints, interiors, architectural details, props, and optional environmental storytelling.
- `roblox-npc`: enemy and companion perception, behavior states, navigation, spawning, server authority, and lifecycle cleanup.
- `roblox-art-direction`: read-only scene composition review, palette, focal hierarchy, scale, readability, and scoped showcase capture guidance.
- `roblox-playtesting`: separate structural and gameplay QA, critical-path runs, fresh observations, and reproducible bug reports.
- `roblox-docs`, `roblox-luau-assistant`, `roblox-audit`: Creator Documentation lookup, Luau code, review, security, and data/performance risk checks.
- `roblox-networking`, `roblox-datastore`: server authority, remotes, replication, prediction, persistence, schemas, migrations, and save failure handling.
- `roblox-ui`, `roblox-polish`: responsive ScreenGui design plus VFX, particles, beams, trails, audio, camera, animation, lighting, and player feedback.
- `roblox-debugger`, `roblox-performance`, `roblox-automation`: Studio errors, runtime/multiplayer diagnosis, profiling, device emulation, and repeatable tests.
- `roblox-release`: QA, publish readiness, cross-device checks, rollout, and update communication.
- `roblox-game-design`, `build-roblox-hit-game`: core loop, onboarding, retention, discovery, packaging, launch, scope, and growth.
- `roblox-analytics`, `roblox-monetization`, `roblox-liveops`: metrics, experiments, products/passes/subscriptions, events, configs, cadence, and rollback.

## Routing examples

- Secure gameplay with saved progression: architecture → networking → DataStore → release.
- Mobile feature with stronger feedback: networking → UI → polish → performance.
- Multiplayer bug with uncertain API behavior: debugger → networking → docs.
- Live update: analytics → liveops → release.
- New playable area: world building → polish → art direction → playtesting.
- NPC encounter: NPC behavior → Luau implementation → playtesting.

For a full build, use the [production workflow](skills/roblox-dev-toolkit/references/production-workflow.md)
to keep handoffs, shared ownership, and acceptance criteria explicit.

## Claudeblox-derived workflows

Version `1.3.0` adapts useful workflows from
[Claudeblox](https://github.com/Claudeblox/claudeblox): room identity and object
manifests, layered environment production, NPC state machines, read-only art
review, and structural versus gameplay QA. See the
[source and adaptation map](docs/claudeblox-adaptation.md) for the pinned
revision and [MIT notice](third-party/claudeblox-LICENSE.txt).

These are portable guidance skills. Live work uses tools exposed by the
current harness after [capability discovery](skills/roblox-dev-toolkit/references/studio-capabilities.md).
The plugin adds no MCP server, control bridge, perpetual build loop, or
automatic publication. Existing project models, conventions, and budgets guide
implementation. Delegation follows user or project authorization.

## Safety defaults

- Server owns damage, rewards, purchases, inventory, progression, permissions, meaningful physics outcomes, and saved data.
- Client owns input, presentation, prediction, and cosmetic responsiveness.
- Treat remote arguments as hostile; validate type/shape, context, ownership, values, distance/state rules, and request rate on the server.
- Use versioned persistence schemas, safe failure handling, `UpdateAsync` when merge safety matters, migrations, and Studio/live-data separation.
- Test UI on touch, mouse, controller, narrow screens, safe areas, and landscape. Measure performance before optimizing.

## Response contract

Router output aims for: recommendation; assumptions or one focused question; exact Studio/file placement; smallest safe implementation; copy-paste code when useful; verification; and remaining risks. Studio-dependent behavior is never claimed as run unless Roblox Studio was actually used.

## Docs freshness

`roblox-docs` uses the local Creator Documentation snapshot as the starting source. Verify version-sensitive APIs, limits, policies, beta behavior, and Studio-only features against current official Roblox Creator Documentation before making definitive claims.

## Validation

Optional maintainer tooling exists for local structural validation after changing skills, docs, or metadata. It checks manifest shape, skill frontmatter, trigger boundaries, router coverage, required router/polish sections, and local Markdown links.

This validation is for maintainers only and does not affect plugin behavior or user-facing guidance.

```sh
python3 -m unittest discover -v
python3 scripts/validate_plugin.py
```

Fresh-context [skill application scenarios](tests/skill_scenarios.md) exercise
retrieval, missing tools, partial edits, lifecycle failures, and evidence limits.
See the [adaptation verification record](docs/claudeblox-verification.md).

## Scope

This plugin provides guidance, code examples, review, planning, and verification paths. It does not replace Roblox Studio, run Studio tests on the user’s behalf, or guarantee that a game is secure, performant, policy-compliant, or ready to publish without project-specific evidence.

See [SETUP.md](SETUP.md) for repo-local marketplace installation. See [skills/roblox-dev-toolkit/SKILL.md](skills/roblox-dev-toolkit/SKILL.md) for routing behavior.
