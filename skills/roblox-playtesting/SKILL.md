---
name: roblox-playtesting
description: Use when checking Roblox structural QA, manual gameplay, critical-path completion, encounter usability, progression reachability, or evidence-backed playtest reports.
---

# Roblox Playtesting

Separate structural correctness from what a player can actually complete.
Use fresh observations to test the requested route and report reproducible
failures with explicit coverage.

## Boundaries

Use `roblox-automation` to implement repeatable input/device/multi-client
control, `roblox-debugger` first for an isolated observed bug needing root-cause
diagnosis, and `roblox-release` for publication readiness. This skill plans and
executes scoped QA using available tools; it does not install a bridge or
authorize game changes/publication. A checklist request produces a test plan.

## Workflow

1. Identify place/build, player goal, initial/reset state, devices, client
   count, dependencies, and required acceptance states. Read the
   [test and report contract](references/test-contract.md) and
   [Studio capability contract](../roblox-dev-toolkit/references/studio-capabilities.md).
2. Check structure against the actual project contract: class, path, typed
   attributes/values, tags/handlers, initial state, geometry, and required
   assets. Verify both script → object and object → handler. Names or script
   length alone are insufficient.
3. Run the actual critical path with the player's controls: spawn → discover
   objective → interact → progress → complete. Check required feedback and
   denied interactions. A forced teleport or injected reward does not prove
   normal reachability or progression.
4. Observe fresh state after each dependent action. Wait for completion or
   timeout, associate the result with that action/run, and replan from current
   state. Stale telemetry and queued commands cannot establish success.
5. Set a task-sized time/action budget and recovery limit. If movement stalls,
   capture position, goal, collision/interaction evidence, then try bounded
   alternatives. Missing observations yield `INCOMPLETE`, not invented bugs.
6. Cover reset/respawn, join/leave, relevant multiplayer ownership, streaming,
   device inputs, and representative load according to the feature's risk.
   Label each unrun dimension instead of extrapolating one-client results.
7. Report blockers with exact repro and evidence. Route fixes to the owning
   workflow and rerun the same path after relevant changes.

## Output

Return separate structural/gameplay verdicts, completion state, modes/devices
actually tested, action/evidence log, severity-ordered bugs with owners, and
remaining coverage. Never combine static inspection into an unrestricted
“all tests passed” or release-ready claim.

## Common Mistakes

- Passing QA because folders, tags, or RemoteEvents exist.
- Driving from stale state or replaying an interaction whose outcome is unknown.
- Spending the full session in one area without reporting missing route coverage.
- Treating an intended NPC death or failed objective as a defect without evidence.
