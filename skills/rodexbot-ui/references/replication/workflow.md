# Replicating a reference UI in Roblox

Use this when a user supplies screenshots or mockups and wants that UI rebuilt
in Roblox: the same look, measured instead of guessed, built from native UI
objects wherever possible, with image pieces only where native objects cannot
produce the art.

The workflow follows the professional pattern reported on the DevForum: design
or reference first, a written style guide (tokens), a native rebuild in
Studio, then image pieces for textures and icons (see
[roblox-ui-facts.md](roblox-ui-facts.md#community-practice)). The tools make
each step measurable:

- `skills/rodexbot-ui/scripts/uitool.py`: measure images, preview specs,
  compare against the reference, make image pieces, upload them. It needs
  Python 3.10+, Pillow and numpy.
- [`StyleKit`](../../../../roblox/src/shared/StyleKit.luau) and the generated
  `StyleKitTypes` module: they build a UI from a JSON or Luau spec in Studio or
  at runtime, and serialize UI back to JSON. See [stylekit.md](stylekit.md).
- `roblox/tests/stylekit_build.luau`: builds a spec offline in the Lune
  harness. It needs Lune.

## 0. Set up and state the evidence

1. Put the reference images where you can read them. In a repository, use
   `skills/rodexbot-ui/references/<ui-name>/` or the game's own docs folder.
   If they are on the user's machine and you cannot read them, say so and stop
   the measuring steps. Never describe an image you have not seen.
2. Record each image's pixel size. Then find out the logical size: the
   ScreenGui's AbsoluteSize when the screenshot was taken. Ask the user, or
   capture it in Studio with `execute_luau`. Sizes and offsets only convert to
   Roblox values once you know this ratio. If nobody knows, measure everything
   as Scale fractions and say that Offset values are unknown.
3. Check what is connected. The Studio MCP server provides `execute_luau`,
   `screen_capture`, `inspect_instance` and `upload_image`. An Open Cloud API
   key (`ROBLOX_API_KEY`) with the assets API is needed for local image
   uploads. Neither is required for the offline steps.

## 1. Inventory every visible part

Fill in [measurement.md](measurement.md#inventory-sheet) for each screen and
state:

- **Layers:** list them back to front. Note every part that sits on top of
  another, such as a texture overlay, a shine strip, an icon or a badge.
- **Components:** panel, header, tabs, cards, buttons, pills, labels, icons,
  close button. Record each one's parent, so you know which container its
  Scale values are relative to.
- **States:** the reference shows some states, such as a selected tab, a
  disabled Buy button or an out-of-stock label. Infer the rest (hover,
  pressed, empty, loading) and mark them as inferred.
- **Native or image:** decide for each part with the table in
  [image-pieces.md](image-pieces.md#native-or-image). Rectangles, rounded
  shapes, outlines, gradients, shine strips, shadows and all text are native.
  Textures, illustrated icons, mascots and irregular silhouettes are images.

## 2. Measure

Use the reference image's pixel coordinates throughout.

```bash
T=skills/rodexbot-ui/scripts/uitool.py
python3 $T grid ref.png --out grid.png --logical 1058x789   # read positions as Scale | px | logical px
python3 $T zoom ref.png 380 210 90 50 --out zoom.png          # count pixels of strokes and corners
python3 $T runs ref.png 380,520 430,520 --px-per-logical 1.3686 --owner-min-side 642
python3 $T gradient ref.png 880,225 880,300 --tolerance 6     # ColorSequence keypoints
python3 $T palette ref.png --rect 393,219,660,640 --k 10      # dominant colours
python3 $T udim 398,219,651,642 --parent 0,0,1448,1080 --anchor 0.5,0.5 --px-per-logical 1.3686
```

- **Stroke thickness.** A ScaledSize border stroke is thickness ÷ the owner's
  smaller side. A ScaledSize text stroke is a fraction of font size. FixedSize
  strokes are logical pixels. `runs` reports both values for borders.
- **Corners.** A UICorner Scale value is the radius ÷ the owner's smaller side.
  0.5 makes a pill.
- **Gradients.** Sample along the gradient direction, avoiding texture
  overlays. A hard edge shows up as two keypoints at almost the same time.
- **Text.** Note the content, case, colour, outline rings (inner to outer),
  any gradient fill, the line's pixel height, alignment, and the nearest
  Roblox font family (see [roblox-ui-facts.md](roblox-ui-facts.md#fonts)).
- **Uncertainty.** JPEG noise, scaling and overlays add about ±1 px and a few
  delta E. Give a confidence for each measurement. Do not report a value more
  precisely than you measured it.

## 3. Write the style guide as tokens

Collapse the measurements into a small set of tokens: palette roles (ink,
panel, accent per tab, text), 3 to 5 stroke tiers, 2 or 3 corner radii, bevel
and shine gradients, fonts, and asset ids. Reuse them through StyleKit styles.
A consistent set of tokens is what makes a rebuild look designed instead of
traced. If the user has an existing capture, `uitool.py tokens capture.json`
lists the tokens it actually uses.

## 4. Build the spec

Write a StyleKit spec ([stylekit.md](stylekit.md)), starting from
[examples/item-shop.spec.json](examples/item-shop.spec.json):

- Use one centred root container per screen: AnchorPoint 0.5,0.5, Scale
  position and size, and a UIAspectRatioConstraint matching the reference
  panel. Size children in Scale relative to their parent, so the whole UI
  scales as one piece.
- Lay out tabs, lists and grids with UIListLayout or UIGridLayout. Add
  UIPadding where the reference has insets.
- Build the look with layers, back to front. Use several UIStroke objects with
  distinct ZIndex values, and ScaledSize sizing so outlines scale with the UI.
  Then add a UIGradient bevel, a texture pattern, a shine strip, and text with
  outline rings. The [cookbook](style-cookbook.md) gives exact values for each
  technique in the supplied simulator UI.
- Use a built-in font. Fonts cannot be uploaded, so pick the closest family.

## 5. Preview and compare offline (no Studio needed)

```bash
python3 $T preview my.spec.json --reference ref.png --out sheet.png --json metrics.json \
    --viewport 1058x789 --assets pieces/
```

The sheet shows three panels: the reference, the preview over the reference,
and a delta E heat map. Fix the regions in `worst_regions` first. A
`delta_e_median` under about 3 over scored pixels means the colours match
closely. Fonts are substitutes and images need local copies (`--assets`), so
judge text weight and textures in Studio.

## 6. Build in Studio and compare the real render

1. Put `StyleKit` and `StyleKitTypes` in ReplicatedStorage, either with Rojo
   or by pasting them as ModuleScripts.
2. Build with `execute_luau` (Edit datamodel), as shown in
   [stylekit.md](stylekit.md#building-in-studio). Report every warning it
   returns.
3. Run `screen_capture`, crop the capture to the UI, and compare it:
   `python3 $T diff studio.png ref.png --rect-a ... --rect-b ... --out diff.png`.
4. Optionally serialize the built UI with `StyleKit.serialize` and render or
   compare it with `uitool.py compare`. This uses the engine's own layout.

Without Studio access, give the user the spec and the build snippet. Say that
no engine render was checked.

## 7. Image pieces (only where needed)

Generate original pieces with `uitool.py pieces` (panels, pills, studs,
stripes, glow, rays, soft shadow), or use art the user supplies. Pack small
icons into an atlas, upload them, and reference them as `$asset.*` tokens.
Never upload a whole screen as one image, and never bake text that changes
into an image. See [image-pieces.md](image-pieces.md).

## 8. Check it like a shipped UI

- Preview at a phone in landscape (`--viewport 844x390 --inset 58` for play
  mode), at 1280x720, at 1920x1080 and at a tablet size. Text must stay at 9 px
  or larger, and the UI must stay clear of the mobile thumb zones and the top
  bar.
- Check every state from step 1, plus input feedback. Tween a UIScale for
  hover and press. Do not tween text stroke Thickness or gradient colours.
- If the UI also does work (opening, buying, equipping), the
  `rodexbot-ui` SKILL.md workflow on authority and lifecycle still applies.

## 9. Report

State what matches and give the metrics you measured. List what is
approximate (fonts, textures) and what you did not verify: Studio render,
devices, real input. Name the reference images you measured. If the user's
images were unavailable, say so plainly. Do not claim a match you did not
measure.
