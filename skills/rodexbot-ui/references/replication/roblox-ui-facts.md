# Roblox UI facts for replication

Each fact is labelled with its source:

- **[docs]**: official Roblox documentation, read from the `Roblox/creator-docs`
  source at commit `70a0110` (2026-10-17). The corresponding pages are under
  `create.roblox.com/docs`.
- **[capture]**: derived from the Studio captures in `../simulator-ui`
  (Studio 0.741).
- **[community]**: DevForum posts, seen only through search snippets. Treat as
  unverified.

Facts that change quickly are tracked in `docs/claims/claims.json`. Re-check
those before you depend on them.

## Strokes (UIStroke)

- [docs] Properties: ApplyStrokeMode, BorderOffset, BorderStrokePosition
  (Outer/Center/Inner), Color, Enabled, LineJoinMode (Round/Bevel/Miter),
  StrokeSizingMode, Thickness, Transparency, ZIndex. The class description
  says "Some properties may require enabling the Improved UIStrokes beta",
  without saying which.
- [docs] `StrokeSizingMode.ScaledSize`: "Thickness is relative to minimum
  parent width or height. If stroke is on text, thickness is relative to font
  size." FixedSize means pixels and is the default.
- [docs] On a text object a stroke outlines the text. Text outline and border
  can be controlled independently with two strokes, one Contextual and one
  Border.
- [docs] Sibling strokes layer by ZIndex, lower behind. The order is undefined
  for equal ZIndex values.
- [docs] Stroke Transparency is independent of the parent's
  TextTransparency, which allows "hollow" outline-only text.
- [docs] A child UIGradient colours the stroke separately from the fill.
- [docs] Avoid tweening Thickness on text: it re-renders glyphs every frame.
- [community, dated] Before ScaledSize existed, scripts rescaled Thickness by
  screen size. That advice is out of date.

## Gradients (UIGradient)

- [docs] Rotation is clockwise from left-to-right. The ends "snap to the edges
  of the parent". Offset is a fraction of the parent's size.
- [docs] ColorSequence and NumberSequence take 2 to 20 keypoints, from time 0
  to time 1. The docs advise no more than 6 colour stops, and say to animate
  Offset or Rotation rather than Color or Transparency.
- [docs] A UIGradient does not apply to descendants. It is not supported on
  ScrollingFrame or TextBox.
- [docs] `Type` (Radial/Conical/Elliptical), `Scale` and `TileMode` need the
  "Upgraded UIGradients" Studio beta. [community] They cannot be published
  during the beta. Use Linear for anything that ships.
- [capture] Multiplying the base colour by the gradient colour reproduces the
  screenshots. The docs only say "blend".

## Corners, shadows and clipping

- [docs] UICorner Scale is relative to the shorter side; 0.5 or more makes a
  pill. Per-corner radii need the "New UI Capabilities" beta. UICorner cannot
  be applied to a ScrollingFrame.
- [docs] Clipping by a rotated container or by UICorner is not supported. Use
  CanvasGroup for rounded or rotated clipping. CanvasGroup only flattens under
  `ZIndexBehavior.Sibling`, costs texture memory, and renders blank above the
  device's memory cap.
- [docs] UIShadow: BlurRadius, Color, Offset, Spread, Transparency, a negative
  ZIndex. It follows UICorner and Rotation, and cannot be textured. Parts of
  it are behind the "Upgraded UIShadows" beta. [community] Shape shadows have
  been publishable since mid-2026; text and inset shadows are still in beta.

## Images

- [docs] ScaleType values: Stretch, Slice, Tile, Fit, Crop.
  - **Slice:** corners keep their source size, edges stretch along one axis,
    and the centre stretches both ways. SliceScale scales the edges.
  - **Tile:** TileSize defaults to UDim2(1, 0, 1, 0), and tiling starts at
    the top-left.
- [docs] ImageRectOffset/ImageRectSize show part of a sprite sheet. If either
  dimension of ImageRectSize is 0, the whole image shows.
- [docs] "transparent pixels are set to black when uploading". Use alpha
  bleeding or blending to avoid dark fringes.
- [docs] UI images rarely need more than 512×512; minor images should be under
  256×256. Images are transcoded to a fixed format. Reuse one asset id rather
  than uploading duplicates.
- [docs] Open Cloud image uploads must be under 8000×8000 and 20 MB per call.
  The texture page states both 4096 and 1024 limits in different sections.
  [community] 1024 px is the commonly reported display maximum for UI images.
- [docs] Moderation "generally happens within a few hours". Images still in
  the queue or declined do not load (`IsLoaded`).

## Text

- [docs] TextScaled scales text up to size 100 and wraps it. The docs prefer
  AutomaticSize, and advise not to combine the two.
- [docs] MinTextSize should not be below 9. A UITextSizeConstraint bounds
  TextScaled.
- [docs] TextScaled labels are not affected by the player's preferred text
  size setting.
- [docs] Rich text supports a `<stroke color thickness transparency joins
  sizing>` tag for outlining parts of a string.
- [docs] Font files cannot be imported; use the built-in families.
- [capture] Studio drew U+E002 in a label as the Robux icon. The docs searched
  for this work do not mention it.

### Fonts

- [docs] Families are referenced as `rbxasset://fonts/families/<Name>.json`.
  `Font.fromName("FredokaOne")` builds that path. The families include
  FredokaOne, ComicNeueAngular (what `Enum.Font.Cartoon` maps to),
  BuilderSans, BuilderExtended, Montserrat, LuckiestGuy, Bangers, Nunito,
  Oswald, SourceSansPro, Roboto and Ubuntu.
- [docs] Gotham, GothamMedium, GothamBold and GothamBlack "have been removed"
  and now map to Montserrat. Older references that used Gotham will not
  render the same.
- The offline preview uses openly licensed stand-ins (Fredoka variable, Comic
  Neue, Montserrat, Source Sans 3, Inter for Builder Sans). Glyph widths
  differ from Roblox's fonts, so judge text weight in Studio.

## Layout

- [docs] Scale is a fraction of the parent; Offset is pixels; the two add.
  AnchorPoint sets the origin for Position and Size.
- [docs] A UIAspectRatioConstraint or UISizeConstraint overrides a layout's
  size. UIListLayout flex has a small performance cost.
- [docs] `ScreenInsets.CoreUISafeInsets` is the default and is recommended for
  interactive UI. Keep important controls out of the bottom corners on phones.
- [capture] Studio edit-mode captures have no top inset; the ScreenGui starts
  at y = 0. In play mode the top bar takes space. The harness uses 58 px, an
  approximation.
- [capture] In a ScrollingFrame, child Scale sizes resolve against the canvas,
  which is never smaller than the window. With `AutomaticCanvasSize` on an
  axis, list Padding on that axis resolved against the window. Not ruled out:
  wrapped-line gaps may always use the window.
- [capture] Wrapped UIListLayout lines are separated by Padding resolved
  against the cross axis. Items with equal LayoutOrder and Name keep child
  order.

## Studio MCP tools (agent access)

- [docs] The built-in Studio MCP server includes `execute_luau` (Edit, Client
  or Server datamodel), `screen_capture` (the Studio viewport, with an optional
  camera), `inspect_instance`, `search_game_tree`, `insert_asset`,
  `upload_image` (from HTTP URLs, returning a map from path to asset id),
  `store_image`, `start_stop_play`, `user_mouse_input` and
  `user_keyboard_input`. Every call takes a `studio_id`.

## UI Styling (an alternative to StyleKit)

- [docs] Roblox has native style sheets: StyleSheet, StyleRule and StyleLink.
  They support tokens, themes, selectors, state selectors and queries, and
  phantom UIComponents such as UICorner and UIStroke. Only one StyleSheet
  applies to a tree.
- [docs] The styling compatibility list for UIStroke includes only its six
  older properties. StyleKit sets the newer stroke properties directly.
  Consider exporting the final tokens to a token StyleSheet when the game uses
  Styling.

## Community practice

All [community], gathered from search snippets in October 2026.

- Professional designers sketch, mock up in Figma or Photoshop, write a small
  style guide, and then rebuild in Studio. Commissions treat "import and scale
  into Studio" as a separate step.
- Figma-to-Roblox converters (Framewisp, UILint, roimport) build structure,
  layout and text natively and export artwork as images. They bake styled text
  into images, which this workflow avoids for text that changes.
- Scale layouts with an AspectRatio-constrained root. Opinions differ between
  pure Scale and Offset plus UIScale.
- For hover and press, tween a UIScale child (AnchorPoint 0.5,0.5). For shine,
  tween a UIGradient's Offset. Play a sound on click.
- Fix image fringes with colour bleeding (PixelFix-style tools). Use
  ResampleMode Pixelated only for pixel art.
- Images get moderated; false positives happen. Use neutral names, and do not
  put text in images.
