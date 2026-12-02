# Build, inspect, refine

## Purpose

Make the production process expose the quality of the actual game. Use a loop of specific intent, bounded implementation, observable output and scoped correction. A functioning first pass is a starting point when the request includes artistic finish.

Inputs are the project's brief, authoritative place/source version, ownership contracts, required views and supported devices. Outputs are integrated work, repeatable inspection methods, verified corrections and a clear handoff.

## Establish the Studio/tool context

Discover the available Studio tools and their schemas. Identify the target session/place, mode and server/client context before reads, edits or tests. Read source and instance structure using bounded queries; large responses can truncate or replace detailed values with summary placeholders.

Keep discovery separate from mutation. Read archived installers and QA scripts as evidence; do not run them merely because they exist. Their place IDs, paths, assumptions and destructive operations may belong to another build.

Use the smallest relevant capability: source read/edit, hierarchy/property query, scoped Luau probe, asset lookup, screenshot, preview or multiplayer test. Do not treat tool names from an old log as capabilities guaranteed to exist now.

## Construct a representative slice

Agree on IDs, units, timestamps, data types, asset keys and lifecycle with consumers. Implement one useful player route or action through its rules, presentation and feedback.

Read the installed source back after edits. Check the affected functions and their dependencies, especially inserted local callbacks, shared configuration and adapter fields. Compilation catches syntax; it cannot prove event timing, visible rendering or user experience.

Inspect the slice in the real camera/world and input context. Resolve failures in the layer responsible rather than rewriting unrelated systems. Complete the remaining authorized content after the pattern is credible.

## Choose an inspection tool by question

| Question | Useful bounded tool | What to observe |
| --- | --- | --- |
| Does the effect have the right silhouette? | Fixed-view effect gallery | Scale, contour, material, overlap and background contrast |
| Does the action read at contact? | Pose/effect preview at named times | Anticipation, activation, contact and recovery |
| Did a reference adaptation preserve detail? | Matched source/target view and typed asset comparison | Actual shape/texture plus relevant property differences |
| Do names and controls fit? | Screen/state preview across supported layouts | Visible labels, safe areas and reachable controls |
| Do both clients observe the same event? | Multi-client telemetry tied to an authoritative event | Event IDs, expected cues, timestamps and cleanup |
| Does reuse retain old settings? | Isolated lifecycle probe | Start, stop, seek, reuse, stale handle and baseline counts |
| Is motion convincing? | Continuous playback and player input | Rhythm, continuity, responsiveness and unwanted interruption |
| Does sound support the action? | Audible playthrough | Cue timing, levels, masking, spatial response and quiet intervals |

A gallery should be a comparison instrument, not decorative content. A useful recipe is:

1. Inventory the actual keys and metadata.
2. Choose explicit items, backgrounds, camera, scale, facing and elapsed times.
3. Instantiate only the objects owned by the helper.
4. Freeze or seek where supported, without changing live gameplay clocks.
5. Inspect the rendered output at the requested frames; compare under equivalent settings.
6. Record concrete findings, change the responsible source, and re-capture the same cases.
7. Destroy owned handles, objects and connections; restore temporary settings.

If the existing system cannot seek, prefer an isolated preview adapter or a deterministic authored pose. Do not add a broad custom engine solely to produce one screenshot.

## Treat time as part of the artifact

Specify which clock each layer uses. The shared server event establishes when gameplay begins; presentation can use normalized progress for an intro and action-local seconds for actual contacts. Keep those meanings explicit.

When an event arrives late, calculate elapsed time and show the current state. Avoid replaying completed anticipation, old bursts or expired scenes. Cancel delayed callbacks and owned effects on state changes, removal or superseding actions.

Verify camera/UI handoff to the real activity. An impressive intro that leaves the actor hidden, controls inaccessible or camera stuck is unfinished.

## Critique the rendered output

Inspect the important view/time, not an arbitrary frame. Record the subject, expected emphasis, competing elements and correction. Check both facing/view directions when they affect readability.

Correct proportion, pose, silhouette, layering, texture, camera framing, easing, timing or audio balance. Delete or reduce competing layers when needed. Keep important interaction information visible. Reinspect the affected states after refinement.

Static images establish composition at those frames. Continuous playback establishes pacing. Human input establishes feel. Runtime telemetry establishes the measured event behavior. Combine evidence where the task requires all four.

## Coordinate bounded work

Delegate only when authorized and when ownership is disjoint. Give each worker the shared brief, exact write paths, contracts, dependency inputs, acceptance cases and evidence requirements. One person owns shared integration, lighting, configuration and target state.

Parallel work can examine assets, write a separate UI module or build independent content. Dependent tasks wait for the contracts or outputs they require. Read every handoff and verify the combined result; separate workers passing their own checks cannot certify integration.

## Completion and handoff

Stop at the requested acceptance conditions, not at a preset number of iterations. Save the smallest useful evidence: relevant views, behavior reports, source/asset identities, fixed findings and unverified areas.

Remove temporary delivery helpers when appropriate and confirm the final installed sources. Record whether the place was saved/exported/published, rather than inferring it from file existence or an open dialog. Keep a recoverable baseline and clear next step for concrete blockers.

## Anime Bros examples

`v4-adaptation/qa-preview.luau` isolates animation/effect modules, freezes time and previews named entities at explicit elapsed times and facing. `qa-client.luau` records visual cues against execution timestamps and checks camera, titles, controls, actor handoff and cleanup. `runtime/VerifyVfxHandles.luau` exercises pooled reuse and stale handles with a baseline count.

`qa-first-run.json` records gameplay acceptance alongside missing presentation cues caused by a nil callback. Later records pass after correction. The lesson is to check the connected outcome, not accept a partial success. These historical scripts are examples to inspect and adapt, not commands to run unchanged. See [Version 4 review](../../../../docs/research/anime-bros/V4_AND_BINARY_REVIEW.md).
