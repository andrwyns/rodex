# Roblox Audit

## Topic scope

Do not use for designing a new feature, fixing one isolated bug, or profiling without codebase review.

Use this topic to review an existing Roblox project.

## Focus

- Server authority for rewards, purchases, damage, inventory, and saved data.
- Third-party models, including animation packs: look for scripts nested inside unusual parents such as `Pose` or configuration objects, a known backdoor pattern, and remove them before use.
- Remote input validation, request frequency, and trust boundaries.
- Module boundaries, project structure, and dependency direction.
- Cleanup, lifecycle, and connection leaks.
- Data safety, retry behavior, and migration risk.
- Performance smells such as per-frame work, duplicate assets, and heavy replication.
- Clear, actionable findings with file and line references when code is available.

## Workflow

1. Identify the scope: whole repo, subsystem, or one bug.
2. Inspect the project structure and the scripts that own state.
3. Trace client inputs to the server code that validates or mutates state.
4. Check that server-only logic stays in `ServerScriptService` or another server-only container.
5. Look for untrusted remotes, missing validation, and rate-limit gaps.
6. Inspect save/load code for `pcall`, key stability, and migration safety.
7. Look for cleanup problems like lingering connections, spawned instances, or runaway loops.
8. Classify performance issues by whether they are constant, high-frequency, or load-time costs.
9. End with prioritized fixes that are smallest first and safest first.

## Output

- Lead with findings by severity.
- Separate confirmed bugs from risks or assumptions.
- Recommend the smallest safe fix first.
- Include assumptions only when the codebase does not show the answer directly.
- When no bugs are found, still note residual risks or test gaps.

## Reviewing a change

Start at the changed contract and follow one existing caller through it. For a renamed loadout field, inspect the profile loader, the equip command, the character setup path and the next save. Run a fixture written in the old format through those actual entry points when available. A default added by the new loader can hide a migration that silently clears the old selection.

For each finding, name the caller and input, show the first incorrect result, and explain the player or data impact. Include a file and line for the owning branch and a check that would distinguish the fix. If two legacy items share a name, preserve both copies and identify which selection behavior needs a product decision.
