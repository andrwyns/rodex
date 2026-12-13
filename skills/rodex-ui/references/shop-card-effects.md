# Shop card feedback and item reveals

Use these effects when a player can inspect an item or choose between cards. In a grid, keep the button and layout slot fixed. Center a child Frame containing the artwork and animate that Frame. Reserve 4% clearance around the art for its hover scale. Put the item's name, price and ownership state in ordinary labels that remain legible throughout the reveal.

## Bind an existing card

The [ShopCardEffects ModuleScript](../../../roblox/src/shared/ShopCardEffects.luau) maps to `ReplicatedStorage.Shared.ShopCardEffects` in the reference project. From a LocalScript, bind once while the card is mounted. A dedicated visual Frame should contain the art directly or in a content child. Put lists, grids and padding in that content child so they cannot move the sheen.

```luau
local effects = require(game:GetService("ReplicatedStorage").Shared.ShopCardEffects)
local effect = effects.bind(cardButton, cardButton.Visual, Color3.fromRGB(104, 229, 192))
effect:reveal() -- After the new item art and labels are ready.
```

The pointer or navigator highlights the rim and scales the visual to 103.5%. Pressing compresses it to 96%. An item reveal starts at 89% and runs one diagonal sweep across the card in 480 ms. The accent color belongs to the caller. Use one accent for a collection, or pair a rarity accent with a readable rarity label.

The binding watches the button's engine-provided interaction state for mouse and touch. Navigator selection gets the same highlight. Keep the action on `cardButton.Activated`. If the card opens a purchase flow, display its outcome only when the purchase system reports one; [PurchaseFlow](ui-logic-modules.md#shop-purchase) holds those states. [GuiObject.GuiState](https://create.roblox.com/docs/reference/engine/classes/GuiObject#GuiState) · [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Activated)

With Reduce Motion enabled, the scale stays at its authored value. The rim changes immediately, and reveal shows the updated item without a sweep. Changing the preference during a reveal settles it immediately. [GuiService.ReducedMotionEnabled](https://create.roblox.com/docs/reference/engine/classes/GuiService#ReducedMotionEnabled)

The effect owns one scale, stroke and sweep tween per mounted visual. It cancels its previous tween before replacement. Call `effect:destroy()` when returning a card to a pool or replacing its view. This removes the decoration, restores an authored UIScale and disconnects the binding. Destroying the button or visual also releases it. [TweenBase.Cancel](https://create.roblox.com/docs/reference/engine/classes/TweenBase#Cancel)

## Give the item a soft halo

Use a halo to light the space immediately around a featured item. The card rim communicates interaction across the whole card. The halo stays centered on the item and takes its color from the selected specimen.

```luau
local halo, tintHalo = effects.createItemGlow()
halo.Position = artwork.Position -- Both anchors are centered, with the same parent.
halo.Size = UDim2.fromOffset(146, 146) -- The demo crystal spans 85 px on its diagonal.
halo.ZIndex = artwork.ZIndex - 1
halo.Parent = artwork.Parent
tintHalo(item.lightColor)
```

Nine overlapping round Frames build up opacity toward the center. The faint outer edges leave the dark card visible beyond the artwork. Call `tintHalo` whenever the item changes. The demo switches the halo from sea green to warm amber with the crystal facets. Destroying the halo or its parent removes all nine layers. For a large grid, measure on the target device before applying a layered halo to every tile.

## Try the specimen card in Studio

The scripted specimen is a standalone effects demo. For a shop screen, [author the card in Studio](ui/guide.md#author-a-screen-in-studio) and bind the existing button and visual frame as above.

1. In a local test place, put the ModuleScript at the path above. Put the [demo source](shop-card-demo.luau) in a LocalScript inside StarterPlayerScripts and press Play.
2. Hover, hold, release outside the button, then click it. The specimen switches between Tide quartz and Ember quartz on activation. Press repeatedly to restart the reveal and check that the latest specimen stays visible.
3. Select iPhone 17 Pro in Device Simulator. Tap the card, then hold and release on the card. On a separate attempt, drag off before releasing to check cancellation.
4. Select Xbox One in Device Simulator and open Controller Emulator. On the Xbox diagram, press View to select the card. Check the focus ring before pressing A. Press A twice with a pause between presses so you can see both item colors.
5. Enable Reduce Motion in Roblox settings and repeat. The item and focus ring should update immediately while the visual stays at its original size. Destroy the demo ScreenGui during a reveal to check teardown.

The demo uses native UI shapes and local preview data. Run the [behavior tests](../../../roblox/tests/unit/ShopCardEffects.spec.luau) with `lune run roblox/tests/run -- --filter ShopCardEffects`. They exercise state transitions and tween endpoints in the simulated DataModel. Use Studio to judge the artwork, movement and actual input route.

In a single-client Studio Play check on December 1, 2026, mouse hover reached 1.035 scale with 0.16 rim transparency. Holding the button reached 0.96 scale with an opaque rim. Release changed Tide quartz to Ember quartz and retinted the halo. Leaving restored scale 1 and a transparent rim. The hit target measured 224 × 206 throughout. On the return click, the gradient crossed from −1.2 to +1.2. The demo ScreenGui persists across respawns because its owner runs once in StarterPlayerScripts.

### Touch and controller results

| Studio input | Before activation | On release |
| --- | --- | --- |
| iPhone 17 Pro, landscape | Holding kept the current specimen and brought the card to 0.96 scale with an opaque rim. | Each of two releases fired one `Activated` event with `UserInputType.Touch`. The card returned to scale 1 and the rim faded out. |
| Xbox One, Xbox Controller Emulator | View focused the card and lit the rim at 0.16 transparency and 1.035 scale. The specimen stayed Tide quartz. | Each of two A presses fired one `Activated` event with `Gamepad1` and `ButtonA`. Focus and its rim stayed on the card. |

On both runs, the first activation changed all nine halo layers from mint (`#9DFCD7`) to amber (`#FFCF97`). The second restored mint. The reveal gradient traveled from −1.2 to +1.2 each time. These were single-client Studio runs. Physical hardware was outside the test.

To check an integration, temporarily log `input.UserInputType.Name` and `input.KeyCode.Name` from the first argument of `button.Activated`. Count one event per completed tap or A press. A keyboard event carrying the `ButtonA` key code does not verify the gamepad route. [Roblox Controller Emulator](https://create.roblox.com/docs/studio/controller-emulator)
