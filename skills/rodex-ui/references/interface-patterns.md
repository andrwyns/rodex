# Roblox interface implementation recipes

These are original implementation plans, not extracted game code. Check the
current API and test the actual supported devices before shipping.

Labels: (Measured) Studio measurement, (Docs) Creator Docs, (Field note) seen in one project, (Unverified) research or a starting value to tune.

## Quick decisions

Set these in Studio's Explorer, Properties and Style Editor. Scripts react to runtime state such as input changes, focus and motion; they do not build the tree.

| Need | Author in Studio | Details |
| --- | --- | --- |
| Keep a shape (icon, card, portrait) | Child `UIAspectRatioConstraint` | [Scale, Offset and constraints](#scale-offset-and-constraints) |
| Fill a phone but stop growing on monitors and TVs | Scale `Size` plus a child `UISizeConstraint` with `MaxSize` | [Scale, Offset and constraints](#scale-offset-and-constraints) |
| Grow with text or children | `AutomaticSize` on the growing axis, with that axis of `Size` at 0 | [Localization and accessibility](#localization-and-accessibility) |
| Share a row between tabs or buttons | `UIListLayout` with `HorizontalFlex` = `Fill`, or a `UIFlexItem` on the one stretchy child | [Flex and wrapping](#flex-and-wrapping) |
| Reflow when a container gets narrow | A `StyleQuery` with `MaxSize`, `MinSize` or `AspectRatioRange` | [Breakpoints](#breakpoints-from-measured-size) |
| Change text size, spacing or hints by display or input | Built-in selectors such as `@ViewportDisplaySizeLarge`, `@PreferredInputGamepad` and `@PreferredTextSizeLargest` | [Breakpoints](#breakpoints-from-measured-size) |
| Keep controls clear of the top bar and notches | `ScreenInsets` = `CoreUISafeInsets` (the default) | [Safe areas](#safe-areas-and-the-top-bar) |
| Full-bleed art behind the HUD | A separate ScreenGui whose only content is noninteractive background art, with `ScreenInsets` = `None` | [Safe areas](#safe-areas-and-the-top-bar) |
| Controller menu that keeps focus inside | Panel `SelectionGroup` on, `SelectionBehavior*` = `Stop` | [Gamepad focus](#gamepad-focus-and-input-hints) |
| Button prompts that follow the device | `InputActionLabel` (beta) or a hint image from `GetImageForKeyCode` | [Gamepad focus](#gamepad-focus-and-input-hints) |
| Readable text, opaque panels, less motion | Fixed `TextSize` with `TextWrapped` and `AutomaticSize`; react to `GuiService` preferences | [Localization and accessibility](#localization-and-accessibility) |

## HUD and responsive layout

Choose one primary objective, persistent currencies/status, contextual actions
and secondary navigation. Reserve mobile movement/jump zones. Put infrequent
tasks in panels rather than filling gameplay with buttons. Use anchored regions,
intentional pixel padding, constraints and a narrow-screen reflow policy.

Separate decorative full-bleed layers from safe interactive content.
Layout structures own their child positions, so animate a wrapper or `UIScale`
rather than fighting `UIGridLayout`/`UIListLayout`. See [position and size](https://create.roblox.com/docs/ui/position-and-size)
and [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui).

### Scale, Offset and constraints

Scale is a fraction of the parent's size on the same axis and Offset adds pixels; both apply together (Docs). In a 1000×600 parent, Size `{0.5,0},{0.5,0}` gives 500×300, not a square; add `UIAspectRatioConstraint` when the shape matters. Position `{0.5,0},{0.5,0}` with AnchorPoint `(0.5,0.5)` centres the object but does not make it fit. A top-right dock uses AnchorPoint `(1,0)` and Position `{1,-m},{0,m}`: scale places it, offset keeps a fixed margin `m`. Inside a nested Frame the fractions refer to that Frame. Layouts and constraints can override the result, so check final bounds.

| Element | Size | Add |
| --- | --- | --- |
| Screen-level panel | Scale on both axes | `UISizeConstraint` `MaxSize` so it stops growing on large displays; `MinSize` only if the smallest supported viewport still fits it |
| Square or fixed-ratio art | Scale on the axis that should drive it | `UIAspectRatioConstraint` (`AspectType` `ScaleWithParentSize` to fill the parent, `FitWithinMaxSize` to stay inside the object's own size) |
| Margins, padding, strokes, icon gaps | Offset | `UIPadding` on the container rather than per-child gaps |
| Text rows and cards that hold text | Scale width; height 0 or a minimum Offset | `AutomaticSize` = `Y` and `TextWrapped` |
| Dense HUD cluster | Offset inside an anchored Scale-positioned dock | A breakpoint that changes the cluster, not a global `UIScale` |

A `UISizeConstraint` or `UIAspectRatioConstraint` on a child of a list or grid layout overrides the layout and controls the object's size (Docs). Scale sizing alone renders very large on 4K TVs, which is why Creator Docs pair it with display-size adaptation (Docs).

### Flex and wrapping

`UIListLayout.Wraps` moves children to a new line when they overflow. With `FillDirection` Horizontal, `HorizontalFlex` distributes spare width: `Fill` resizes children to fill, while `SpaceAround`, `SpaceBetween` and `SpaceEvenly` keep their sizes and spread the gaps; `VerticalFlex` does the same vertically (Docs). `ItemLineAlignment` = `Stretch` makes uneven tiles fill their line. For one stretchy child (a slider between two labels, a search box beside fixed buttons), add a `UIFlexItem` to that child with `FlexMode` = `Fill`, `Grow`, `Shrink` or `Custom` (Docs). Flex costs a little more than a plain list, especially when resizing the layout or dynamically adding/removing flex items, and a grid suits items that must align on both axes (Docs).

### Breakpoints from measured size

Pick layouts from available space and the input in use, not a device label. `GuiService.ViewportDisplaySize` reports Small (most phones and tablets), Medium (laptops and monitors) or Large (TVs) and can change during play; listen for the change and reflow (Docs). `UserInputService.PreferredInput` tracks the primary input and changes when a gamepad or keyboard is used; `TouchEnabled` only reports touch capability (Docs). Reduce columns, stack panels or move secondary actions into a menu before text or touch targets become too small; uniform `UIScale` shrinkage does not fix density.

Author breakpoints in the Style Editor where the project uses UI styling. A `StyleQuery` condition evaluates the parent's `AbsoluteSize`: `MaxSize` is true below a size, `MinSize` at or above it, and `AspectRatioRange` tests width ÷ height; `PreferredInput`, `PreferredTextSize`, `ReducedMotionEnabled` and `ViewportDisplaySize` conditions match player state (Docs). Rules under `@QueryName` apply while that query is active. Built-in selectors (`@ViewportDisplaySizeSmall|Medium|Large`, `@PreferredInputGamepad|KeyboardAndMouse|Touch`, `@PreferredTextSizeMedium|Large|Larger|Largest`, `@ReducedMotionEnabledTrue|False`) need no `StyleQuery` instance (Docs). Only one StyleSheet applies to a tree, so extend the project's existing sheet. Without styling, a LocalScript can compare the container's `AbsoluteSize` on change and switch between authored layout variants; [`ScreenPlacement.breakpoint`](ui-logic-modules.md#toasts-tooltips-and-focus) adds hysteresis so a reflow that changes the width cannot flicker between them.

Name each breakpoint by the container width it needs, record it in the screen contract, and test one step either side of it. Use display class for spacing and text scale; use measured size for column counts and stacking.

### Safe areas and the top bar

Choose `ScreenInsets` per ScreenGui. `DeviceSafeInsets` clears notches and cutouts but adds no inset for the Roblox top bar, so interactive controls stay in `CoreUISafeInsets` (Docs). Use `ScreenInsets` = `None` only for a ScreenGui that contains noninteractive content like background images (Docs). `TopbarSafeInsets` is the free space inside the top bar row; its position and size is dynamic and is limited to the space available within the top bar area itself, and `GuiService.TopbarInset` reports that rectangle and should be watched for changes (Docs).

- Turning `IgnoreGuiInset` on while `ScreenInsets` is `CoreUISafeInsets` switches `ScreenInsets` to `DeviceSafeInsets` (Docs); set `ScreenInsets` directly and leave `IgnoreGuiInset` alone. `GetGuiInset()` only applies to ScreenGuis with `IgnoreGuiInset` off (Docs).
- `SafeAreaCompatibility` defaults to `FullscreenExtension`, which stretches fullscreen backgrounds into cutouts; Roblox recommends that you avoid fullscreen extensions for new work and use `ScreenInsets` instead (Docs). Set it to `None` on new ScreenGuis.
- `ClipToDeviceSafeArea` defaults to true, clipping descendants to the device safe area; it is ignored when `ScreenInsets` is `None` (Docs).
- In a ScreenGui, `AbsolutePosition` uses the core-safe coordinate system whose origin is located at the bottom-left corner of the Roblox top bar, the same coordinates as `InputObject.Position` (Docs). Hit tests and projected markers can compare these directly.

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

### Touch reach and targets

On phones the default controls occupy a portion of the bottom-left and bottom-right corners of the screen, so keep information and custom buttons out of those zones (Docs). Thumb reach differs by size: a button placed 40% below the screen's top edge is reachable on a phone but almost unreachable on a tablet (Docs). Place frequent actions relative to the jump button and show context actions only when they apply, for example through a proximity prompt.

- The engine enforces no minimum touch-target size. Roblox's UI design curriculum points to the WCAG recommendation of a touch zone at least 9×9 mm on mobile devices (Docs). Record a project minimum hit size at the smallest supported viewport and check every `GuiButton` against it; 44 × 44 px is a starting value to tune on a physical phone (Unverified). Enlarge the button's hit area rather than its art when the visual must stay small. Keep tooltips and popovers inside the core-safe area with [`ScreenPlacement`](ui-logic-modules.md#toasts-tooltips-and-focus).
- Separate destructive actions from frequent ones, and keep a close button reachable without leaving the thumb zone on phones.
- While the on-screen keyboard is up, keep the focused `TextBox` and its confirm control above it; `UserInputService.OnScreenKeyboardVisible`, `OnScreenKeyboardPosition` and `OnScreenKeyboardSize` describe it (Docs).

Touch layout field notes:

- The default touch controls hide `TouchGui.JumpButton` while `Humanoid.JumpPower` is 0. A button cluster positioned from the jump button disappeared for about a second during moves that zeroed jumping. Cache the last visible jump-button rectangle and keep using it while `TouchGui` is enabled (Field note, single-client Studio Play, 2026-12-02).
- On portrait phones a top-right list can run into the game's own top-left HUD. Start the list below any HUD element whose right edge reaches the list's column (Field note, 2026-12-02).

Sources: [on-screen containers](https://create.roblox.com/docs/ui/on-screen-containers), [position and size](https://create.roblox.com/docs/ui/position-and-size), [size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [list and flex layouts](https://create.roblox.com/docs/ui/list-flex-layouts), [Style Editor](https://create.roblox.com/docs/ui/styling/editor), [StyleQuery](https://create.roblox.com/docs/reference/engine/classes/StyleQuery), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [cross-platform](https://create.roblox.com/docs/projects/cross-platform), [adaptive design](https://create.roblox.com/docs/production/publishing/adaptive-design).

## Gamepad focus and input hints

Gamepad and TV-remote players move a selection highlight between selectable objects. Author the navigation graph in Properties:

| Property | Set it on | Behavior (Docs) |
| --- | --- | --- |
| `Selectable` | Every control a controller should reach; off for decorative frames and labels | Turning it off does not deselect an object that is already selected |
| `SelectionOrder` | The intended first control (lowest value) | Chooses where selection starts and what `GuiService:Select(parent)` picks; it does not affect directional moves |
| `NextSelectionUp/Down/Left/Right` | Irregular layouts where automatic direction picks the wrong neighbour | Empty means that direction does not change the selection; the move does not happen if the target is not `Selectable` |
| `SelectionGroup` | A panel or modal root | Off by default; when on, each `SelectionBehavior*` direction is `Escape` (prefer inside, may leave) or `Stop` (stay inside) |
| `SelectionImageObject` | A control or, for all controls, `PlayerGui` | Replaces the default highlight; size the image with Scale so it fits each control |

`GuiService:AddSelectionParent` and `AddSelectionTuple` are deprecated; use `SelectionGroup` with `Stop` for modal containment (Docs). `GuiService:Select(parent)` selects the visible, on-screen selectable descendant with the lowest `SelectionOrder`, and `SelectedObject` may reset to nil when its object goes off screen (Docs). `AutoSelectGuiEnabled` lets the Select button or Backslash start navigation; turn it off only when the game sets `SelectedObject` itself (Docs).

`GuiButton.Activated` fires for A/cross in UI navigation, and Roblox's common control schema uses B to cancel prompts and GUI selections, so map B to Back (Docs). `GuiButton.Selected` only changes legacy button styles and is unrelated to controller focus; `GuiState` reports Idle, Hover, Press and NonInteractable with no focused state (Docs). Show focus with `SelectionImageObject` or `SelectionGained`/`SelectionLost`, never with hover alone.

Make each focus target obvious from a sofa: a thick contrasting outline or scale change that reads on every background the control sits on. Keep a scroll region's selected row inside the visible area and give every screen one predictable first focus.

This ModuleScript under a menu panel moves focus into the menu when gamepad input takes over, clears it for touch and mouse, and restores the opener on close. The screen controller requires it and calls the returned function:

```lua
--!strict
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local menu = script.Parent :: GuiObject
local opener: GuiObject? = nil

local function usesFocus(): boolean
	local input = UserInputService.PreferredInput
	return input == Enum.PreferredInput.Gamepad or input == Enum.PreferredInput.MicroGamepad
end

local function focusInside(): boolean
	local selected = GuiService.SelectedObject
	return selected ~= nil and selected:IsDescendantOf(menu)
end

local function refreshFocus()
	if not menu.Visible then
		return
	end
	if usesFocus() and not focusInside() then
		GuiService:Select(menu)
	elseif not usesFocus() and focusInside() then
		GuiService.SelectedObject = nil
	end
end

local function setOpen(isOpen: boolean)
	if isOpen then
		opener = GuiService.SelectedObject
		menu.Visible = true
		refreshFocus()
		return
	end
	menu.Visible = false
	local target = opener
	opener = nil
	if usesFocus() and target and target:IsDescendantOf(game) and target.Visible then
		GuiService.SelectedObject = target
	end
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshFocus)

return setOpen
```

`PreferredInput` also reports `MicroGamepad`, a gamepad without a thumbstick such as a TV remote, when no standard gamepad is connected (Docs); the built-in style selectors list only Gamepad, KeyboardAndMouse and Touch, so cover `MicroGamepad` with a `StyleQuery` or script.

For hints, `InputActionLabel` shows the right key or glyph for an `InputAction` and updates on device switch or rebinding, but it is still a beta (Docs). Ship a fallback: an `InputBinding.DisplayImage`, `InputAction.PreferredBinding` to pick the binding for the current device, `UserInputService:GetImageForKeyCode` for gamepad glyphs (Xbox, PlayStation and Windows only) and `GetStringForKeyCode` for the key on the player's keyboard layout (Docs). While a menu is open, enable an `InputContext` with a higher `Priority` and `Sink` on so lower-priority gameplay bindings for the same inputs do not fire (Docs).

For panels whose controls are cloned or reflowed at runtime, [`FocusMap.apply`](ui-logic-modules.md#toasts-tooltips-and-focus) writes the `NextSelection*` links from measured positions and clears stale ones; [`InputHints.bind`](ui-logic-modules.md#toasts-tooltips-and-focus) shows the authored hint variant for the current input family.

Sources: [gamepad input](https://create.roblox.com/docs/input/gamepad), [input type detection](https://create.roblox.com/docs/input#input-type-detection), [Input Action System](https://create.roblox.com/docs/input/input-action-system), [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d), [GuiButton](https://create.roblox.com/docs/reference/engine/classes/GuiButton).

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
[`VirtualGrid`](ui-logic-modules.md#inventory-grid) implements this window math and a pooled binding.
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
[`PurchaseFlow`](ui-logic-modules.md#shop-purchase) tracks these states on the client, and
[`ToastQueue`](ui-logic-modules.md#toasts-tooltips-and-focus) bounds and merges the notifications that report them.

## Localization and accessibility

Use localization keys, fit translated text and test longer labels without
shrinking everything into unreadable text. Use text/icon/shape cues alongside
color, visible focus and clear disabled/pending states. Respect available player
text-size, transparency and reduced-motion preferences. See
[accessibility](https://create.roblox.com/docs/production/publishing/accessibility) and
[localization](https://create.roblox.com/docs/production/localization).

- Contrast: pick text and background colors with clear contrast against the brightest and darkest scene behind a translucent panel. Check states in a grayscale capture; a state readable only by hue fails.
- Fonts: avoid thin or heavily decorative faces for body text and numbers. Keep `MinTextSize` at 9 or above; Roblox calls smaller text difficult to read (Docs).

Read the player's settings from `GuiService` and react to `GetPropertyChangedSignal` while a screen is open:

- `PreferredTransparency` runs from 0 to 1 (default 1). Multiply each panel's authored `BackgroundTransparency` by it so backgrounds turn opaque as it approaches 0 (Docs).
- `PreferredTextSize` runs from Medium (default) to Largest. `TextScaled` text is not scaled by it, and `UITextSizeConstraint` bounds cap it. Use a fixed `TextSize` with `TextWrapped` and `AutomaticSize` so labels and their containers grow (Docs).
- `ReducedMotionEnabled` asks for reduced or removed motion. Set decorative tween time to 0 or skip the tween, and keep the state change itself visible (Docs).

With `AutomaticSize` on, `Size` is the minimum, so a scale-sized panel never shrinks below it. Set the growing axis to 0 and bound the other axis with the parent or a `UISizeConstraint` (Docs). `AutomaticCanvasSize` grows a `ScrollingFrame`'s canvas, not its visible frame (Docs). Test the largest text setting with the longest localized string; a panel that only fits by shrinking essential text has failed.

Translated text runs longer: Creator Docs note that Spanish is on average 30% longer than English and German longer still (Docs). In Studio, open **Test → Player Emulator**, turn on **Enable Test Profile**, then use **Locale** to view a language, **Pseudolocalize** to spot strings that bypass translation and **Elongate** to stretch translated text; these only affect text that goes through the translation system (Docs). Turn `AutoLocalize` off on names and other text that must not be translated (Docs). To size a container before text is shown, `TextService:GetTextBoundsAsync` yields, should be wrapped in `pcall`, and honors `PreferredTextSize` (Docs). A text object's read-only `TextFits` is false when its text is clipped or truncated (Docs), which makes overflow measurable.

## Stale work and image pitfalls

- Give each screen a revision counter. Increment it on open and close, and check it inside delayed closes, tween callbacks and async replies before acting. Without it a callback from the previous opening can close or overwrite the reopened screen (Field note).
- A Decal's asset ID differs from the image ID that `ImageLabel.Image` needs. Store the image ID and confirm it renders (Field note).
- `ImageColor3` multiplies the texture, so a dark opaque image cannot be tinted to a bright colour. Author tintable icons in white or light grey (Field note).
- A cloned `ViewportFrame` lost its authored `Camera` child. Create the camera at runtime, parent it to the frame and set `CurrentCamera` after cloning (Field note).

Sources: [accessibility](https://create.roblox.com/docs/production/publishing/accessibility), [size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [testing modes](https://create.roblox.com/docs/studio/testing-modes), [TextService](https://create.roblox.com/docs/reference/engine/classes/TextService), [ViewportFrame](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame).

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

A proposed QA plan; every row is unproven until run on the target game (Unverified). Run each class at rest after every open transition finishes. Studio covers layout and emulated input; the Hardware column marks what only a physical device can prove.

**Every class**

| Check | Pass when | Hardware |
| --- | --- | --- |
| Safe area | Every visible interactive control lies inside `GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)`, except controls deliberately placed in the top bar row | No |
| Text fit | Every essential label reports `TextFits` true at Largest text size with Elongate on; no text below 9 | No |
| Not color alone | Every state (locked, owned, selected, error) differs by text, icon or shape in a grayscale capture | No |
| Preferences | Changing transparency, text size or reduced motion mid-session updates the open screen; with reduced motion, open and close have no travel or scale | No |
| Lifecycle | Ten rapid open/close cycles, then respawn: one copy of each screen, no stale tween, focus valid | No |

**Phone and tablet (touch)**

| Check | Pass when | Hardware |
| --- | --- | --- |
| Reserved zones | No custom control overlaps the cached jump-button rectangle or the thumbstick corner, in both landscape rotations | Reach: yes |
| Target size | Every `GuiButton` meets the project minimum hit size at the smallest supported viewport | Comfort: yes |
| Thumb reach | Frequent actions sit near the jump button on phone and tablet; nothing frequent sits high on a tablet | Yes |
| Orientation | If portrait is supported, menus reflow and scroll fully after rotating with a menu open | No |
| On-screen keyboard | The focused `TextBox` and its confirm control stay above the keyboard | Yes |

**Desktop (mouse and keyboard)**

| Check | Pass when | Hardware |
| --- | --- | --- |
| Narrow window | At the smallest supported window, nothing clips and breakpoints switch cleanly | No |
| Wide monitor | Panels stop at `MaxSize`; line lengths stay readable | No |
| Keys | Every action has a key and its hint shows the key from `GetStringForKeyCode`; hover adds feedback but nothing depends on it | No |

**Console and TV (gamepad or remote)**

| Check | Pass when | Hardware |
| --- | --- | --- |
| Reachability | From first focus, the D-pad alone reaches every selectable control, and each modal traps focus | No |
| Focus never lost | While a menu is open under gamepad input, `SelectedObject` is never nil or outside the menu, including after filtering and closing a nested modal | No |
| Back | B closes the top modal and restores focus to its opener | No |
| Highlight | The selection highlight is visible on every background it crosses | Yes |
| Distance | Body text and glyphs read from the intended sofa distance under `@ViewportDisplaySizeLarge` rules | Yes |

**Mixed input**

| Check | Pass when | Hardware |
| --- | --- | --- |
| Device switch | Switching between touch, keyboard and gamepad mid-menu swaps hints and focus without closing or resetting the menu | Real pairing: yes |
| TV remote | With only a thumbstick-less remote, every menu action is reachable | Yes |

Run the first pass with Studio's Device Simulator toolbar, Controller Emulator and Player Emulator, covering runtime-created UI as well as authored StarterGui. Device Simulator is currently a Studio beta enabled under **File → Beta Features** (Docs). Record the Studio build, viewport, orientation, input and pass or fail per flow.

This client probe reports the measurable layout rows. Run it in Play from a temporary LocalScript or the Studio bridge, and keep it out of releases. It proves layout only; it does not replace input tests.

```lua
--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local MINIMUM_TARGET = 44
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local safe = GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
local findings: { string } = {}

local function shown(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return current ~= nil and current:IsA("ScreenGui") and current.Enabled
end

for _, object in playerGui:GetDescendants() do
	if not object:IsA("GuiObject") or not shown(object) then
		continue
	end
	local low = object.AbsolutePosition
	local high = low + object.AbsoluteSize
	local scrolled = object:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
	if object:IsA("GuiButton") and not scrolled then
		if low.X < safe.Min.X or low.Y < safe.Min.Y or high.X > safe.Max.X or high.Y > safe.Max.Y then
			table.insert(findings, `outside core safe area: {object:GetFullName()}`)
		end
		if object.AbsoluteSize.X < MINIMUM_TARGET or object.AbsoluteSize.Y < MINIMUM_TARGET then
			table.insert(findings, `below {MINIMUM_TARGET} px: {object:GetFullName()}`)
		end
	end
	if (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" and not object.TextFits then
		table.insert(findings, `text does not fit: {object:GetFullName()}`)
	end
end

print(if #findings == 0 then "layout probe passed" else table.concat(findings, "\n"))
```

Sources: [testing modes](https://create.roblox.com/docs/studio/testing-modes), [Device Simulator](https://create.roblox.com/docs/studio/device-simulator), [Controller Emulator](https://create.roblox.com/docs/studio/controller-emulator), [mobile input](https://create.roblox.com/docs/input/mobile).
