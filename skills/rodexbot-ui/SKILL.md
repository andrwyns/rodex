---
name: rodexbot-ui
description: Use when designing or debugging Roblox HUDs, menus, inventories, shops, modals, responsive ScreenGui layouts, touch or gamepad flows, or reproducing supplied simulator UI references.
---

# Rodexbot UI

Design for player decisions and supported devices. Separate reference
observations from implementation inference. Match supplied UI faithfully when
requested; use original assets when adapting another experience's patterns.

## References

- [Supplied simulator UI: rewards, trade and item shop](references/simulator-ui/guide.md).
  Use for this basic, playful style; load the relevant screen's exact property
  record and catalog for faithful reproduction, including hidden states.
- [UI foundations and tween example](references/ui/guide.md).
- [Inventory, modal and responsive implementation recipes](references/interface-patterns.md).
- [Eight experience references and evidence intake](references/ui-reference-library.md).
- [Current UI/input/status evidence](../rodexbot-research/references/current-platform.md), applicable sections only.

## Workflow

1. Inspect the existing UI hierarchy, state owner, input bindings, target
   devices and task. Identify the player's next action and information priority.
2. For reference-driven work, record source, observed screen/state, date and
   confidence. A thumbnail or designer mockup is not evidence of live game UI.
   A game appearing in a dated chart does not establish a permanent rank or
   reveal its UI code. For supplied Studio references, preserve duplicate-name
   nodes, typed properties, asset mappings and observed/scripted state separately.
   Distinguish faithful reproduction from deliberate style adaptation.
3. Define screen states, transitions, loading/empty/error states, modal stack,
   Back behavior and focus restoration before adding decoration.
4. Use scale for relative placement plus deliberate offsets/constraints for
   padding, readable text and touch targets. Choose safe insets explicitly;
   protect Roblox controls and reflow for narrow screens and translated text.
5. Use stable item IDs and a view model for inventory/search/sort. For large
   collections, choose pagination or measured virtualization/pooling; preserve
   scroll and selection, including gamepad focus on recycled cells.
6. Keep client display state separate from authority. Equip/purchase actions
   send validated requests; show pending/confirmed/denied states and recover
   from timeouts. Local button feedback does not prove entitlement or saving.
7. Bind semantic actions for keyboard/touch/gamepad. `GuiButton.Activated`
   supports interface activation; manage selection and switching input modes.
   Cancel conflicting tweens and clean up subscriptions with the screen owner.
8. Test phone/tablet, desktop and controller paths, portrait/landscape, long
   text, empty/full inventory, spam activation, reopen/respawn and slow replies.
   Measure representative list cost and verify preferences/accessibility.

## Boundaries

Art owns world VFX/audio/animation/camera. Engineering owns server gameplay,
purchase grants and persistence. QA owns root-cause diagnosis and measured
performance. Research verifies current APIs, beta availability and source claims.
Do not extract another game's protected assets or present inferred code as its implementation.

## Output

Observed reference and uncertainty → hierarchy/state/input contract → exact
placement and smallest implementation → device/authority/lifecycle checks run
→ remaining coverage. Explain layout and behavior choices in plain language.
