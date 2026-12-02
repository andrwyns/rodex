# Roblox interface implementation recipes

These are original implementation plans, not extracted game code. Check the
current API and test the actual supported devices before shipping.

## HUD and responsive layout

Choose one primary objective, persistent currencies/status, contextual actions
and secondary navigation. Reserve mobile movement/jump zones. Put infrequent
tasks in panels rather than filling gameplay with buttons. Use anchored regions,
intentional pixel padding, constraints and a narrow-screen reflow policy.

Separate decorative full-bleed layers from safe interactive content. Choose
`ScreenGui.ScreenInsets` from current requirements and check topbar/notches;
`IgnoreGuiInset` alone is not a full device-layout strategy. Layout structures
own their child positions, so animate a wrapper or `UIScale` rather than fighting
`UIGridLayout`/`UIListLayout`. See [position and size](https://create.roblox.com/docs/ui/position-and-size)
and [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui).

When widening a screen root while preserving a core-safe HUD, compare all four
edges of the root and content rectangles. Apply the differences once at the
content container. Size HUD slots against the resulting content area and
convert projected world markers to that container's coordinates. After a
resize or inset change, check a HUD control's absolute bounds, the marker's
alignment with its world target, and the coverage of the full-screen fade.

For a camera-dependent overlay, hold the avatar and objective step fixed and
turn the camera toward and away from the object that triggers the overlay.
Check the objective card, navigation cue and modal separately. A projected cue
can leave the viewport while the objective and its route should remain active.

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
