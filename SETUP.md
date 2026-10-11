# Rodexbot Setup

Rodexbot packages guidance skills. It does not install a Studio connection,
input bridge, or game scripts. For optional live work, follow the current
[official Studio MCP guide](https://create.roblox.com/docs/studio/mcp) and the
[capability contract](skills/rodexbot/references/studio-capabilities.md).
Use tools actually exposed by the harness; the new workflows also work as
planning and code guidance when Studio tools are unavailable.

This plugin uses a repo-local Codex marketplace layout.
It is not the home-directory personal marketplace at `~/.agents/plugins/marketplace.json`.

## Layout

- Marketplace root: `/path/to/codex-marketplace`
- Marketplace file: `/path/to/codex-marketplace/.agents/plugins/marketplace.json`
- Plugin folder: `/path/to/codex-marketplace/plugins/rodexbot`

Replace `/path/to/codex-marketplace` with your marketplace's actual path.

## Install On Mac

```bash
codex plugin marketplace add /path/to/codex-marketplace
codex plugin add rodexbot@personal
```

## Install On Windows

Use the same folder layout on Windows. Codex only finds this marketplace if the exact root folder exists on that machine.

Create this folder structure:

```text
C:\Users\YOURNAME\Documents\codex-marketplace\
  .agents\plugins\marketplace.json
  plugins\rodexbot
```

Then:

1. Put this file at `C:\Users\YOURNAME\Documents\codex-marketplace\.agents\plugins\marketplace.json`:

```json
{
  "name": "personal",
  "interface": {
    "displayName": "Personal"
  },
  "plugins": [
    {
      "name": "rodexbot",
      "source": {
        "source": "local",
        "path": "./plugins/rodexbot"
      },
      "policy": {
        "installation": "AVAILABLE",
        "authentication": "ON_INSTALL"
      },
      "category": "Productivity"
    }
  ]
}
```

2. Clone `https://github.com/andrwyns/rodexbot.git` into `C:\Users\YOURNAME\Documents\codex-marketplace\plugins\rodexbot`.

3. Run:

```bash
codex plugin marketplace add C:\Users\YOURNAME\Documents\codex-marketplace
codex plugin add rodexbot@personal
```

## Why This Works

- The repo-local marketplace file tells Codex where the plugin lives.
- The plugin path in `marketplace.json` is relative to the marketplace root.
- That means Codex can find the plugin after you clone the repo on each machine.

## Upgrading from Roblox Dev Toolkit

The plugin name changes to `rodexbot` in version 2.0.0. New clones use the
`plugins/rodexbot` folder and `./plugins/rodexbot` marketplace source path.
An existing clone can keep its older folder name if its marketplace source path
matches. If you rename an existing folder, update that source path too; for a Git
submodule, use `git mv` and keep `.gitmodules` aligned with the new path.

Update your marketplace entry, then install `rodexbot@personal`. An installed
copy of `roblox-dev-toolkit` does not become Rodexbot automatically. Once you
switch, disable or remove the older copy in your plugin settings to avoid
loading both sets of skills. Do not edit the installed cache by hand.

If project instructions name old skills, use the
[migration table](docs/skill-migration.md) to update them. Start with `rodexbot`
for mixed requests, or choose one of its seven specialist roles.

## What this plugin does

- Eight broad roles with selectively loaded topic references.
- Documentation lookup with official online fallback when a local snapshot is absent.
- Server-authoritative gameplay, safe persistence, NPCs, maps, UI and polish.
- Dated official documentation, community techniques and observable UI examples.
- Separate static inspection, actual gameplay, device measurements and release evidence.

## Install in Claude Code

The repository is also a Claude Code plugin and a single-plugin marketplace
(`.claude-plugin/`). Both reuse the same `skills/` folder.

```text
/plugin install rodexbot --marketplace andrwyns/rodexbot
```

Or, in two steps: `/plugin marketplace add andrwyns/rodexbot`, then
`/plugin install rodexbot@rodexbot`. To try a local checkout without
installing, run `claude --plugin-dir /path/to/rodexbot`. Disable older copies
so the same skills are not loaded twice.

## Validate local changes

From plugin root, run:

```bash
python3 -m unittest discover -s tests
python3 scripts/validate_plugin.py
python3 scripts/check_claims.py check
git diff --check
```

These checks validate plugin structure, documentation links, the repository's
tools and the freshness of recorded platform facts. To lint, type-check and
test the Luau reference modules, install the pinned toolchain and run
`python3 scripts/qa.py all`. See [docs/VALIDATION.md](docs/VALIDATION.md). None
of these checks run Roblox Studio. Use Studio `Server & Clients`, Device
Emulator, profilers and representative devices for runtime verification.

## What to edit first

- `skills/rodexbot/SKILL.md` for coordination and role routing.
- The relevant role's `SKILL.md` for topic selection and workflow.
- Its `references/` folder for detailed guidance.
- `docs/research/` for source coverage and freshness records.
- `scripts/validate_plugin.py` for structural validation.

CLI examples were checked against the installed Codex CLI help on 2026-09-29.
Your app version and plugin availability may differ.
