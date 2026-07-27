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

1. Clone the GitHub repo.
2. Place the cloned plugin folder at `Desktop/codex-marketplace/plugins/roblox-dev-toolkit`.
3. Copy or create the marketplace file at `Desktop/codex-marketplace/.agents/plugins/marketplace.json`.
4. Make sure the marketplace entry points to `./plugins/roblox-dev-toolkit`.

## What this plugin does

- Routes Roblox questions to the right focused skill.
- Helps with docs, audits, Luau, game design, workflow, debugging, architecture, UI, data stores, networking, performance, and release checks.

## What to edit first

- `skills/roblox-dev-toolkit/SKILL.md` for routing behavior.
- The specialist skill that matches your task.
