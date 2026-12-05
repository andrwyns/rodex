# Roblox Release

## Topic scope

Do not use for implementation, isolated debugging, or live event strategy outside ship readiness.

Use this topic for release readiness.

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

Use `rodex-qa` to record structural checks separately from an actual
critical-path gameplay run. Tie results to the current place/build, modes,
clients, devices, and run time; re-run affected checks after changes. A valid
hierarchy, screenshot, or one-client test cannot establish multiplayer readiness.

Read the [Studio capability contract](../../../rodex/references/studio-capabilities.md)
before live operations. Release readiness does not itself authorize publishing,
asset uploads, or announcements. Apply existing user authorization to the exact
target and scope. Record the resulting place/version and live verification when
publication is requested; report unverified steps and blockers explicitly.

## Data-safe rollout

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen in a real project; (Unverified) proposed practice to confirm in Studio.

- A place rollback restores code and content only. Saved player data written by the bad release stays written, so a version revert cannot undo corruption. (Field note)
- Every change to the saved data shape ships with a schema version bump and a migration that the loader runs. Ship destructive data changes behind a flag. (Unverified)
- Never rename or delete a saved field in the release that stops using it. Keep reading the old field for at least one release, migrate it, and remove it in a later release. (Unverified)
- Gate risky systems with server-read flags so a broken feature can be turned off without a publish. Experience configs reach running servers only after the cached snapshot refreshes: connect `UpdateAvailable` to `snapshot:Refresh()`, and read them with `ConfigService:GetConfigAsync()` then `ConfigSnapshot:GetValue(key)`, on the server only. A missing key returns nil, so code the off state as the default. (Docs)
- The server waits 30 seconds for all BindToClose callbacks combined, then shuts down anyway. Release every profile in parallel and test with Studio's stop button and a server shutdown on a test place. (Docs) Give the whole save a deadline near 25 s (Unverified).
- Funnel and economy analytics events can only be sent from the server in published games, never from the client or Studio. Validate any client-reported step on the server before logging it. (Docs)

### Engineering release checklist

1. All specs pass; temporary test scripts and fixtures are removed.
2. A two-client `Server & Clients` run of the core loop, with added network latency.
3. Data: fresh player; returning player on the old schema (migration runs); failed load (player kicked, nothing saved); rejoin within seconds on another server (session lock waits).
4. Purchases: one receipt handler, a complete product map, test purchases on a test place.
5. Server Output clean of new errors and warnings; memory stable after ten rounds or equivalent loops.
6. Version note: what changed, data schema version, flags added, rollback plan.
7. Publish only with explicit authorization, then confirm in a live server that it runs the new build.

### Incident order

1. Turn the feature flag off. Investigate second.
2. If stored data may be corrupt, stop writes to the affected field (flag) before rolling back code. A rollback alone does not repair stored data.
3. Shut down old servers after a fix only when players will not lose progress, that is, when profiles save on shutdown.
4. Record cause, fix and prevention in the project's log.

Sources: [Experience configs](https://create.roblox.com/docs/production/configs), [DataModel shutdown](https://create.roblox.com/docs/reference/engine/classes/DataModel), [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events), [Economy events](https://create.roblox.com/docs/production/analytics/economy-events), `memory_workspace/wiki/roblox/91-shared-references/reference/deployment-live-service.md`. Engineering owns the saving module: see [the data guide](../../../rodex-engineering/references/datastore/guide.md).

## Output

- Give a ship checklist in plain language.
- Call out blockers before publishing.
- Mention which Studio mode or test you want the user to run next.
- Keep the list short enough to use before a real release.
- Mention if the user should publish an event or update announcement alongside the patch.
