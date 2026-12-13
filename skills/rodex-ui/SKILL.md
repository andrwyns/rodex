---
name: rodex-ui
description: Use when designing, building or fixing Roblox 2D interfaces, including HUDs, menus, inventory and shop screens, modals, GUI layout in Studio, editable StarterGui hierarchies, responsive sizing, safe areas, touch, controller and keyboard navigation, or reproducing UI references.
---

# Rodex UI

Design for player decisions, genre identity and supported devices. Choose review,
implementation or requested reference matching. Build new GUI layouts by hand in Studio Edit
using Explorer and Properties. Generate a layout with scripts only when the user
explicitly requests it. Match supplied UI when requested and adapt another
experience's patterns with original assets.

## References

- [Measured HUD, modal and collection layouts](references/studio-layout-recipes.md) covers edge docks, list density, card construction and panel transitions.
- [UI in three gameplay recordings](references/gameplay-ui-study.md) pairs timestamped observations with original inventory, customization and contextual interaction exercises.
- [Interactive shop cards](references/shop-card-effects.md) includes a runnable specimen demo with hover, press, reveal and a recolorable item halo.

- [Replicate a reference UI](references/replication/workflow.md): use when the
  user supplies screenshots or mockups to rebuild. Measure them with
  `scripts/uitool.py`, apply the measurements in Studio, and compare the rendered result.
  A StyleKit spec can serve as an optional offline preview. Make image pieces only for textures and icons. Read
  [measurement](references/replication/measurement.md),
  [cookbook](references/replication/style-cookbook.md),
  [StyleKit](references/replication/stylekit.md),
  [image pieces](references/replication/image-pieces.md),
  [facts](references/replication/roblox-ui-facts.md) and
  [validation limits](references/replication/validation.md) as needed.
- [Interface and presentation production](references/production/interface-and-presentation.md):
  shared screen identity, state/owner contracts, previews, action feedback and critique.
- [Supplied simulator UI: rewards, trade and item shop](references/simulator-ui/guide.md):
  use when asked to match/adapt these references; load the relevant screen's
  property record and catalog, including hidden states. Its style is not a default.
- [Author a screen in Studio](references/ui/guide.md#author-a-screen-in-studio) covers the editable tree, templates and runtime bindings.
- [Tested UI logic modules](references/ui-logic-modules.md): currency formatting, virtual inventory grids, server-driven purchase states, toasts, on-screen popups, focus links and input hints, bound to Studio-authored screens.
- [Responsive layout, safe areas, touch reach, gamepad focus, input hints, accessibility and device acceptance](references/interface-patterns.md) starts with a quick-decision table of Studio properties; it also covers projected markers, inventory and modals.
- [Eight experience references and evidence intake](references/ui-reference-library.md).
- [Simulator HUD recipes](references/simulator-hud-recipes.md): rail layout, chunky buttons, currency stack, panels, rarity colours and HUD weight by genre, from trending-video teardowns.
- [Broader UI construction families](../../docs/research/workspace-findings.md#broader-ui-construction-findings):
  choose angular, native glossy or irregular art shells when those properties fit the brief.
- [Preview and portable UI ownership](references/production/workspace-patterns.md):
  use when editable Studio previews and runtime-generated content coexist.
- [Current UI/input/status evidence](../rodex-research/references/current-platform.md), applicable sections only.

## Workflow

1. Inspect hierarchy, state/content owners, inputs, cameras and target devices.
   Name the player's next action and information priority. Review-only work
   reports findings without changing UI, scripts or test state. Bind behavior to the authored controls in PlayerGui.
2. Record reference source, observed state/date and confidence. A thumbnail
   or mockup is not live UI evidence; dated popularity does not reveal code.
   Preserve supplied duplicate-name nodes, typed properties and asset mappings.
   Distinguish requested reproduction from deliberate adaptation.
3. Define states, transitions, loading/empty/error states, modal stack, Back,
   focus restoration and lifecycle. Carry purposeful type/shape/color/motion
   choices across the requested route while keeping primary decisions clear.
4. Reserve safe areas, core controls and persistent overlays. Use relative
   placement with deliberate padding/constraints; recompose narrow layouts and
   long text rather than shrinking everything. Fit probes must account for
   ancestor visibility/scale, transparency, clipping and each visible motion
   phase. Hidden entrance elements are not visible clipping failures.
5. Use stable item IDs/view models for lists. Choose pages or measured pooling/
   virtualization for costly collections; preserve scroll, selection and
   controller focus as cells are recycled.
6. Keep display state separate from authority. Equip/purchase actions send
   validated requests and show pending/confirmed/denied/unknown outcomes.
   Client labels, animation and prompt closure never prove grants or saving.
7. Bind semantic actions across supported inputs; provide activation and focus
   feedback without hover. Release held input on lost focus/owner. Cancel stale
   tweens/replies and clean up subscriptions and temporary preview state.
8. Inspect actual primary/secondary screens and transitions. Test relevant
   narrow/orientation/long-text, empty/full, spam, reopen/respawn and slow-reply
   cases; verify preferences, controls and same-device cost. Use the
   [device acceptance matrix](references/interface-patterns.md#device-acceptance-matrix). Viewport/fit probes
   prove layout only. Record actual input tests separately; a blocked automation
   key is a tool limitation, not a passing controller test.

## Boundaries

Art owns world VFX/audio/animation/camera. Engineering owns server gameplay,
purchase grants and persistence. QA owns root-cause diagnosis and measured
performance. Research verifies current APIs, beta availability and source claims.
Do not extract protected assets or present inferred code as another game's implementation.

## Output

Direction/reference and uncertainty → hierarchy/state/input/content contract →
changed placement → rendered views, actual input/authority/lifecycle checks →
remaining coverage. Explain choices in plain language.
