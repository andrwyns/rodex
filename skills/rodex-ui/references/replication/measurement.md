# Measuring a reference image

## Intake checklist

Answer these for every reference image before you build:

- [ ] File name, pixel size, and whether it is a screenshot, a mockup or
      concept art. JPEG noise or upscaling lowers measurement precision.
- [ ] Logical viewport (ScreenGui AbsoluteSize), and the image px per logical
      px. If this is unknown, record it as unknown.
- [ ] Device class and orientation the reference targets.
- [ ] Which screen and state is shown (for example, the shop's Other tab with
      an item out of stock).
- [ ] What is behind the UI (3D scene, blur, dim overlay). Translucent panels
      take colour from it.
- [ ] Assets the user owns and can supply (icons, textures) versus art you
      must recreate as original pieces.

## Inventory sheet

Copy this table into your notes, with one row per visible part, back to
front. The capture catalogs in [../simulator-ui](../simulator-ui/guide.md)
are filled-in examples at full detail.

| # | Part | Parent | Rect px (x, y, w, h) | Scale in parent | Z | Native/image | Fill | Strokes (inner→outer) | Corner | Text | Notes | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Panel | screen | 398,219,651,642 | P .5,.5 S .45,.594 | 1 | native | #160f00, fade .19→.44 | #76777d 3 px inner; #1d1d1d 4.5 px outer | 0.02 | – | aspect 1.015 | high |

Record these details for each part:

- **Geometry:** bounding box, centre, aspect ratio, rotation, and whether it
  is clipped by its parent.
- **Fill:**
  - a solid colour (sample at least 3 points);
  - a gradient, with its direction, keypoints and any hard edges;
  - an overall transparency, judged against what shows through.
- **Strokes:** count the rings. For each ring, record its colour,
  thickness in px, side (outside, centred or inside the edge), and
  transparency. Note gradient strokes as well, such as a top-to-bottom
  white-to-grey rim.
- **Corners:** the radius in px, measured from the zoomed crop. Note
  per-corner differences, and edges that are notched or irregular (those
  need an image).
- **Depth:**
  - drop shadow: offset, softness, colour;
  - inner highlight band or gloss;
  - bevel split: the height fraction where a darker band starts.
- **Overlays:** textures (studs, stripes, dots: period in px, tint,
  opacity), shine strips (angle, width, opacity), sparkles, rays.
- **Text:**
  - the string, its case, and whether it changes (price, timer) or is
    fixed;
  - the line height in px and alignment;
  - the fill colour or gradient;
  - the outline rings, each with colour and thickness in px (divide by the
    line height to get a ScaledSize thickness);
  - any drop or 3D offset copy;
  - the closest font.
- **Icons and illustrations:** size, padding inside their frame, whether they
  can be recoloured (flat white silhouette) or are full colour.
- **Spacing:** gaps between siblings and insets from the parent's edges, as
  fractions of the parent. Repeated gaps suggest a UIListLayout or
  UIGridLayout.
- **States and motion clues:** a selected outline, a greyed-out disabled
  state, badges, and anything that looks animated (rays, shine).

## Turning pixels into Roblox values

| Quantity | Formula | Tool |
|---|---|---|
| Scale size | element px ÷ parent px (per axis) | `uitool.py udim RECT --parent RECT` |
| Scale position | (element anchor point px − parent origin px) ÷ parent px | same (`--anchor 0.5,0.5` for centred) |
| Offset | image px ÷ (image px per logical px) | `--px-per-logical` |
| Border stroke, ScaledSize | thickness px ÷ owner's smaller side px | `uitool.py runs ... --owner-min-side` |
| Text stroke, ScaledSize | thickness px ÷ text line height px | measure the line height with `zoom` |
| UICorner Scale | radius px ÷ owner's smaller side px | `zoom` |
| UIAspectRatioConstraint | width ÷ height | `udim` prints it |
| Tile size (TileSize Scale) | pattern period px ÷ owner px (per axis) | `zoom` |
| Gradient keypoints | sample along the direction; time = distance ÷ length | `uitool.py gradient` |
| Bevel split | height fraction where the darker band starts, from the bottom when Rotation = −90 | `runs` vertically |

Rotation conventions:
- A UIGradient Rotation of 90 runs keypoint 0 at the top to keypoint 1 at the
  bottom. −90 runs bottom to top.
- Rotation is clockwise from left-to-right.
- The ends snap to the element's edges, so a rotated gradient still spans the
  whole element.

## Precision and honesty

- Measure on the original file, not on a resized copy.
- On textured areas, sample several points and use the median (`sample
  --radius 2`), or measure next to the texture.
- Validation on the supplied shop screenshot:
  - `runs` recovered the panel's outer stroke as 4 px against 4.49 px true,
    with colour #1e1d1f against #1d1d1d.
  - The inner stroke came out as 4 px against 3.21 px true. Expect about ±1 px.
  - The panel edge was found at exactly the captured position.
- `gradient` over a texture overlay returns extra keypoints (noise). Clean them
  up by hand, and keep 6 colour stops or fewer.
