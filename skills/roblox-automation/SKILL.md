---
name: roblox-automation
 description: Use when creating repeatable Roblox Studio tests, device emulation, multi-client simulation, scripted input, or UI test automation.
---

# Roblox Automation

## Boundaries

Do not use for manual QA checklists, one-off Studio setup, or performance optimization without automation.

Use this skill for Studio automation and repeatable testing.

## Focus

- Scripted device emulation with `StudioDeviceSimulatorService`.
- Programmatic multi-client testing with `StudioTestService`.
- Automated mouse, keyboard, and pointer input with `VirtualInput`.
- Repeating the same test across devices, orientations, and player counts.
- Catching regressions in UI, networking, and cross-device behavior.

## Workflow

1. Decide what should be automated: device setup, player count, or input flow.
2. Pick the right Studio-only service for the task.
3. Keep the test scenario small and deterministic.
4. Drive the game the same way every time so comparisons are useful.
5. Verify the same output or state after each run.
6. Record the failing case before changing the game code.
7. Re-run the automation after the fix to confirm the regression is gone.

## Output

- Say which Studio service fits the job.
- Show the simplest repeatable flow.
- Mention whether the test is about UI, multiplayer, or device behavior.
- Keep the automation script short and explicit.
