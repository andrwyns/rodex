---
name: roblox-debugger
 description: Use when a Roblox error, stack trace, failed test, replication issue, desync, or unexpected runtime behavior needs reproduction and root-cause diagnosis.
---

# Roblox Debugger

## Boundaries

Do not use for proactive profiling or maintainability review without an observed failure.

Use this skill to find the cause of Roblox bugs.

## Focus

- Read the exact error and script location.
- Reproduce the issue in the smallest possible test.
- Separate client, server, and replication behavior.
- Check script type, RunContext, instance lifetime, and remote payloads.
- Inspect Output, Script Analysis, Developer Console, and Script Profiler before changing code.
- Test multi-client behavior when the bug might be network-related.
- Use network simulation for latency-sensitive bugs.
- Check for yield timing, missing `WaitForChild` assumptions, and cleanup leaks.
- Compare client and server logs when behavior differs by side.

## Workflow

1. Capture the exact error text, stack, and script line.
2. Decide whether the bug is in client code, server code, or replication.
3. Reproduce in the smallest Studio test that still shows the bug.
4. Use `Server & Clients` when another client or the server may be involved.
5. Check Output and Developer Console with the right side selected.
6. Use Script Analysis for static errors and Script Profiler for CPU-heavy code paths.
7. Inspect remote payloads, object lifetime, and `WaitForChild` timing before rewriting logic.
8. Fix the root cause on the correct side, not the symptom.

## Output

- Start with the most likely cause.
- Then give the fastest repro and fix path.
- When useful, include a tiny repro script or one-step diagnostic.
- State whether the fix belongs on the server, client, or both.
- Mention the exact Studio tool or test mode the user should use next.
