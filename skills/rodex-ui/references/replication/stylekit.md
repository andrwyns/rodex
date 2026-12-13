# StyleKit: specs that build Roblox UI

[`roblox/src/shared/StyleKit.luau`](../../../../roblox/src/shared/StyleKit.luau)
turns a declarative spec into Roblox instances.
[`StyleKitTypes.luau`](../../../../roblox/src/shared/StyleKitTypes.luau) holds
the property types; regenerate it with `lune run scripts/gen_stylekit_types`.

The same spec does three jobs:

- runs in Studio through `execute_luau`;
- runs at game runtime;
- builds offline in the Lune harness, which previews it against the reference.

`StyleKit.serialize` writes any built UI back to JSON. It also works on UI you
built by hand.

## Spec file

```json
{
  "tokens": { "color": { "ink": "#1d1d1d" }, "asset": { "studs": "rbxassetid://123" } },
  "styles": { "chip": { "corner": 0.1, "strokes": [{ "color": "$color.ink", "thickness": 0.09, "sizing": "scaled" }] } },
  "root": { "class": "ScreenGui", "name": "ShopGui", "children": [ ... ] }
}
```

### Nodes

- `class` is required. `name` defaults to the class.
- Capitalised keys are Roblox properties. They are checked against
  StyleKitTypes, so a typo such as `BackgroundColour3` fails the build.
- Lowercase keys are StyleKit fields. An unknown lowercase key also fails.
- `children` is a list of nodes. Children from a style come first, then the
  node's own.

### Values

| Type | Spec form |
|---|---|
| Color3 | `"#ff8000"` or `[255, 128, 0]` |
| UDim2 | `[xScale, xOffset, yScale, yOffset]` |
| UDim | `[scale, offset]` |
| Vector2 / Rect | `[x, y]` / `[x0, y0, x1, y1]` |
| ColorSequence | `"#fff"` or `[[0, "#ffaa00"], [0.42, "#d0bf00"], [1, "#ffffff"]]` (2–20 keypoints, 0 to 1) |
| NumberSequence | `0.5` or `[[0, 1], [0.4, 1], [0.4, 0], [1, 0]]` (equal times make hard edges) |
| Font | `"FredokaOne"`, `"FredokaOne:Bold"` or `{"family": "...", "weight": "Bold"}` |
| Enum | item name (`"Left"`), or full (`"Enum.TextXAlignment.Left"`) |
| Image | asset id number or `"rbxassetid://..."` |

`"$group.name"` refers to a token, and tokens may refer to other tokens.
A `$` followed by anything other than a dotted name stays as text, so
`"$15000"` is a price. Write `"$$"` to start text with a literal `$` in other
cases.

### Shorthand fields

| Field | Creates | Form |
|---|---|---|
| `style` | merges named styles in order, then the node | `"chip"` or `["centred", "chip"]` |
| `corner` | UICorner | `0.1` (scale), `[0, 8]`, or `{"topLeft": 0.2, "radius": 0.1}` |
| `stroke` / `strokes` | UIStroke | `{color, thickness, sizing: "scaled"/"fixed", position: "outer"/"inner"/"center", mode: "border"/"contextual", transparency, join, zIndex, offset, gradient}` |
| `gradient` | UIGradient | `{color, transparency, rotation, offset, type, scale, tile}` |
| `padding` | UIPadding | `8`, or `[top, right, bottom, left]` with numbers in offset px or `[s, o]` pairs |
| `aspect` | UIAspectRatioConstraint | `1.5` or `{ratio, type, axis}` |
| `sizeLimit` / `textLimit` | UISizeConstraint / UITextSizeConstraint | `{min, max}` |
| `uiScale` | UIScale | `1.0` |
| `list` / `grid` | UIListLayout / UIGridLayout | `{direction, padding, halign, valign, sort, wraps}` / `{cell, padding, maxCells}` |
| `flex` | UIFlexItem | `{mode, grow, shrink}` |
| `shadow` | UIShadow | `{color, transparency, offset, blur, spread, zIndex}` |
| `attributes` | `SetAttribute` | table |

### Recipes (`"recipe": name`)

| Recipe | Output | Key params |
|---|---|---|
| `shine` | a white Frame with a hard-edged transparency band | `rotation` (−66), `center`, `width` (0.193), `bands`, `transparency` (0.7), `corner` |
| `pattern` | a tiled ImageLabel overlay | `image`, `tile` (UDim2), `transparency` (0.5), `color`, `gradient` |
| `outlinedText` | sibling TextLabels: the front label, outline copies behind it, and an optional drop copy | `Text`, `FontFace`, `rings` `[[color, thickness], ...]` (cumulative, fraction of font size), `drop` `{offset, color}` |
| `dropShadow` | a darker copy behind a shape, then the shape | `shape` (node), `offset` px, `color`, `transparency` |

Recipes are plain Luau functions in `StyleKit.recipes`. Add a project-specific
recipe, such as a `currencyPill`, the same way.

### Errors and warnings

- **Errors fail the build:** unknown properties or fields, bad values, unknown
  tokens, and sequences Roblox rejects.
- **Warnings are returned with the root:** newer properties that a Studio or
  client version may reject, and UIShadow. These are UIStroke's
  `StrokeSizingMode`, `BorderOffset`, `BorderStrokePosition` and `ZIndex`;
  UIGradient's `Type`, `Scale` and `TileMode`; and the per-corner radii.
- Always report warnings. A stroke that silently falls back to FixedSize
  looks wrong on other screen sizes.

## Building offline

```bash
lune run roblox/tests/stylekit_build my.spec.json out.capture.json --viewport 1058x789 --inset 0
python3 skills/rodex-ui/scripts/uitool.py render out.capture.json --out preview.png --scale 1.3686
```

`uitool.py preview` runs both steps. Layout comes from the harness model
(`roblox/tests/harness/Layout.luau`). It covers:

- Scale and Offset, AnchorPoint;
- UIPadding, UIScale, size and aspect constraints;
- UIListLayout, including alignment and Wraps;
- UIGridLayout and ScrollingFrame canvases.

It does not apply AutomaticSize to non-canvas objects, flex grow and shrink,
or text measurement.

## Building in Studio

Use this builder for an explicitly requested scripted GUI. The default [Studio authoring workflow](../ui/guide.md#author-a-screen-in-studio) applies the same values directly to editable controls.

Put both modules in `ReplicatedStorage.Shared`. Then run this through the
Studio MCP `execute_luau` tool with `datamodel_type` Edit, pasting the spec
JSON as a long string:

```lua
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local StyleKit = require(ReplicatedStorage.Shared.StyleKit)
local spec = HttpService:JSONDecode([==[ { ...spec JSON... } ]==])
local old = StarterGui:FindFirstChild(spec.root.name)
if old then old:Destroy() end
local kit = StyleKit.new({ tokens = spec.tokens, styles = spec.styles })
local gui, warnings = kit:build(spec.root, StarterGui)
return { built = gui:GetFullName(), warnings = warnings }
```

In Edit mode a ScreenGui in StarterGui is shown in the viewport, so
`screen_capture` can photograph it. To get engine-accurate rectangles, return
`HttpService:JSONEncode(StyleKit.serialize(gui))` and pass the JSON to
`uitool.py render` or `uitool.py compare`. At runtime, build into
`Players.LocalPlayer.PlayerGui` from a LocalScript, and keep game state out of
the spec.
