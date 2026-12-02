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

## Evidence

Record place/build identity, run time, execution side, test mode, input path,
observed result, and evidence source. A screenshot supports visible state;
static inspection supports structure; neither proves gameplay completion or
multiplayer correctness. Refresh observations after actions. Earlier evidence
does not establish behavior after relevant edits.

Stop at the requested acceptance criteria or a concrete blocker. Publishing,
asset uploads, external messaging, tool installation, and additional build
cycles require scope authorization; use existing authorization when present.
