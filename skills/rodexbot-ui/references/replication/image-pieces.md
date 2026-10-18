# Image pieces: when, how big, and how to upload

## Native or image

| Part | Build it as | Why |
|---|---|---|
| Panels, cards, buttons, tabs, pills, badges | Native: Frame or TextButton with UICorner, UIStroke, UIGradient | Scales to any screen size and is cheap to restyle. Roblox advises trading UIGradient processing against image memory |
| Outline rings, bevels, gloss bands, shine strips | Native: several UIStrokes, a gradient, the `shine` recipe | Exact values are reproducible ([cookbook](style-cookbook.md)) |
| All text, especially prices, timers, names, counts | Native TextLabel with UIStroke | Changing text cannot be baked into an image. Localization and accessibility text sizing need real text |
| Drop shadows | UIShadow where it is available, else `dropShadow` or a 9-slice shadow piece | Native first |
| Stud, stripe, dot or noise textures | Image: one tile with ScaleType Tile | A tiled image is cheaper than many Frames |
| Illustrated icons, items, mascots, currency art | Image, ideally packed into one sprite sheet | They cannot be drawn natively |
| Decorative borders that aren't simply rounded (notched, ribbon, scalloped) | Image: a 9-slice piece | The docs point to 9-slice for these |
| Sun rays, glows, sparkles | Image (`rays`, `glow` pieces) | Tint with ImageColor3 and spin with a Rotation tween |

Never upload a whole screen as one image. It cannot scale, change state or be
localized, and it costs memory at full resolution.

## Making pieces

```bash
python3 skills/rodexbot-ui/scripts/uitool.py pieces pieces.json --out pieces/
```

See [examples/pieces.json](examples/pieces.json). The piece types are
`panel`, `pill`, `studs`, `stripes`, `glow`, `rays` and `shadow`. Every piece:

- is rendered at `scale`× its logical size (2 by default). For 9-slices,
  `SliceScale = 1/scale` makes the corners keep their logical size, sharply on
  high-density screens;
- is alpha-bled. Roblox documents that transparent pixels become black on
  upload, which gives dark fringes when the image is scaled. Bleeding copies
  edge colours into the transparent pixels;
- appears in `manifest.json` with the ImageLabel settings to use: `ScaleType`,
  `SliceCenter` (in source pixels), `SliceScale`, `TileSize`, and whether it is
  a white master for `ImageColor3`;
- has an enforced maximum of 1024 px per side. Keep minor images under 256 px
  and large ones at 512 px or less (Roblox performance guidance).

Rules that keep pieces reusable:

- Make masters white or grey and tint them with `ImageColor3`, so one tile
  serves every colour.
- Keep vertical gradients out of 9-slice panels you will stretch. A slice
  stretches the gradient with it. Put the gradient on the ImageLabel as a
  UIGradient instead.
- Give a 9-slice enough margin for its corner radius, border and shadow. The
  manifest computes it.
- Use original art. Do not copy pieces out of another game's screenshot. The
  captured simulator assets belong to that project.

## Sprite sheets

```bash
python3 skills/rodexbot-ui/scripts/uitool.py atlas icons/*.png --out atlas.png --json atlas.json
```

Each sprite gets `ImageRectOffset` and `ImageRectSize`. Sprites are padded,
with their edges extruded into the padding, so filtering at the border never
picks up a neighbouring sprite. Roblox recommends sprite sheets for many small
images.

## Uploading

| Route | When | Notes |
|---|---|---|
| `uitool.py upload pieces/manifest.json --user-id ID --yes` | You have an Open Cloud API key | Calls `POST https://apis.roblox.com/assets/v1/assets` (beta) with `assetType: Decal`, then polls `operations/{id}` for `assetId`. The key needs the assets API with Read and Write, and is read only from `ROBLOX_API_KEY`. Without `--yes` the command is a dry run. Writes `tokens.asset.<name>` into the manifest |
| Studio MCP `upload_image` | The images are reachable at HTTP URLs | Uploads URLs, not local files |
| Asset Manager, Bulk Import | Manual | The user uploads; you record the ids |

After any upload:

1. Moderation is not instant: "generally … within a few hours", and unapproved
   images do not show. Check `ImageLabel.IsLoaded` in Studio.
2. Open Cloud returns an `assetId` for a Decal upload. The docs searched for
   this work do not say whether that id works directly in `ImageLabel.Image`
   or needs the underlying image id. Verify it in Studio before you rely on
   it. If it does not load, insert the decal (Studio MCP `insert_asset`) and
   read its `Texture` property.
3. Uploading publishes the image to Roblox moderation under the user's or
   group's account. Ask before using `--yes`. Never paste API keys into
   specs, logs or chat.
