---
name: roblox-debugger
description: Diagnose Roblox runtime bugs, Studio errors, replication issues, and script failures. Use when the user has an error message or unexpected behavior.
---

# Roblox Debugger

Use this skill to find the cause of Roblox bugs.

## Focus

- Read the exact error and script location.
- Reproduce the issue in the smallest possible test.
- Separate client, server, and replication behavior.
- Check script type, RunContext, instance lifetime, and remote payloads.
- Inspect Output, Script Analysis, and Developer Console before changing code.
- Test multi-client behavior when the bug might be network-related.
- Check for yield timing, missing `WaitForChild` assumptions, and cleanup leaks.

## Output

- Start with the most likely cause.
- Then give the fastest repro and fix path.
- When useful, include a tiny repro script or one-step diagnostic.
- State whether the fix belongs on the server, client, or both.
