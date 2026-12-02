# Style cookbook: techniques with exact values

Every value here comes from the user-supplied ItemShop capture
([../simulator-ui/shop.json](../simulator-ui/shop.json), Studio 0.741). The
[worked example](examples/item-shop.spec.json) uses the same techniques. They
are reusable building blocks for the chunky "simulator" look. They are not a
default style for every game.

All strokes in the capture use `StrokeSizingMode.ScaledSize`:

- A **border** thickness is a fraction of the owner's smaller side.
- A **text** thickness is a fraction of font size.

## 1. Two-tone bevel fill

A flat base colour plus a vertical UIGradient that darkens the bottom band.
Use it on headers, tabs and buttons.

| Part | BackgroundColor3 | UIGradient (Rotation −90) Color keypoints |
|---|---|---|
| Header, Turrets tab | #ffc800 | 0 #ffaa00 · 0.4221 #d0bf00 · 0.4360 #ffffff · 1 #ffffff |
| Cores tab | #00b3ff | 0 #008dcf · 0.4221 #00b9bc · 0.4360 #ffffff · 1 #ffffff |
| Other tab | #ff2a63 | 0 #c12a7b · 0.4152 #ca3134 · 0.4360 #ffffff · 1 #ffffff |
| Buy / Robux buttons | #7bff00 / #ff1af4 | 0 #24c300 · 0.171 #2ba100 · 0.334 #ffffff · 1 #ffffff (Robux: #a600c3, #5e0083) |
| Close button | #ffffff | Rotation **90**: 0 #ff39d1 · 0.609 #ff2b2f · 0.673 #ff0004 · 1 #ff191d |

How it works:
- The gradient multiplies the base colour. In the preview renderer and in the
  captured screenshot, white keypoints leave the base colour unchanged. The
  official docs only say the gradient colour is "blended" with the parent.
- With Rotation −90, keypoint 0 is the bottom edge. So the bottom 42% gets the
  darker, hue-shifted band, and a 1.4% transition gives a near-hard bevel line.
- Keep 6 colour stops or fewer.

## 2. Stacked outline rings on panels and chips

Use several UIStroke objects on one GuiObject, ordered by ZIndex (lower draws
behind), with BorderStrokePosition `Outer` or `Inner`.

| Part | Rings (ZIndex: colour, thickness, position, transparency) |
|---|---|
| Main panel | 1: #1d1d1d 0.007 Outer · 5: #76777d 0.005 Inner |
| Header | 0: #ffffff 0.08 Inner 0.45 · 1: #1d1d1d 0.054 Outer · 1: #e28f00 0.04 Inner |
| Tabs | 1: #1d1d1d 0.09 Outer · 1: #ffffff 0.06 Inner 0.5 (Other: 0.6) |
| Selected tab | adds 0: #00ff26 0.14 Outer. Enabled only on the selected tab; the others have it disabled |
| Buy / Robux | 1: #1d1d1d 0.08 Outer · 1: #747474 0.04 Inner (Robux: #ffffff 0.04 Inner 0.58) |
| Item card | 1: #ff2d55 0.025 Inner · 1: #1d1d1d 0.02 Outer |

- The thicknesses look different, but they produce similar pixel widths:
  0.007 × 469 px ≈ 0.054 × 61 px ≈ 3.3 logical px. Pick each Scale value so
  the chosen pixel width comes out right on each owner.
- Two strokes with the same ZIndex have an undefined order (official docs).
  Give each ring its own ZIndex.

## 3. Shine strip

A white Frame filling its parent, with a UIGradient whose Transparency is
opaque only inside a hard-edged band. In StyleKit, use the `shine` recipe.

- Transparency keypoints: 0 → 1 · 0.4034 → 1 · 0.4034 → 0 · 0.5966 → 0 ·
  0.5983 → 1 · 1 → 1. The two keypoints at the same time make the hard edge.
- Rotation: −73 on tabs, −66 on cards, −63 on small buttons and badges.
- BackgroundTransparency sets the strength: 0.7 on tabs, 0.45 on badges,
  0.95 on cards.
- Give the strip the same UICorner as its parent, so it does not poke out of
  rounded corners.
- To animate it, tween the gradient's `Offset`, not its keypoints (official
  performance advice).

## 4. Texture overlay (studs)

An ImageLabel filling its parent, with `ScaleType = Tile`, BackgroundTransparency 1,
and a white or grey texture.

| Part | TileSize (Scale) | ImageTransparency | ImageColor3 |
|---|---|---|---|
| Header | 0.12 × 1 | 0.5 | #ffffff |
| Tabs | 0.3 × 1.35 | 0 | #ffffff |
| Buy, Robux, badges | 0.5 × 2 | 0 | #ffffff |
| Item card | 0.2 × 0.658 | 0.75 | #ffffff, plus a Rotation 39 transparency wave gradient |
| Close button | 1 × 1 | 0.15 | #000000 (a dark copy) |

- TileSize in Scale keeps the stud count constant as the element scales.
- Tint and fade come from ImageColor3 and ImageTransparency, so one white
  master image serves every colour.
- In a new game, make your own tile with `uitool.py pieces` (type `studs`,
  `shape: square`). Don't reuse another game's asset.

## 5. Translucent panel and cards

- **Panel:** base #160f00, with a UIGradient (Rotation −90) whose Transparency
  goes 0.1875 at the bottom to 0.44375 at the top. The 3D scene shows through
  more near the top.
- **Card:** base #7a0f1c at BackgroundTransparency 0.2, with a UIGradient
  Color #bababa→#ffffff (Rotation −90) that darkens the bottom. The frame
  inside has an inset glow: an Outer stroke #dd1d47, 0.075, transparency 0.64,
  with its own UIGradient #ffffff→#c5c5c5.
- The renderer cannot score translucent areas against a screenshot without
  the scene behind them. Check them visually in Studio.

## 6. Cartoon text

- **Fonts:** Comic Neue Angular Bold for titles and names, Source Sans Pro
  Heavy for labels and prices, with TextScaled. Fredoka One, Luckiest Guy,
  Bangers and Builder Sans are also built in. Gotham has been removed and now
  renders as Montserrat.
- **Outline:** a Contextual UIStroke, ScaledSize, #1d1d1d. Thickness is 0.065
  on tab labels, 0.08 on button labels and prices, and 0.1 on card names.
- **Double ring (title):**
  - The front label gets a #1d1d1d stroke at 0.07.
  - A copy sits behind it at ZIndex 0, with `TextTransparency = 1` and a
    #ffffff stroke at 0.11.
  - Stroke opacity does not depend on TextTransparency, so the copy draws
    only a hollow outer ring.
  - StyleKit's `outlinedText` recipe builds this. Its `rings` are
    cumulative: {ink, 0.07}, {white, 0.04}.
- **Gradient fill:** the price uses a UIGradient on the TextLabel with
  Rotation 90, #2cff3a→#d0ff00, keeping its ink stroke at 0.08. A UIGradient
  inside the UIStroke colours the outline separately.
- **Robux glyph:** the Robux price text is " 14". Studio drew U+E002 as
  the Robux icon in the captured screenshot. The official docs searched for
  this work don't mention it, so verify it in Studio before you rely on it.

## 7. Badge pill with a left fade

- **Rarity badge:** colour #508ce7, AspectRatio 4.38, corner 0.1.
- **Fade:** a UIGradient (Rotation 0) with Transparency 0 → 1 · 0.047 → 1 ·
  0.18 → 0 · 1 → 0. The left edge fades in.
- Apply the same gradient to the badge's strokes and its stud texture, so
  every layer fades together. A UIGradient affects only its parent, never
  descendants (official docs).

## 8. Close button

- **Shape:** a square with AspectRatio 1, corner 0.1, Size 0.75 of the header
  height, placed at x 0.93.
- **Look:** the red gradient from section 1, the ink 0.054 Outer and #bfbfbf
  0.045 Inner (0.44) rings from section 2, and the dark stud copy from
  section 4.
- **Label:** "X" in Source Sans Pro Heavy, white, with an ink stroke at 0.054.
- The official UI/UX guide gives the same convention: close buttons are
  square, red, contain a white X, and sit at the top right.

## 9. Depth without images

The captured shop uses no shadows. To add them:

- `UIShadow` is a native shape shadow that follows UICorner and Rotation.
  Use text mode for a label, or enable Inset on a shape shadow for a recessed panel. A child UIGradient can tint the shadow. [Roblox release](https://devforum.roblox.com/t/4934553)
- The fallback is StyleKit's `dropShadow` recipe: a darker copy behind the
  shape, offset by a few pixels.
- Gloss comes from a white Inner stroke at about 0.5 transparency, plus the
  bevel band from section 1. Together they give the raised look without any
  images.

## 10. Image-based UIs (rewards, trade)

The rewards and trade captures bake panels into images and use UIGradient
tables for coloured text. See [../simulator-ui/guide.md](../simulator-ui/guide.md).
Rebuild those panels natively with sections 1–3, or as original 9-slice
pieces ([image-pieces.md](image-pieces.md)), rather than reusing the captured
images in another game.
