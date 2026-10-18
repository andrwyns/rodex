# What the replication toolkit has been checked against

Re-run with `python3 skills/rodexbot-ui/scripts/validate_toolkit.py`. The
latest results are in
[benchmark/results/ui-replication/validation.md](../../../../benchmark/results/ui-replication/validation.md).

## Checked

- **Layout.** All 300 GUI objects in the three Studio captures (rewards,
  trade, shop) were rebuilt. Each capture was turned into a StyleKit spec,
  built and laid out in the Lune harness, and every object landed within 1 px
  of the AbsolutePosition and AbsoluteSize Studio recorded. This is
  **in-sample**: the harness rules for wrapped lists, scrolling canvases and
  order ties were derived from these same captures. A new capture could still
  expose layout gaps.
- **Paint.** On the shop screenshots, the median colour error over pixels the
  preview fully owns is 1.6–2.5 delta E. About 2.3 is a just-noticeable
  difference. Those pixels are only 7–8% of the UI, because textures, icons
  and translucent areas cannot be scored without the original images and the
  scene behind the UI. The rewards and trade UIs are mostly images, so their
  paint scores say little.
- **Worked example.** `examples/item-shop.spec.json` is written with tokens,
  styles and recipes, not converted from the capture. All 41 of its elements
  that also appear in the capture match the captured rectangles within 1 px.
  The median delta E against the screenshot is 1.47.
- **Measurement.** `runs` found the shop panel's outer stroke as 4.0 px
  against 4.49 px captured, and its left edge exactly at the captured
  position.
- **Behaviour.**
  - StyleKit and layout: 13 Lune specs, 6 mutants all killed.
  - Python: 17 tests covering rendering rules, analysis, pieces, the atlas,
    the uploader (fake transport, no key exposure) and the capture rebuild.

## Not checked

- **Engine rendering:** no Studio session or `screen_capture` ran in this
  environment. Strokes, gradients and text were compared against the supplied
  screenshots through the offline renderer, which is an approximation.
- **Fonts:** previews use openly licensed stand-ins. Glyph widths, and so
  TextScaled sizes and text-stroke widths, differ from Roblox's fonts.
- **Uploads:** no real upload was attempted. No credentials were used, and
  the Roblox API host is unreachable from this environment. The request format
  follows the official guide, and it is tested with a fake transport.
- **The user's own `UI Reference` images:** they were on the user's computer
  and not available to this session. Nothing in this folder describes them.
  Run the [workflow](workflow.md) on them once they are in the repository or
  in a session on that machine.
