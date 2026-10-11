# Roblox Dev Toolkit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a local Codex plugin repo on Desktop that bundles the three Roblox skill folders into one general Roblox dev toolkit.

**Architecture:** The repo is a simple plugin package with a minimal Codex manifest at `.codex-plugin/plugin.json`, documentation at `README.md`, and one `skills/` subtree that contains the three Roblox skill folders unchanged. The Git repo is the delivery vehicle; the plugin remains local and self-contained, with no extra runtime code or MCP plumbing in the first version.

**Tech Stack:** Git, Codex plugin manifest JSON, Markdown, shell filesystem operations.

## Global Constraints

- Keep `.codex-plugin/plugin.json` present.
- Do not add unsupported manifest fields.
- Preserve the three Roblox skill folders as separate skill directories.
- Keep paths relative inside plugin content where applicable.
- Make the result Git-tracked and ready for local iteration.

---

### Task 1: Scaffold repo files

**Files:**
- Create: `README.md`
- Create: `.gitignore`
- Create: `.codex-plugin/plugin.json`

**Interfaces:**
- Consumes: plugin name `roblox-dev-toolkit`, author `andrewnguyen`
- Produces: valid Codex plugin metadata and basic repo docs

- [ ] **Step 1: Write repo metadata**

```json
{
  "name": "roblox-dev-toolkit",
  "version": "1.0.0",
  "description": "General Roblox development toolkit for Codex",
  "author": {
    "name": "andrewnguyen"
  },
  "interface": {
    "displayName": "Roblox Dev Toolkit",
    "shortDescription": "General Roblox development toolkit",
    "longDescription": "A Codex plugin that bundles Roblox docs, engineering, and hit-game workflow skills.",
    "developerName": "andrewnguyen",
    "category": "Productivity"
  }
}
```

- [ ] **Step 2: Add repo notes**

```md
# roblox-dev-toolkit

Codex plugin for Roblox development.
```

- [ ] **Step 3: Add ignore rules**

```gitignore
.DS_Store
*.log
```

### Task 2: Copy Roblox skills

**Files:**
- Create: `skills/build-roblox-hit-game/SKILL.md`
- Create: `skills/build-roblox-hit-game/agents/openai.yaml`
- Create: `skills/build-roblox-hit-game/references/*`
- Create: `skills/roblox-docs/SKILL.md`
- Create: `skills/roblox-docs/agents/openai.yaml`
- Create: `skills/roblox-docs/references/*`
- Create: `skills/roblox-docs/scripts/search_docs.py`
- Create: `skills/roblox-engineer/SKILL.md`
- Create: `skills/roblox-engineer/agents/openai.yaml`
- Create: `skills/roblox-engineer/references/*`

**Interfaces:**
- Consumes: the three existing skill folders from `/Users/andrewnguyen/Downloads/roblox-skills`
- Produces: plugin-local skill folders with the same contents

- [ ] **Step 1: Copy skill trees**

```bash
cp -R source/build-roblox-hit-game skills/
cp -R source/roblox-docs skills/
cp -R source/roblox-engineer skills/
```

- [ ] **Step 2: Verify file presence**

```bash
find skills -maxdepth 2 -type f | sort
```

### Task 3: Initialize git history

**Files:**
- Modify: `.gitignore`
- Track: all repo files

**Interfaces:**
- Consumes: scaffolded repo contents
- Produces: first commit on `main`

- [ ] **Step 1: Stage files**

```bash
git add .
```

- [ ] **Step 2: Commit scaffold**

```bash
git commit -m "Initial Roblox dev toolkit scaffold"
```

