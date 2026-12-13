# Roblox UI

## Topic scope

Do not use for VFX, audio, or camera polish without interface layout, or for runtime debugging.

Use this topic for interface work.

## Author a screen in Studio

1. In **Edit** mode, inspect the existing screens under `StarterGui`. Use Explorer's **Insert Object** and the Studio UI editor to create the ScreenGui and its visual children. With a Studio bridge, direct object creation and property edits in Edit mode are suitable. Use a Luau builder, command-bar construction script or runtime UI framework to generate the layout only if the user explicitly requests scripted construction.
2. For a shop, insert `ShopGui` → `ShopPanel`, then add an `Items` ScrollingFrame, an `ItemTemplate` card and a `Close` button. In Properties, set names, anchors, positions, sizes and colors. Add padding, list/grid layouts, constraints and strokes as editable children. The screen should be selectable and adjustable before Play starts.
3. Wire a LocalScript to the authored objects in the player's `PlayerGui`. Scripts handle opening, closing, actions, data and tweens. For variable-length lists, keep one styled card template hidden in Edit and clone it for visible rows at runtime. Keep the template outside the scrolling list or otherwise exclude it from layout. Choose `ResetOnSpawn` and reconnect the controller to each fresh copy if the screen resets.
4. For a screen shared as a Studio model, reopen the saved model and verify its hierarchy. When visual editing is unavailable, supply the Explorer hierarchy and a property list for manual construction and identify the remaining Studio check. An existing generated screen can be maintained in its current owner; converting it is a separate change.
5. Verify in **Edit → Play → Stop**. Inspect the source controls under `StarterGui`, open the shop and activate a control on the live copy, then confirm the editable source survives in Edit. Check reopening or respawning for duplicate screens and event handlers.

[Roblox on-screen UI containers](https://create.roblox.com/docs/ui/on-screen-containers) · [StarterGui lifecycle](https://create.roblox.com/docs/reference/engine/classes/StarterGui)

## Focus

- Build UI in `ScreenGui` and keep it client-side.
- Use safe screen insets so buttons do not sit under the top bar or device cutouts.
- Use Scale with `UISizeConstraint`, `UIAspectRatioConstraint` and `AutomaticSize`, and recompose narrow layouts at measured breakpoints. A uniform `UIScale` shrink does not fix density. See the [quick decisions](../interface-patterns.md#quick-decisions).
- Keep text readable with a fixed `TextSize`, `TextWrapped` and `AutomaticSize`. `TextScaled` ignores the player's text-size setting and can shrink text until it is unreadable.
- Design for touch, mouse, and controller, not desktop only.
- Keep UI state separate from server-owned game state.
- Use `TweenService` for short, purposeful transitions between known UI states, and respect reduced motion.

## Workflow

1. Identify the user action the UI supports.
2. Decide the most important content for small screens first.
3. Use anchor points and scale-based sizing before relying on pixel-only layouts.
4. Add size and text constraints where the UI must not collapse.
5. Check the flow against the [device acceptance matrix](../interface-patterns.md#device-acceptance-matrix).
6. Keep any data or actions behind the correct trust boundary.

## Motion patterns

Motion explains a state change; it never proves a gameplay result. Animate presentation on the client and keep server-owned position, health, rewards, inventory and purchase state out of tweens.

| Interaction | Starting duration | Easing | Notes |
| --- | --- | --- | --- |
| Hover, focus and press feedback | 60–120 ms | `Quad` Out | `UIScale` near 0.94 pressed and 1.04 focused, plus a non-motion cue |
| Panel or modal open | 180–280 ms | `Quint` or `Cubic` Out | Short travel from the authored resting position |
| Panel close | 120–200 ms | `Quad` In | Shorter than the open |
| Reward or alert emphasis | 300–600 ms | `Back` Out, once | Reserve `Back`, `Bounce` and `Elastic` for deliberate emphasis |
| Reduced motion on | 0, or a short fade | n/a | The state change stays visible |

The durations are starting values to tune against the game's pace (Unverified). `Quad` is the default `EasingStyle` (Docs).

- Author the resting `AnchorPoint`, `Position` and `Size` in Studio and tween to or from those values. Do not tween properties that a `UIListLayout` or `UIGridLayout` owns; tween a wrapper or a child `UIScale` instead.
- Use `GuiButton.Activated` for click, tap and gamepad A. Hover is an optional mouse enhancement; touch and controller players need press and focus feedback too.
- Keep transitions interruptible. A new tween on the same property cancels the old one (Docs), but delayed callbacks still need a revision check so an old close cannot hide a reopened panel.
- For hover and press styling without code, add `:Hover` and `:Press` state rules with a transition in the Style Editor (Docs). `GuiState` has no focused state, so pair it with `SelectionImageObject` for controllers.
- A `CanvasGroup` fades a whole panel through `GroupTransparency`, but it costs extra texture memory, renders blank above the client's memory cap and works best at a static size (Docs). Avoid it on panels that resize or move every frame, and on many small elements.
- With `GuiService.ReducedMotionEnabled` on, snap to the target or replace travel with a fade (Docs).

Panel open and close from the authored resting position, as a ModuleScript under the panel that the screen controller requires:

```lua
--!strict
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local panel = script.Parent :: GuiObject
local openPosition = panel.Position
local closedPosition = openPosition + UDim2.fromScale(0, 0.06)
local openInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local closeInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local activeTween: Tween? = nil
local revision = 0

local function setOpen(isOpen: boolean)
	revision += 1
	local current = revision
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
	if GuiService.ReducedMotionEnabled then
		panel.Position = openPosition
		panel.Visible = isOpen
		return
	end
	if not isOpen and not panel.Visible then
		panel.Position = openPosition
		return
	end
	if isOpen and not panel.Visible then
		panel.Position = closedPosition
	end
	panel.Visible = true
	local tween = TweenService:Create(panel, if isOpen then openInfo else closeInfo, {
		Position = if isOpen then openPosition else closedPosition,
	})
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if not isOpen and current == revision and state == Enum.PlaybackState.Completed then
			panel.Visible = false
			panel.Position = openPosition
		end
	end)
	activeTween = tween
	tween:Play()
end

return setOpen
```

Press and focus feedback for every button tagged `PressFeedback` that has an authored child `UIScale`. It follows `GuiState`, so a finger sliding off the button restores the resting scale without waiting for `Activated`:

```lua
--!strict
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local FEEDBACK = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function bind(instance: Instance)
	if not instance:IsA("GuiButton") then
		return
	end
	local button = instance
	local scale = button:FindFirstChildOfClass("UIScale")
	if not scale then
		return
	end
	local function refresh()
		local goal = 1
		if button.GuiState == Enum.GuiState.Press then
			goal = 0.94
		elseif button.GuiState == Enum.GuiState.Hover or GuiService.SelectedObject == button then
			goal = 1.04
		end
		if GuiService.ReducedMotionEnabled then
			scale.Scale = goal
		else
			TweenService:Create(scale, FEEDBACK, { Scale = goal }):Play()
		end
	end
	button:GetPropertyChangedSignal("GuiState"):Connect(refresh)
	button.SelectionGained:Connect(refresh)
	button.SelectionLost:Connect(refresh)
end

for _, instance in CollectionService:GetTagged("PressFeedback") do
	bind(instance)
end
CollectionService:GetInstanceAddedSignal("PressFeedback"):Connect(bind)
```

Pair the scale change with a color, stroke or icon change so the state still reads with reduced motion.

## Output

- Explain the layout in beginner-friendly language.
- Call out safe-area and device-size choices.
- Mention any input differences across touch, mouse, and controller.
- Provide copy-paste UI patterns when helpful.

## Docs to Check

- [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService) for creating, playing, pausing, cancelling, and replacing tweens.
- [TweenInfo](https://create.roblox.com/docs/reference/engine/datatypes/TweenInfo) for duration, easing, repeat, reverse, and delay settings.
- [EasingStyle](https://create.roblox.com/docs/reference/engine/enums/EasingStyle) for choosing motion character.
- [UI animation/tweens](https://create.roblox.com/docs/ui/animation) for `GuiObject` position/size patterns, anchor points, constraints, and text animation.
- [UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design) for hierarchy, attention, visual language, and consistency.
- [Style Editor](https://create.roblox.com/docs/ui/styling/editor) for state rules, transitions and style queries.
- [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility#reduced-motion) for reduced motion, text size and transparency preferences.

## Verification

- Test open, close, repeated activation, respawn, and missing UI references without leaving a stale tween or connection.
- Use the Device Simulator toolbar (a Studio beta) with Controller Emulator for phone, tablet, desktop, console, portrait, landscape, touch and controller focus checks. Use Player Emulator for locale, pseudolocalized and elongated text.
- Confirm the layout remains usable when animation is interrupted, reduced, or skipped.
