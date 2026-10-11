# Basic, playful simulator UI

Use this reference when asked for the supplied rewards, trading or item-shop
style. It records three actual Studio interfaces, including hidden descendants.
Choose **faithful reproduction** for matching these supplied examples, or
**style adaptation** for a new game's content. Keep that choice explicit.

## Evidence and quick navigation

Inspected on 2026-09-29 Pacific time (2026-09-30 UTC) in Edit mode, Studio `0.741.19.7411056`, place
`129556399733844` (UI test), place version 2. Only the three `StarterGui`
ScreenGuis were inspected. Counts include each root.

| Interface | Instances | Evidence |
| --- | ---: | --- |
| `YourRewardsUI!` | 112 | [Catalog](rewards-catalog.md), [exact properties](rewards.json), [screenshot](rewards.jpg) |
| `YourTradeUI!` | 133 | [Catalog](trade-catalog.md), [exact properties](trade.json), [screenshot](trade.jpg), [script](trade-animation.luau) |
| `ScreenGui.ItemShop` | 364 | [Catalog](shop-catalog.md), [exact properties](shop.json), [Other](shop-other.jpg), [Cores](shop-cores.jpg), [Turrets](shop-turrets.jpg) |

[Capture metadata and queried properties](capture.json) explain coverage.
[Verification record](../../../../docs/history/verification-records.md#simulator-ui-reference-verification) records checks and limits.
[Asset map](assets.md) maps 31 image IDs to every usage. The JSON contains
all 609 instances, 135 strokes, 86 gradients, 53 corners, 25 aspect constraints,
6 list layouts, 5 scrolling frames, 82 image labels and the only LocalScript.
Four attribute-bearing nodes belong to the trade close button; no tags were found.

Properties were read using the union of MCP inspection fields and documented
inherited properties. Unsupported or protected reads are preserved in
`unreadable`, rather than replaced with guessed defaults. `PredictionMode`,
`UniqueId`, `IsInSandbox` and `LocalizedImageContent` include read failures.
This is a documented-property capture, not a claim to expose hidden engine state.

The snapshot's logical `ScreenGui.AbsoluteSize` was **1058 × 789**; screenshot
output is **1448 × 1080**. Compare normalized geometry or match logical viewport
size before comparing pixels. A screenshot's pixel coordinate is not a UDim offset.

## The shared visual language

- Bold, rounded or comic lettering with a dark outline; repeated text layers
  add highlights or outer borders. Preserve duplicate labels and their ZIndex.
- Saturated green means an inviting action; red/pink marks close controls or
  the shop's Other category; purple identifies trade/premium accents. These are
  observed uses in these examples, not a universal color meaning for every game.
- Oversized illustrated icons, small bevels, patterned surfaces and diagonal
  shine give the screens a toy-like appearance. Image art supplies much of the detail.
- Centered panels and left-edge launcher buttons use scale-based placement,
  centered anchors and aspect constraints. The shop mixes authored frames with
  texture overlays; rewards and trade bake more decoration into images.
- **Every UIStroke uses `StrokeSizingMode.ScaledSize`.** Values such as `0.08`
  are not pixel widths. Copy sizing mode, thickness, application mode, border
  position, offset and ZIndex together. The 27 inner shop border strokes matter.
- Most visible text uses `TextScaled=true`; captured `TextSize=14` alone does
  not describe its rendered size. Copy its text box dimensions and FontFace.

## Rewards: white panel, chunky gifts, green claims

![Rewards screen](rewards.jpg)

The root has full-screen `Rewards` and `RewardsButton` wrappers. Both use
centered anchors. `Rewards.MainHolder` (`1/1/1`) is positioned at roughly
`(0.4950083, 0.4897361)`, with size scale `(0.3610649, 0.6627566)` and aspect
ratio **0.9601769447**, Width dominant, FitWithinMaxSize. Its resolved size in
the snapshot is approximately **382.007 × 397.850** logical pixels.

The panel's rounded outline and pale dot texture are image
`81673182208545`, `ScaleType=Fit`, at size scale `(1.0217918, 1.0214286)`.
The lower shadow is a separate image `127430252200220`, stretched across
approximately 97.82% of the width and 16.19% of the height. There are **no
UICorners** in this interface: replacing these image layers with rounded
frames changes the reference.

Seventeen labels use `FredokaOne.json`, Regular/Normal. Thirteen transparent
TextButtons use SourceSansPro Regular with blank text; their child labels
supply visible lettering. The two `Free Rewards!` labels are distinct layers.
Dark text strokes are primarily `#222222`, with scaled thickness about
0.06–0.0857143; the title also has a white stroke at 0.1285714 and 0.4 transparency.

The rewards sit in manually placed row/group Frames, visually **3 rows × 4
gifts**, rather than a UIGridLayout. Preserve all twelve image cells and their
child hit targets. Blue, pink and gold gift images each occur four times:
`109605392668489`, `99062050558990`, `101842740588609`. The green checkmark
is a separate visual layer, and one claimed pink gift has no timer label.
Do not infer timers or grant behavior from the displayed samples.

Gradient recipes use full-opacity endpoints and Rotation 90:

| Use | Top → bottom |
| --- | --- |
| Redeem lettering | `#3aff85` → `#0ade5b` |
| White timer lettering | `#f8f8f8` → `#eaeaea` |
| Playing-reward explanation | `#ffd95c` → `#d9b230` |
| Huge-pet teaser | `#bd2fff` → `#ba3ef4` |
| Claimed counter | `#2fff74` → `#0fba48` |

The gift launcher (`1/2/1`) sits near `(0.0590682, 0.5146627)`, has aspect 1,
and resolved size 70.416 square. A large gift overlaps its `Ready!` label.
The header gift protrudes above the panel; its wrappers do not clip descendants.
The red square close icon occupies the top-right corner.

## Trade: purple header, dark slots, ready overlay

![Trade screen](trade.jpg)

`HolderFrame.Trade` (`2/2/1`) is centered near `(0.4987974, 0.4996082)`, size
scale `(0.6618030, 0.6342593)`, aspect **1.8540146351**. It resolves to
**700.188 × 377.660** logical pixels. The larger `BG` image
`119113915009836` uses Fit and approximately 1.047244 × 1.049635 relative size.
This supplies the black irregular silhouette and purple rim. Other image
layers supply the studded violet header, bevels, slots, arrows and ready button.
There are **no UICorners** here either.

Text includes 18 FredokaOne Regular objects, five GothamSSm ExtraBold objects,
two Heavy objects using font asset `11702779517`, one LegacyArial Regular
object and nine SourceSansPro Regular objects. Match the individual node's
FontFace; a single global font replacement loses the reference. Duplicate
player-name/title/X/Ready labels create layered outlines. Common small-label
strokes use `#272727` at roughly 0.0869565 or 0.0909091 ScaledSize.

Two clipped ScrollingFrames hold five left-side example items plus Add Item,
and one right-side example item. Repeated `Slot1` names refer to different
siblings. The lists use **horizontal UIListLayout with Wraps=true**, left/top
alignment, LayoutOrder sorting, no flex, and scale padding **0.0325379595**.
Slots have square aspect constraints. Both lists have `CanvasSize=(0,0,2,0)`,
`AutomaticCanvasSize=Y` and scrollbar thickness 12. The right list's X position
is **1.7403433 relative to its parent**: preserve its parent geometry before
assuming that this value is incorrect.

The right ready panel is a green translucent overlay with a large outlined
`Ready` label. The central two-arrow illustration communicates exchange.
The lower left ready button and the right ready overlay are static fixtures;
the only script controls opening, closing and button feedback.

### Trade animation, as authored

The [complete 257-line source](trade-animation.luau) was read, not executed.
At runtime it creates UIScales on Trade, the launcher and CloseBtn, starts
`isOpen=false`, hides Trade and initializes its scale to 0.75. The Edit-mode
snapshot instead has Trade visible. That difference is intentional in the source.

| Motion | Exact authored values |
| --- | --- |
| Launcher hover | 0.18 s Quad/Out; scale 1.045; Y offset −3; leave restores 1 and original position |
| Launcher press | 0.07 s Quad/Out; scale 0.86; rotation original −2° |
| Launcher release | after 0.07 s: 0.22 s Back/Out to 1.06 and original rotation; after 0.22 s: 0.16 s Quad/Out to 1 |
| Close hover | 0.18 s Quad/Out to 1.12; leave to 1 |
| Close press | 0.07 s Quad/Out to 0.78; after 0.07 s: 0.22 s Back/Out to 1 |
| Open start | visible, scale 0.62, original position +42 px Y, original rotation −7° |
| Open first phase | 0.18 s Quad/Out to scale 1.08, original Y −8 px, original rotation +2° |
| Open finish | starts after 0.16 s; 0.34 s Back/Out to scale 1 and original position/rotation |
| Close | 0.22 s Quad/In to scale 0.68, original Y +36 px and rotation +5°; completion hides and restores geometry |

Input bindings are MouseButton1Click and MouseEnter/MouseLeave. `isAnimating`
guards open/close transitions. Tween cancellation is keyed by names, some of
which target the same property under different names; delayed callbacks have
no lifecycle token. Preserve this source as evidence. For a production
adaptation, deliberately add Activated/gamepad focus, owner cleanup and
property-consistent cancellation; report these as improvements, not original behavior.

## Item shop: layered frame construction

![Shop, Other category](shop-other.jpg)

`ItemShop` (`3/1`) has anchor and position `(0.5,0.5)`, size scale `(0.45,0.75)`,
aspect **1.0150170326**, and resolved size **476.100 × 469.056** logical pixels.
Its base color is `#160f00`; CornerRadius is `(0.02,0)`. Two same-name strokes
produce the outline: outer `#1d1d1d`, thickness 0.007, ZIndex 1; inner `#76777d`,
thickness 0.005, ZIndex 5. Both are Border/ScaledSize with zero BorderOffset.

The gold `#ffc800` header takes 13.0363% of panel height, centered at Y 0.0651815.
The title uses ComicNeueAngular Bold, scaled text, and an identical
`WhiteOutline` label at ZIndex 0 behind `ShopLabel` at 1. Preserve both layers.
Its purple cube icon and pink/red X balance the title at opposite ends.

Tabs fill 94.5% of panel width at Y 0.19967 and height 0.069. Each tab is 30%
of that width, arranged horizontally with 0.05 scale padding and center alignment.
LayoutOrder is Turrets=0, Cores=1, Other=3, so child enumeration order differs
from visual order. Turrets is gold, Cores cyan, Other pink. Green selected
outlines are authored decoration; no category controller exists in this scope.

The `Items` CanvasGroup is positioned at `(0.5,0.631)`, size `(0.999,0.733)`;
it clips descendants. Other is visible; Cores and Turrets start hidden. Each
category occupies the full group, has `CanvasSize=(0,0,2,0)`, automatic canvas
size None, scrollbar thickness 6, and a vertical centered/top list with 0.02
scale padding. Card height is relative to the scrolling canvas; copying it
into a plain Frame changes the result. Authored Position values on list-managed
children are evidence, while the layout controls their final arrangement.

Other contains **two distinct `OtherTemplate` siblings** (Grappling Hook and
Healing Drone). Cores has one CoreTemplate (Pinata Core); Turrets has one
TurretTemplate (Modern Turret). The cards use a 0.955 width and 0.221 height
scale. Other's base is `#7a0f1c` at 0.2 transparency, with pink `#ff2d55` accents;
Cores uses cyan `#33adff` borders and Turrets gold `#ffc800` borders.

Card stack: colored surface → gradient → stud texture/shine → square item
well with outer and inner borders → radial burst and pattern → item icon →
name/stock/price → Buy button → category badge → magenta premium button.
Copy the individual hierarchy; some repeated templates have different child order.

Shared stud texture **104602770604106** appears 21 times. The pattern
**71210323305203** appears five times; burst **119816198925779** and second
texture **83121223297484** appear four times each. The shop uses **69 gradients,
93 strokes and 53 corners**. Most corner radii are `(0.1,0)` or `(0.05,0)`;
the exact map also includes 0.04, 0.01, 0.02 and 0.13.

Shine is built from transparency keypoints, including repeated times near
0.40336135 for a hard edge and rotations around −63°, −66° or −73°. Preserve
the sequence order and all points; replacing it with a two-color ramp loses
the diagonal reflective strip. `Header.Close.ShineFrame.Visible=false` is
another intentionally hidden component captured in the data.

The gray Grappling Hook Buy appearance and `OUT OF STOCK` text are static.
The other Buy controls use vivid lime/green; premium buttons use magenta,
purple gradient detail and text containing the U+E002 Roblox currency glyph.
Copy the glyph rather than a visually similar Unicode symbol. Prices and stock
are sample text, not purchase configuration or an inventory data model.

Hidden categories were previewed after their textures loaded:
[Cores](shop-cores.jpg) and [Turrets](shop-turrets.jpg). These previews retain
the original Other tab outline because only content visibility was changed.
They demonstrate content appearance, not functioning tab selection.

## Reconstruct faithfully from the records

1. Select the requested screen and load its JSON only. Find node IDs in its
   catalog; each ID is a child-index chain captured during inspection. Names
   are not unique, so `FindFirstChild("UIStroke")` is insufficient for rebuilding.
2. Create every node by class, retaining names, sibling order and parent IDs.
   The root's parent is the target StarterGui. Keep the new screen disabled
   until reconstruction and visual checks finish. This reference does not
   authorize replacing another game's existing screens.
3. Decode typed values: UDim2 `x/y=[scale,offset]`; UDim `scale/offset`; Vector2
   `x/y`; Color3 float `r/g/b` (hex is a readable aid); Rect `min/max`; Font
   `family/weight/style`; EnumItem `value`; sequences preserve every keypoint
   time/value and NumberSequence envelope. `{type:"nil"}` means nil, not missing.
4. Apply canonical writable fields and attributes/tags. Preserve layout,
   rendering, input, localization, inset and visibility values. Resolve any
   Instance reference only after construction. Do not assign read-only
   Absolute*, TextBounds, ContentText, GuiState, IsLoaded, ClassName or engine
   identity/security fields. Do not blindly set every captured property.
5. Use FontFace rather than overwriting it with deprecated Font/FontSize;
   Color3 rather than legacy BrickColor aliases; TextWrapped rather than
   TextWrap; Archivable rather than lowercase aliases. Image and ImageContent
   are paired views of the same resource: use one canonical supported setter.
   Preserve ScreenInsets intentionally rather than resetting IgnoreGuiInset
   afterward. Check target Studio support for newer stroke/corner fields.
6. Reuse the captured asset IDs when the target experience has access to the
   supplied art. Preserve image tint, alpha, scale/slice/tile mode and cropping.
   If an asset cannot load, record the mismatch; a replacement is an adaptation.
7. Recreate the authored initial state first. Include the trade script only
   when its behavior is requested; runtime hides Trade at startup. Build reward,
   trade transaction and purchase logic separately with server validation.
8. Compare isolated desktop screenshots after assets load, at matching logical
   size, then check text, outlines, textures, card order and hidden sections.
   Test interaction and phone/gamepad layouts separately. This inspection did
   not run a playtest or establish cross-device/runtime correctness.

For a new game, keep the typography, layered borders, icon proportions,
patterned surfaces and motion character; replace domain labels/items and
implement a real state model. Reflow and readable minimum sizes are deliberate
adaptations. An exact visual match across arbitrary screens or unavailable
assets is not guaranteed by a property archive alone.

## API checks and scope limits

Checked current documentation alongside live values:
[UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke),
[UIGradient](https://create.roblox.com/docs/reference/engine/classes/UIGradient),
[ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui),
[UIListLayout](https://create.roblox.com/docs/reference/engine/classes/UIListLayout).
The live capture establishes which properties were readable in this Studio.
The JSON preserves legacy and computed fields for evidence, not as recommended APIs.

All three roots originally had Enabled=true, DisplayOrder=0,
ZIndexBehavior=Sibling, ClipToDeviceSafeArea=true and FullscreenExtension
compatibility. Their lifecycle and safe-area choices differ:

| Root | ResetOnSpawn | IgnoreGuiInset | ScreenInsets |
| --- | --- | --- | --- |
| YourRewardsUI! | true | false | CoreUISafeInsets |
| YourTradeUI! | false | true | DeviceSafeInsets |
| ScreenGui | true | false | CoreUISafeInsets |

Temporary
root/category visibility changes were restored. A complete recapture found
only 16 IsLoaded transitions after hidden textures loaded; no authored-property
differences. No scripts outside these three UIs were inspected, so external
game controllers and server systems remain unknown.
