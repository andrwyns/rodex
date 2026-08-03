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

## Workflow

1. Identify the user action the UI supports.
2. Decide the most important content for small screens first.
3. Use anchor points and scale-based sizing before relying on pixel-only layouts.
4. Add size and text constraints where the UI must not collapse.
5. Check the flow on mobile, tablet, controller, and desktop.
6. Keep any data or actions behind the correct trust boundary.

## Output

- Explain the layout in beginner-friendly language.
- Call out safe-area and device-size choices.
- Mention any input differences across touch, mouse, and controller.
- Provide copy-paste UI patterns when helpful.
