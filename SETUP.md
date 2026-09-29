# Roblox Dev Toolkit Setup

The toolkit packages guidance skills. It does not install a Studio connection,
input bridge, or game scripts. For optional live work, follow the current
[official Studio MCP guide](https://create.roblox.com/docs/studio/mcp) and the
[capability contract](skills/roblox-dev-toolkit/references/studio-capabilities.md).
Use tools actually exposed by the harness; the new workflows also work as
planning and code guidance when Studio tools are unavailable.

This plugin uses a repo-local Codex marketplace layout.
It is not the home-directory personal marketplace at `~/.agents/plugins/marketplace.json`.

## Layout

- Marketplace root: `/path/to/codex-marketplace`
- Marketplace file: `/path/to/codex-marketplace/.agents/plugins/marketplace.json`
- Plugin folder: `/path/to/codex-marketplace/plugins/roblox-dev-toolkit`

Replace `/path/to/codex-marketplace` with your marketplace's actual path.

## Install On Mac

```bash
codex plugin marketplace add /path/to/codex-marketplace
codex plugin add roblox-dev-toolkit@personal
```

## Install On Windows

Use the same folder layout on Windows. Codex only finds this marketplace if the exact root folder exists on that machine.

Create this folder structure:

```text
C:\Users\YOURNAME\Documents\codex-marketplace\
  .agents\plugins\marketplace.json
  plugins\roblox-dev-toolkit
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
      "name": "roblox-dev-toolkit",
      "source": {
        "source": "local",
        "path": "./plugins/roblox-dev-toolkit"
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

2. Clone the GitHub repo into `C:\Users\YOURNAME\Documents\codex-marketplace\plugins\roblox-dev-toolkit`.

3. Run:

```bash
codex plugin marketplace add C:\Users\YOURNAME\Documents\codex-marketplace
codex plugin add roblox-dev-toolkit@personal
```

## Why This Works

- The repo-local marketplace file tells Codex where the plugin lives.
- The plugin path in `marketplace.json` is relative to the marketplace root.
- That means Codex can find the plugin after you clone the repo on each machine.

## What this plugin does

- Routes Roblox questions to the smallest useful focused skill set.
- Covers Studio organization, architecture, Luau, secure remotes, replication, DataStores, responsive UI, debugging, performance, automation, release, game design, onboarding, retention, analytics, monetization, liveops, and VFX/audio polish.
- Adds room blueprints/world building, NPC behavior, scene review, and structural/gameplay playtesting.
- Keeps client presentation separate from server-authoritative gameplay and persistence.
- Gives practical code examples plus Studio, device, metric, and regression verification paths.
- Defers version-sensitive API, limits, policies, and Studio-only behavior to current official Roblox documentation.

## Validate local changes

From plugin root, run:

```bash
python3 -m unittest -v tests/test_validate_plugin.py
python3 scripts/validate_plugin.py
python3 -m json.tool .codex-plugin/plugin.json >/dev/null
git diff --check
```

These checks validate plugin structure and documentation links. They do not run Roblox Studio; use Studio `Server & Clients`, Device Emulator, profilers, and representative devices for runtime verification.

## What to edit first

- `skills/roblox-dev-toolkit/SKILL.md` for routing behavior.
- The specialist skill that matches your task.
- `skills/roblox-polish/SKILL.md` for VFX, audio, camera, lighting, animation, and player-feedback guidance.
- `scripts/validate_plugin.py` when adding or editing plugin skills.
