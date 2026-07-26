---
name: roblox-architecture
description: Design Roblox project structure, system boundaries, and code organization. Use when the user wants scalable architecture or a refactor plan.
---

# Roblox Architecture

Use this skill for codebase structure and boundaries.

## Focus

- One responsibility per module.
- Server-owned state and validation.
- Shared modules only when safe for both sides.
- Clean dependency direction from gameplay systems to lower-level utilities.

## Output

- Explain the structure first.
- Then map files or modules to responsibilities.
