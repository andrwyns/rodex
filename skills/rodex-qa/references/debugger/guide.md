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

### Studio debugger and stale state

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen in single-client Studio sessions on one place, 2026-12; (Unverified) not reproduced in a controlled test.

- A breakpoint pauses on a line; a conditional breakpoint pauses only when its expression is true; a logpoint writes values to Output without pausing. Use the Watch and Call Stack views to see how state reached the failure. Prefer a logpoint for timing bugs that a pause would hide. (Docs)
- `LogService:GetLogHistory()` in Play still returns entries from earlier Play sessions. Filter by timestamp, for example newer than `os.time() - workspace.DistributedGameTime` minus a small margin, before blaming the current run. (Field note)
- In the Edit command context, `require` returns the cached module after you edit its source. Require a fresh `:Clone()` of the ModuleScript to test the new code. (Field note)
- Sounds with inaccessible asset IDs inside ServerStorage models still raised load errors at Play start. Assets outside Workspace still load; remove the bad asset at its source. (Field note)
- A tool can exist in StarterPack, ReplicatedStorage and Lighting at once. Search by name and fix every copy. (Field note)

### Latency baseline

Studio's Network Simulator (beta) adds separate inbound and outbound latency, jitter and packet loss on top of the real connection. For a zero-added-delay baseline, set all six values to zero and apply them; the Ideal Fiber preset still adds 8 ms each way. Ping is round trip: 10 ms inbound plus 10 ms outbound adds about 20 ms. (Docs)

1. Record the baseline settings, place build, device, frame rate and physics ownership.
2. Log attacker, defender and server events under a shared action ID. Raw timestamps from different machines cannot simply be subtracted; use an agreed clock mapping. (Unverified)
3. Repeat with separate inbound and outbound delay, then jitter and loss. Treat a preset name as a test setting, not as a player's network.
4. Compare outcomes, not only responsiveness: hit, block, escape, trade, late confirmation, duplicate effects. Test attacker, defender and a bystander, since latency is asymmetric. (Unverified)
5. Include forged positions, non-finite values, replayed requests and legitimate high-latency cases, to catch false rejections. (Unverified)

Sources: [Debugging](https://create.roblox.com/docs/studio/debugging), [Network Simulator](https://create.roblox.com/docs/studio/network-simulator), `memory_workspace/wiki/roblox/91-shared-references/reference/studio-workflow-testing.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/combat-networking-study.md`. MCP capture and input limits are in the [Studio capability contract](../../../rodex/references/studio-capabilities.md#mcp-field-notes).

## Output

- Start with the most likely cause.
- Then give the fastest repro and fix path.
- When useful, include a tiny repro script or one-step diagnostic.
- State whether the fix belongs on the server, client, or both.
- Mention the exact Studio tool or test mode the user should use next.

## When equipment changes after respawn

Use the normal route to equip one item, reset, then equip another. Compare the server's owned copy and selected slot with the character and the appearance seen by the owner and an observer. Capture which character each delayed callback received. If the server slot is already wrong, follow the equip or profile writer. If the slot is correct but the replacement character shows the old appearance, compare character setup and renderer completion in time order.

Rerun with the old callback completing last and with an ordinary equip on the same character. Record the earliest observation that diverged and the one that now passes. A silent Output window alone cannot establish either result.
