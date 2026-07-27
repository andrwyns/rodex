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

That is why the repo should live inside `codex-marketplace/plugins/roblox-dev-toolkit`. The marketplace file points to the plugin by relative path, so Codex can find it after you install the marketplace.

### Windows setup

1. Create `Desktop/codex-marketplace`.
2. Clone the GitHub repo into `Desktop/codex-marketplace/plugins/roblox-dev-toolkit`.
3. Copy the marketplace file to `Desktop/codex-marketplace/.agents/plugins/marketplace.json`.
4. Run:

```bash
codex plugin marketplace add /Users/andrewnguyen/Desktop/codex-marketplace
codex plugin add roblox-dev-toolkit@personal
```

### What those steps do

- Step 1 gives Codex a folder that contains the marketplace config.
- Step 2 puts the plugin source where the marketplace entry expects it.
- Step 3 registers the plugin with Codex.
- Step 4 installs the plugin into your local Codex cache.

## What this plugin does

- Routes Roblox questions to the right focused skill.
- Helps with docs, audits, Luau, game design, workflow, debugging, architecture, UI, data stores, networking, performance, and release checks.

## What to edit first

- `skills/roblox-dev-toolkit/SKILL.md` for routing behavior.
- The specialist skill that matches your task.
