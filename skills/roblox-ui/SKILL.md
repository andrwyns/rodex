---
name: roblox-ui
description: Use when designing or debugging Roblox ScreenGui, HUDs, menus, forms, responsive layouts, safe areas, touch, mouse, or controller flows.
---

# Roblox UI

## Boundaries

Do not use for VFX, audio, or camera polish without interface layout, or for runtime debugging.

Use this skill for interface work.

## Focus

- Build UI in `ScreenGui` and keep it client-side.
- Use safe screen insets so buttons do not sit under the top bar or device cutouts.
- Use `UIScale`, `UISizeConstraint`, and `UIAspectRatioConstraint` to keep layouts readable across screen sizes.
- Keep text readable on small devices with explicit size limits.
- Design for touch, mouse, and controller, not desktop only.
- Keep UI state separate from server-owned game state.
- Use `TweenService` for short, purposeful transitions between known UI states.

## Workflow

1. Identify the user action the UI supports.
2. Decide the most important content for small screens first.
3. Use anchor points and scale-based sizing before relying on pixel-only layouts.
4. Add size and text constraints where the UI must not collapse.
5. Check the flow on mobile, tablet, controller, and desktop.
6. Keep any data or actions behind the correct trust boundary.

## Motion patterns

- Animate presentation state on the client. Do not tween server-owned position, health, rewards, inventory, or purchase state as proof of a gameplay result.
- Set `AnchorPoint` and scale-based `UDim2` targets before tweening `Position` or `Size`; do not fight a `UIListLayout` or `UIGridLayout` by tweening properties that the layout owns.
- Use `GuiButton.Activated` for click/tap activation. Treat hover as an optional mouse enhancement, never as the only feedback; preserve readable focus and activation feedback for touch and controller.
- Keep transitions interruptible. Cancel the previous tween before starting a replacement so rapid open/close or focus changes do not leave competing goals.
- Prefer `UIScale.Scale` for a small button press or focus pop. Use restrained `Sine`, `Quad`, or `Quint` easing for utility UI; reserve `Back`, `Bounce`, and `Elastic` for deliberate emphasis.

```lua
local TweenService = game:GetService("TweenService")

local panel = script.Parent
local activeTween
local openPosition = UDim2.fromScale(0.5, 0.5)
local closedPosition = UDim2.fromScale(0.5, 1.2)
local openInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local closeInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function movePanel(targetPosition, info)
	if activeTween then
		activeTween:Cancel()
	end

	activeTween = TweenService:Create(panel, info, {
		Position = targetPosition,
	})
	activeTween:Play()
	return activeTween
end

local function setOpen(isOpen)
	panel.Visible = true
	movePanel(isOpen and openPosition or closedPosition, isOpen and openInfo or closeInfo)
end
```

For a button press, tween a child `UIScale` between `1` and a small scale reduction, then restore it on `Activated` completion. Keep the effect brief, cancelable, and usable without a mouse pointer.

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

## Verification

- Test open, close, repeated activation, respawn, and missing UI references without leaving a stale tween or connection.
- Use Device Emulator for phone, tablet, desktop, console, portrait, landscape, touch, and controller focus checks.
- Confirm the layout remains usable when animation is interrupted, reduced, or skipped.
