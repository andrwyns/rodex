---
name: roblox-audit
description: Review Roblox codebases for security, architecture, data safety, performance risk, and maintainability. Use when the user wants a codebase review, checklist, or prioritized findings.
---

# Roblox Audit

Use this skill to review an existing Roblox project.

## Focus

- Server authority for rewards, purchases, damage, inventory, and saved data.
- Remote input validation and rate limits.
- Module boundaries and project structure.
- Cleanup, lifecycle, and connection leaks.
- Clear, actionable findings with file and line references when code is available.

## Output

- Lead with findings by severity.
- Separate confirmed bugs from risks or assumptions.
- Recommend the smallest safe fix first.
