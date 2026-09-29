---
name: roblox-release
description: Use when testing Roblox launch readiness, QA, publishing, rollout, update communication, rollback, or cross-device release risk.
---

# Roblox Release

## Boundaries

Do not use for implementation, isolated debugging, or live event strategy outside ship readiness.

Use this skill for release readiness.

## Focus

- Final QA before publishing.
- Studio testing modes, including solo playtest, `Server & Clients`, and device emulation.
- Controller, network, and VR emulation when the game supports those inputs.
- Collaboration and cloud-save awareness for team workflows.
- UI, multiplayer, and cross-device regression checks.
- Performance, data safety, and remote safety before launch.
- Experiment readiness when the team wants to measure launch changes.
- Experience events and update announcements for release communication.
- Release checks that are specific enough to repeat after every update.

## Workflow

1. Confirm the exact release target: feature patch, full launch, or content update.
2. Run the game in Studio with the correct testing mode for the risk area.
3. Check client/server behavior, mobile UI, and multiplayer sync.
4. Verify save data, remote calls, and error handling.
5. Review performance on the baseline device and watch for obvious regressions.
6. Check controller, network, and VR behavior if the game supports them.
7. If the team is collaborating, confirm cloud-save and versioning expectations.
8. Decide whether the release should use an event, an update announcement, an experiment, or a config change.
9. Build a short release checklist the user can actually finish.
10. Note any rollout, event, or announcement step if the release depends on player communication.

## Evidence and Publication

Use `roblox-playtesting` to record structural checks separately from an actual
critical-path gameplay run. Tie results to the current place/build, modes,
clients, devices, and run time; re-run affected checks after changes. A valid
hierarchy, screenshot, or one-client test cannot establish multiplayer readiness.

Read the [Studio capability contract](../roblox-dev-toolkit/references/studio-capabilities.md)
before live operations. Release readiness does not itself authorize publishing,
asset uploads, or announcements. Apply existing user authorization to the exact
target and scope. Record the resulting place/version and live verification when
publication is requested; report unverified steps and blockers explicitly.

## Output

- Give a ship checklist in plain language.
- Call out blockers before publishing.
- Mention which Studio mode or test you want the user to run next.
- Keep the list short enough to use before a real release.
- Mention if the user should publish an event or update announcement alongside the patch.
