# Roblox Debugger

## Topic scope

Do not use for proactive profiling or maintainability review without an observed failure.

Use this topic to find the cause of Roblox bugs.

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

### Errors that return after a fix

Start a fresh Play run and mark its start in each log stream you inspect.
Use a cursor, a timestamp or a run marker, then reproduce the action. Record
the new stack, execution side and full instance path. Earlier entries in
retained Output can look identical to a fresh error.

For a cloned Tool, identify the copy in the character or Backpack and trace
it to the template or grant code that created it. Check each source the game
uses, including StarterPack and stored grant templates where applicable. A matching
name can hide different script versions. Fix the owning source, start a
fresh character and exercise each affected grant and equip path.

## Output

- Start with the most likely cause.
- Then give the fastest repro and fix path.
- When useful, include a tiny repro script or one-step diagnostic.
- State whether the fix belongs on the server, client, or both.
- Mention the exact Studio tool or test mode the user should use next.

## When equipment changes after respawn

Use the normal route to equip one item, reset, then equip another. Compare the server's owned copy and selected slot with the character and the appearance seen by the owner and an observer. Capture which character each delayed callback received. If the server slot is already wrong, follow the equip or profile writer. If the slot is correct but the replacement character shows the old appearance, compare character setup and renderer completion in time order.

Rerun with the old callback completing last and with an ordinary equip on the same character. Record the earliest observation that diverged and the one that now passes. A silent Output window alone cannot establish either result.
