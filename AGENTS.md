# Working on Rodex

Rodex is a Roblox development plugin for Codex and Claude Code. Both load the same skills from `skills/`. Edit the repository checkout so changes reach both installations.

## Where to make changes

- For skill guidance, use the [role routing table](skills/rodex/SKILL.md) to find the role that owns the topic. Keep the workflow in its `SKILL.md` and put detailed examples in its `references/` directory. Update the routing table when a role's scope changes.
- For Luau reference modules, edit `roblox/src/` and place behavior tests in `roblox/tests/unit/`. The UI toolkit lives in `skills/rodex-ui/scripts/`, with Python tests in `tests/`.
- For package metadata, keep the shared name and version aligned in `.codex-plugin/plugin.json` and `.claude-plugin/plugin.json`. Keep installation instructions in [SETUP.md](SETUP.md).
- For a changing Roblox API, limit or policy, check the official Creator Documentation before updating guidance. Record the source and verification date for tracked claims in `docs/claims/claims.json`.

## Roblox project conventions

Write Roblox scripts without explanatory comments. Preserve functional directives such as `--!strict`. Use the engineering skill's [Explorer organization guide](skills/rodex-engineering/references/architecture/guide.md) for Roblox project setup and placement. Follow the UI skill's [Studio authoring workflow](skills/rodex-ui/references/ui/guide.md#author-a-screen-in-studio) for editable layouts. Scripted GUI construction requires an explicit user request. Keep scratch scripts, temporary captures and unused scaffolding out of releases.

## Checking a change

Run checks from the repository root. Use `python3 scripts/validate_plugin.py` for skill, manifest and documentation edits. For Python changes, run the affected unittest module. For Luau changes, run `python3 scripts/qa.py all --strict` with the pinned tools installed. The [validation guide](docs/VALIDATION.md) lists prerequisites and commands for reproducing CI.

Describe what the check exercised. Lune tests simulate Roblox behavior. For claims about Studio rendering, multiplayer or physical devices, record the environment and the result observed there.
