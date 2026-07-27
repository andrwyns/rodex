# Roblox Dev Toolkit Setup

This plugin lives in a local Codex marketplace layout.

## Layout

- Marketplace root: `/Users/andrewnguyen/Desktop/codex-marketplace`
- Marketplace file: `/Users/andrewnguyen/Desktop/codex-marketplace/.agents/plugins/marketplace.json`
- Plugin folder: `/Users/andrewnguyen/Desktop/codex-marketplace/plugins/roblox-dev-toolkit`

## Install on Mac

```bash
codex plugin marketplace add /Users/andrewnguyen/Desktop/codex-marketplace
codex plugin add roblox-dev-toolkit@personal
```

## Use on another machine

Use the same folder layout on the other machine. Codex looks for a marketplace root folder that contains two things:

- `.agents/plugins/marketplace.json`
- `plugins/roblox-dev-toolkit`

The marketplace root can be `Desktop`, `Documents`, or any other folder. This repo uses `codex-marketplace` as the example name, but you can rename that folder if you want.

### Windows setup

1. Create a folder for Codex, for example:

```text
C:\Users\YOURNAME\Documents\codex-marketplace
```

2. Inside that folder, create this path:

```text
C:\Users\YOURNAME\Documents\codex-marketplace\.agents\plugins
```

3. Copy this `marketplace.json` file into that folder:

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

4. Clone the GitHub repo into this folder:

```text
C:\Users\YOURNAME\Documents\codex-marketplace\plugins\roblox-dev-toolkit
```

5. Run:

```bash
codex plugin marketplace add C:\Users\YOURNAME\Documents\codex-marketplace
codex plugin add roblox-dev-toolkit@personal
```

### What those steps do

- Step 1 gives Codex a folder that contains the marketplace config.
- Step 2 creates the exact folder Codex expects for the marketplace file.
- Step 3 gives you the file Codex needs to know about the plugin.
- Step 4 puts the plugin source where the marketplace entry expects it.
- Step 5 registers the marketplace and installs the plugin.

## What this plugin does

- Routes Roblox questions to the right focused skill.
- Helps with docs, audits, Luau, game design, workflow, debugging, architecture, UI, data stores, networking, performance, and release checks.

## What to edit first

- `skills/roblox-dev-toolkit/SKILL.md` for routing behavior.
- The specialist skill that matches your task.
