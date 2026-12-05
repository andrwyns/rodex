# Roblox interface implementation recipes

These are original implementation plans, not extracted game code. Check the
current API and test the actual supported devices before shipping.

## HUD and responsive layout

Choose one primary objective, persistent currencies/status, contextual actions
and secondary navigation. Reserve mobile movement/jump zones. Put infrequent
tasks in panels rather than filling gameplay with buttons. Use anchored regions,
intentional pixel padding, constraints and a narrow-screen reflow policy.

Labels: (Measured) Studio measurement, (Docs) Creator Docs, (Field note) seen in one project, (Unverified) research or a starting value to tune.

Separate decorative full-bleed layers from safe interactive content. Choose
`ScreenGui.ScreenInsets` from current requirements and check topbar/notches; `DeviceSafeInsets` clears notches and cutouts but adds no inset for the Roblox top bar, so interactive controls stay in `CoreUISafeInsets` (Docs).
`IgnoreGuiInset` alone is not a full device-layout strategy. Layout structures
own their child positions, so animate a wrapper or `UIScale` rather than fighting
`UIGridLayout`/`UIListLayout`. See [position and size](https://create.roblox.com/docs/ui/position-and-size)
and [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui).

Scale is a fraction of the parent's size on the same axis and Offset adds pixels; both apply together (Docs). In a 1000×600 parent, Size `{0.5,0},{0.5,0}` gives 500×300, not a square; add `UIAspectRatioConstraint` when the shape matters. Position `{0.5,0},{0.5,0}` with AnchorPoint `(0.5,0.5)` centres the object but does not make it fit. A top-right dock uses AnchorPoint `(1,0)` and Position `{1,-m},{0,m}`: scale places it, offset keeps a fixed margin `m`. Inside a nested Frame the fractions refer to that Frame. Layouts and constraints can override the result, so check final bounds.

Pick layouts from available space and the input in use, not a device label. `GuiService.ViewportDisplaySize` reports Small (most phones and tablets), Medium (laptops and monitors) or Large (TVs) and can change during play; listen for the change and reflow (Docs). `UserInputService.PreferredInput` tracks the primary input and changes when a gamepad or keyboard is used; `TouchEnabled` only reports touch capability (Docs). Reduce columns, stack panels or move secondary actions into a menu before text or touch targets become too small; uniform `UIScale` shrinkage does not fix density.

When widening a screen root while preserving a core-safe HUD, compare all four
edges of the root and content rectangles. `GuiService:GetInsetArea(insets)` returns each inset's usable `Rect` relative to the core-safe area, so the four differences need no hard-coded pixels (Docs). Apply the differences once at the
content container. Size HUD slots against the resulting content area and
convert projected world markers to that container's coordinates. After a
resize or inset change, check a HUD control's absolute bounds, the marker's
alignment with its world target, and the coverage of the full-screen fade.

For a camera-dependent overlay, hold the avatar and objective step fixed and
turn the camera toward and away from the object that triggers the overlay.
Check the objective card, navigation cue and modal separately. A projected cue
can leave the viewport while the objective and its route should remain active.

Touch layout field notes:

- The default touch controls hide `TouchGui.JumpButton` while `Humanoid.JumpPower` is 0. A button cluster positioned from the jump button disappeared for about a second during moves that zeroed jumping. Cache the last visible jump-button rectangle and keep using it while `TouchGui` is enabled (Field note, single-client Studio Play, 2026-12-02).
- On portrait phones a top-right list can run into the game's own top-left HUD. Start the list below any HUD element whose right edge reaches the list's column (Field note, 2026-12-02).

Sources: [on-screen containers](https://create.roblox.com/docs/ui/on-screen-containers), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [adaptive design](https://create.roblox.com/docs/production/publishing/adaptive-design), `memory_workspace/wiki/roblox/91-shared-references/reference/responsive-ui-input-accessibility.md`, `memory_workspace/wiki/roblox/11-ui-and-ux/research/2026-10-22-cross-device-ui/README.md`.

## Large inventory: stable model, bounded view

Keep authoritative item IDs/data separate from displayed cells. Store selected
ID, filter/sort settings, pending request and scroll position outside the cells.
Sort deterministically, using stable IDs as tie breakers. First measure a normal
grid; use pages or a virtual grid when creation/layout/image work is costly.

For a virtual grid, compute columns from usable viewport width and minimum cell
width. Compute total rows/canvas height from the filtered item count. Derive the
visible row interval from scroll offset and viewport height, plus small overscan.
Pool only enough cells for that interval. Rebind cells by ID, remove old event
connections and guard asynchronous thumbnails/results against recycled IDs.
Position pooled cells at their absolute logical row/column offsets and set the
full `CanvasSize` explicitly (or use equivalent spacer rows). A grid layout over
only pooled children collapses the logical rows; `AutomaticCanvasSize` based
only on that pool loses the full scroll range. A normal/paged grid can instead
use `UIGridLayout` and an appropriate automatic canvas policy.

Controller selection needs an explicit policy: keep the selected item visible,
scroll to its row on movement, and assign `GuiService.SelectedObject` only after
the destination cell exists. When filtering removes it, choose a visible
fallback. A recycled cell's instance identity is not the selected item identity.
Pagination is a simpler valid alternative if virtualization makes focus fragile.
Use [scrolling frames](https://create.roblox.com/docs/ui/scrolling-frames),
[UIGridLayout](https://create.roblox.com/docs/reference/engine/classes/UIGridLayout)
and [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService).

## Modal, Back and focus

Use one modal manager with a stack of screen states. Store the opener/focus
target, close behavior and dirty-state rules. Opening a modal selects a useful
first control; Back closes the highest permitted modal; closing restores a valid
visible opener or fallback. Coordinate gameplay action contexts so a click or
controller press cannot accidentally trigger both a modal and gameplay.

Provide an obvious touch close control, scroll long content and prevent the
primary action from falling below a short viewport. Test reopening, nested
confirmations, destroyed opener, respawn and switching devices mid-modal.
`GuiButton.Modal` concerns mouse locking; it is not a complete focus, navigation
or input-stack manager.

## Server-backed action state

Model `idle → pending → confirmed/denied/timed-out`. Generate or reuse the
project's request correlation ID and associate replies with the current screen
generation and item ID. A reopened screen cannot accept a stale reply as its
own success. A timeout leaves the outcome unknown: reconcile authoritative state
before retrying a mutation. The server validates ownership, state and frequency before mutation.
For purchases, prompt closure is presentation evidence; durable documented
server fulfillment establishes the grant. Do not optimistically grant inventory.

## Localization and accessibility

Use localization keys, fit translated text and test longer labels without
shrinking everything into unreadable text. Use text/icon/shape cues alongside
color, visible focus and clear disabled/pending states. Respect available player
text-size, transparency and reduced-motion preferences. Recheck preference APIs
and provide project fallbacks when unsupported. See
[accessibility](https://create.roblox.com/docs/production/publishing/accessibility) and
[localization](https://create.roblox.com/docs/production/localization).

Read the player's settings from `GuiService` and react to `GetPropertyChangedSignal` while a screen is open:

- `PreferredTransparency` runs from 0 to 1 (default 1). Multiply each panel's authored `BackgroundTransparency` by it so backgrounds turn opaque as it approaches 0 (Docs).
- `PreferredTextSize` runs from Medium (default) to Largest. `TextScaled` text is not scaled by it, and `UITextSizeConstraint` bounds cap it. Use a fixed `TextSize` with `TextWrapped` and `AutomaticSize` so labels and their containers grow (Docs).
- `ReducedMotionEnabled` asks for reduced or removed motion. Set decorative tween time to 0 or skip the tween, and keep the state change itself visible (Docs).

With `AutomaticSize` on, `Size` is the minimum, so a scale-sized panel never shrinks below it. Set the growing axis to 0 and bound the other axis with the parent or a `UISizeConstraint` (Docs). `AutomaticCanvasSize` grows a `ScrollingFrame`'s canvas, not its visible frame (Docs). Test the largest text setting with the longest localized string; a panel that only fits by shrinking essential text has failed.

## Stale work and image pitfalls

- Give each screen a revision counter. Increment it on open and close, and check it inside delayed closes, tween callbacks and async replies before acting. Without it a callback from the previous opening can close or overwrite the reopened screen (Field note).
- A Decal's asset ID differs from the image ID that `ImageLabel.Image` needs. Store the image ID and confirm it renders (Field note).
- `ImageColor3` multiplies the texture, so a dark opaque image cannot be tinted to a bright colour. Author tintable icons in white or light grey (Field note).
- A cloned `ViewportFrame` lost its authored `Camera` child. Create the camera at runtime, parent it to the frame and set `CurrentCamera` after cloning (Field note).

Sources: [accessibility](https://create.roblox.com/docs/production/publishing/accessibility), [size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [ViewportFrame](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame), `memory_workspace/wiki/roblox/91-shared-references/reference/responsive-ui-input-accessibility.md`.

## Verification matrix

| Dimension | Cases |
| --- | --- |
| Layout | Narrow phone, tablet, desktop, portrait/landscape, safe zones, expanded text |
| Input | Touch, mouse/keyboard, controller, device switch, Back, focus restoration |
| Data | Empty, one item, large list, sorting/filtering while selected, deleted item |
| Authority | Spam, denied equip, delayed replies, failed load, pending purchase |
| Lifecycle | Close/reopen, respawn, stale reply, pooled-cell cleanup |
| Cost | Same-device open time, frame spikes, memory and image/layout workload |

A viewport screenshot supports layout observations. Actual input tests establish
navigation, and hardware profiling establishes device cost. Record each separately.

### Device acceptance matrix

A proposed QA plan; every row is unproven until run on the target game (Unverified).

| Scenario | Pass when |
| --- | --- |
| Smallest supported phone, both landscape rotations | HUD, buttons and close controls sit inside safe bounds and clear of the movement and jump controls |
| Portrait, if supported | Menus reflow, scroll fully and stay usable after rotating with a menu open |
| Tablet | Spacing and hierarchy stay readable; extra width is used on purpose |
| Narrow desktop window, wide monitor | Nothing clips; panels stop growing before they become unwieldy |
| TV or large display with controller | Readable at viewing distance; visible focus; every action, Back route and scroll region works |
| Touch device with gamepad or keyboard attached | Hints and navigation switch during play without losing the open menu's state |
| Largest text, longest translation, reduced motion, opaque backgrounds | No essential text lost and no action blocked; changing a preference mid-session applies |
| On-screen keyboard, scrolling, runtime popups | The focused field and its confirm control stay reachable |
| Modal open and close, respawn, rapid repeated activation | Focus returns sensibly; no duplicated UI; no gameplay action left held |

Run the first pass in Studio's Device Simulator and Controller Emulator, covering runtime-created UI as well as authored StarterGui. Touch reach, viewing-distance readability and device cost need physical hardware. Record the Studio build, viewport, orientation, input and pass or fail per flow.

Sources: [testing modes](https://create.roblox.com/docs/studio/testing-modes), [mobile input](https://create.roblox.com/docs/input/mobile), `memory_workspace/wiki/roblox/11-ui-and-ux/research/2026-10-22-cross-device-ui/README.md`.
