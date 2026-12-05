# Studio Capability and Evidence Contract

Read before executing live Studio edits, capture, or playtests. A skill gives
guidance; it does not install a connection or confer additional permissions.

For a moving effect, use playtest video when still frames cannot show the issue. Discover the capture tool name and arguments on the connected bridge. When available, `save_place` saves the open place to its existing file or to a cloud place version. Publishing and audience access are separate operations. [Studio MCP tools](https://create.roblox.com/docs/studio/mcp)

## Preflight

1. Discover tools exposed by the current harness. Read their actual schemas
   and descriptions. Identify connected Studio instance/place, edit/play mode,
   execution side, and available inspection, edit, input, capture, and test tools.
2. If multiple places are connected, resolve the target using project/request
   context. Ask only when the target cannot be identified safely.
3. Match operations to actual capabilities. Names such as `run_code`,
   `execute_luau`, or `screen_capture` are provider-specific examples, not
   guaranteed tool names. Do not assume navigation or multi-client control.
4. Verify uncertain engine APIs against `rodex-research` and current
   [official Studio MCP documentation](https://create.roblox.com/docs/studio/mcp).
   Do not enable HTTP requests, install plugins, or publish a place merely
   because an upstream setup guide assumes those steps.
5. If a capability is absent, supply exact project-specific Studio/file steps
   and identify checks that remain unrun. Continue useful inspected work.

The built-in provider's current docs use an explicit Studio identity and a
data-model selector for Luau execution. Read the exposed schema rather than
copying argument names into a different provider. Match each operation to its
actual Edit, Server or Client model. StudioTestService launch is plugin-context
work; active test operations have server/client restrictions. Device simulation
has mode/security requirements. `CreateVirtualInput` may return nil and reserved
core UI may remain inaccessible; use a supported alternative and record coverage.
See the [current platform map](../../rodex-research/references/current-platform.md)
for dated API sources and status notes. Pausing physics/animations does not stop
all scripts or Heartbeat, so a paused frame is not a fully frozen test.

## Scoped Edits

Reconcile the current session with source exports and the latest handoff first.
A source mirror or saved place can be older than later authorized live edits;
previous matches and passing checks apply only to the revision they inspected.
When they diverge, read current state and preserve it before proposing restoration.

Capture relevant existing values before changing them. Edit only the requested
objects/scripts with bounded batches, stable IDs, and an explicit expected
result. Inspect each result and read relevant Output/Script Analysis evidence.
After a timeout or partial failure, inspect which edits landed; reconcile
before retrying. Restore temporary test/capture settings when the operation
ends. Never delete a map or shared lighting stack to simplify an unrelated edit.

## MCP field notes

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen with the built-in Studio MCP bridge in single-client Edit and Play on one place, 2026-12-01 to 2026-12-04, not checked against tool documentation.

| Task | What worked or failed |
| --- | --- |
| Click a 3D part | The mouse tool targets GUI objects by path, not parts. Lock the camera every `RenderStepped` (a script-set Scriptable camera resets after each command), project the part with `Camera:WorldToViewportPoint`, confirm `Mouse.Target`, then click those coordinates. (Field note) |
| Device simulator | `StudioDeviceSimulatorService` methods are plugin-security; the service can be driven from a plugin or an external tool through the MCP server, and its state-changing methods error in PlayServer but work in Edit and Play Client. (Docs) Device IDs from `GetDevicesAsync()` are snake_case. Set the device before the orientation, from Edit, before Play; reset with `StopSimulationAsync()`. A `LandscapeSensor` game forces phones back to landscape: set the client's `PlayerGui.ScreenOrientation` to inspect portrait. Keyboard input during emulation hides touch controls. On one landscape phone preset, simulated taps landed about 47 px left of the requested x in two sessions; measure the offset on each preset before reuse. (Field note) |
| Input timing | Keyboard input in Play arrived more than a second late. Wait on logged state from a background poller instead of fixed sleeps. (Field note) |
| Client-view capture | In Play, `screen_capture` did not show the client camera and took about 1 s, too slow for a 0.05–0.1 s contact frame. `video_capture` records about 15 fps, can stop early and skipped parts parented to `Workspace.CurrentCamera`; move client effects to a Workspace folder while recording. Add an on-screen marker that changes color at the action to find frames. Reset move cooldowns before each take, or the move silently does nothing. (Field note) |
| Contact-frame still | At contact time, clone each visible BasePart into an anchored temporary folder at its current CFrame, set `LocalTransparencyModifier = 1` on the live parts, take the screenshot, then restore both. Particles, trails and lights are not captured. Orient copies with `PrimaryPart.CFrame`, since a model pivot can be rotated relative to its root. (Field note) |
| Edit captures | `screen_capture` in Edit did not render a SurfaceGui image grid on a part; the same images as Decals did. (Field note) |
| Large sources | `HttpService` from `execute_luau` could not reach localhost ("not in the Assistant HTTP allowlist"); whether this is documented is unknown. Send a large source as `multi_edit` content (empty `old_string` on a new ModuleScript) and return exports as tool output. (Field note) |
| Batched edits | `multi_edit` is atomic: a batch whose `replace_all` edit failed with "Edit N old_string not found" applied nothing. The same change as explicit unique edits worked. Re-inspect before retrying. (Field note) |
| Multiple clients | The MCP bridge has no two-client Play. Use Studio's Test tab (`Server & Clients`) for replication checks and record that coverage separately. (Field note) |

A result record names: build or commit, place version if known, test mode, server and client count, device, scenario, expected outcome, observed outcome and remaining gaps. Keep static checks, simulated play, published play, save confirmation and public release as separate results.

Sources: [StudioDeviceSimulatorService](https://create.roblox.com/docs/reference/engine/classes/StudioDeviceSimulatorService), [Studio MCP](https://create.roblox.com/docs/studio/mcp), `memory_workspace/wiki/roblox/91-shared-references/reference/studio-workflow-testing.md`.

## Evidence

Record place/build identity, run time, execution side, test mode, input path,
observed result, and evidence source. A screenshot supports visible state;
static inspection supports structure; neither proves gameplay completion or
multiplayer correctness. Refresh observations after actions. Earlier evidence
does not establish behavior after relevant edits.

Stop at the requested acceptance criteria or a concrete blocker. Publishing,
asset uploads, external messaging, tool installation, and additional build
cycles require scope authorization; use existing authorization when present.
