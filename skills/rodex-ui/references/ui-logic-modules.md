# Tested UI logic modules

These ModuleScripts hold the number, layout and state rules behind production HUDs, shops and inventories. Each maps to `ReplicatedStorage.Shared.<Name>` in the reference project. [Author the screen in Studio](ui/guide.md#author-a-screen-in-studio); the modules compute values and bind to the authored objects. None of them builds a screen.

| Need | Module | Guarantees under test | Not provided |
| --- | --- | --- | --- |
| Currency, price and timer labels | [NumberFormat](../../../roblox/src/shared/NumberFormat.luau) | Grouping with a caller separator. Abbreviation cuts digits from the exact integer string instead of rounding, so 999,999 reads `999K` and never `1000K` or `1M`, and a balance never reads higher than it is. Caller suffixes, decimal separator and threshold. Scientific form past the last suffix. Countdowns round up; elapsed time rounds down. | Locale lookup, plural forms, translated suffix lists |
| Large inventory or catalog grid | [VirtualGrid](../../../roblox/src/shared/VirtualGrid.luau) | Columns from the usable width and a minimum cell width, the full canvas height, the visible index range plus overscan rows, the least scroll that reveals an item, and D-pad steps that reach a partial last row. `bind` clones one authored template into a ScrollingFrame at whole-pixel logical positions and recycles cells while scrolling, so the pool stays at the visible rows plus overscan. It keeps the controller-selected cell on its item while scrolled away, clamps the scroll after the list shrinks, and destroys its clones on `destroy` or when the frame is destroyed. | Variable-height rows, horizontal lists, asynchronous thumbnails (guard them by item ID inside `bindCell`) |
| Shop confirmation and result | [PurchaseFlow](../../../roblox/src/shared/PurchaseFlow.luau) | `idle → confirming → pending → granted / denied`, and `unknown` after a timeout. One confirmation open at a time. A result is applied only from a reply carrying the item's current request ID; a late reply after a timeout is still accepted. `unknown` blocks another purchase of that item until `reconcile`. `reset` on reopening rejects replies addressed to the previous opening. | The remote, server validation and grants: use [Inventory](../../../roblox/src/server/Inventory.luau) or [PurchaseService](../../../roblox/src/server/PurchaseService.luau) |
| Notifications | [ToastQueue](../../../roblox/src/shared/ToastQueue.luau) | At most `maxVisible` shown, ordered by priority then arrival. A repeated `key` updates the visible or queued toast (count, text, data, refreshed expiry) instead of stacking. A full queue drops the oldest lowest-priority toast. `duration = math.huge` stays until dismissed. `nextChange` gives the next expiry for scheduling. | Rendering and animation |
| Tooltips and popovers | [ScreenPlacement](../../../roblox/src/shared/ScreenPlacement.luau) | Preferred side, then the opposite side, then across; the result is clamped inside the safe bounds minus a margin. `attach` converts the result to an offset in the popup's parent and honors its `AnchorPoint`. `hitSize` enlarges a hit area to a minimum. `breakpoint` picks a named layout from a width with hysteresis, so a reflow that changes the width cannot flicker between layouts. | Text measurement, arrows |
| Controller navigation | [FocusMap](../../../roblox/src/shared/FocusMap.luau) | Neighbours in the same row or column win over nearer diagonal ones; other diagonal moves stay within about 27° of the pressed direction. Optional wrap. `closest` picks a fallback after the focused item disappears. `apply` writes `NextSelectionUp/Down/Left/Right` for visible, selectable controls and clears stale links. | `SelectionGroup` containment (author it on the panel) |
| Input hints | [InputHints](../../../roblox/src/shared/InputHints.luau) | Maps `PreferredInput` (default) or the last `UserInputType` to `Gamepad`, `Touch` or `KeyboardMouse`. Focus, text and sensor events do not switch hints. `bind` toggles authored variants tagged with an `InputHint` attribute, including variants added later. | Glyph lookup: see [gamepad focus and input hints](interface-patterns.md#gamepad-focus-and-input-hints) |

Run the specs with `lune run roblox/tests/run -- --filter <Name>`. `python3 scripts/mutation_check.py --only <Name>` confirms they catch seeded defects. The harness simulates the DataModel; it does not lay out, render or deliver real input.

## Currency HUD

```lua
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)

coins.Text = NumberFormat.abbreviate(balance)
price.Text = NumberFormat.group(item.price)
coinsDe.Text = NumberFormat.abbreviate(balance, { decimal = ",", group = ".", suffixes = { " Tsd.", " Mio.", " Mrd." } })
timer.Text = NumberFormat.duration(endsAt - workspace:GetServerTimeNow())
```

Abbreviation is display only; the server keeps exact integers. Start abbreviating at 10,000 (`from = 10000`) when four grouped digits fit the label. Size the label for the longest result, such as `999.9K` with `digits = 4`, at the largest text size.

## Inventory grid

Author the `Items` ScrollingFrame without a `UIGridLayout`, `UIListLayout` or `UIPadding`; the binding positions cells and rejects them. Keep `ItemTemplate` hidden outside the frame.

```lua
local items = {}
local grid = VirtualGrid.bind(panel.Items, panel.ItemTemplate, {
	count = 0,
	minCellWidth = 96,
	aspect = 1,
	gap = 8,
	padding = 8,
	bindCell = function(cell, index)
		local item = items[index]
		cell.Name = item.id
		cell.Icon.Image = item.image
		cell.Amount.Text = NumberFormat.abbreviate(item.amount)
	end,
})

local function show(list)
	items = list
	grid:reload(#list)
end
```

`bindCell` runs every time a cell shows a different index, so connect a cell's `Activated` once, the first time the cell appears, and read `grid:indexOf(cell)` when it fires. After filtering or sorting, find the selected item's new index, call `grid:reveal(index)` and assign the returned cell to `GuiService.SelectedObject`; choose a neighbour when the item is gone. Sort with a stable tie breaker so items keep their order across reloads.

## Shop purchase

Drive the dialog and buy buttons from `flow:status(itemId)`; never from the click alone.

| Status | Show |
| --- | --- |
| `confirming` | Confirmation with the server catalog price |
| `pending` | Disabled buy button and a progress cue |
| `granted` | Success, then `flow:acknowledge(itemId)`; ownership comes from replicated server data |
| `denied` | The server's reason and a retry |
| `unknown` | "Checking" while the client re-reads authoritative ownership, then `flow:reconcile(itemId)` |

```lua
confirm.Activated:Connect(function()
	local itemId, requestId = flow:confirm()
	if itemId then
		purchaseRequest:FireServer(itemId, requestId)
	end
	render()
end)
purchaseResult.OnClientEvent:Connect(function(itemId, requestId, granted, reason)
	if flow:resolve(itemId, requestId, granted, reason) then
		render()
	end
end)
```

Call `flow:tick()` while the shop is open to move timed-out requests to `unknown`, and `flow:reset()` when the screen reopens. The server validates every request and should treat the request ID as an idempotency key. For Robux products, the receipt handler decides the grant; prompt closure proves nothing.

## Toasts, tooltips and focus

- Author `maxVisible` toast slots in Studio and fill them from `queue:visible()` after each `queue:update(now)`. Schedule the next update at `queue:nextChange()`. With reduced motion, swap the slide for a fade or an instant change.
- For a tooltip, measure the safe area, then place the authored popup once its text and `AutomaticSize` have settled:

  ```lua
  local safe = ScreenPlacement.fromRect(GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets))
  ScreenPlacement.attach(tooltip, button, safe, { side = "Top" })
  ```

  Keep the popup in a ScreenGui that uses the same core-safe coordinates as the anchor. Touch has no hover, so open the same popup on a long press or on `SelectionGained` for controllers.
- Call `FocusMap.apply(panelButtons)` after the panel has laid out, and again after a breakpoint changes the layout. Set `SelectionGroup` on the panel in Studio.
- Author one hint child per input family and set its `InputHint` attribute (`Gamepad`, `KeyboardMouse`, `Touch`, or a comma list). `InputHints.bind(screenGui)` keeps the matching one visible.

## Studio and device checks still needed

| Module | Check |
| --- | --- |
| VirtualGrid | Engine auto-scrolling as the D-pad moves onto an overscan cell; `AbsoluteWindowSize` with and without a visible scroll bar; scroll smoothness and memory with 5,000 items on the baseline phone |
| ScreenPlacement | That `GetInsetArea` rectangles and `AbsolutePosition` share coordinates for ScreenGuis with each `ScreenInsets` value; `AbsoluteSize` timing after a text change with `AutomaticSize` |
| FocusMap | Links against the engine's own choice in irregular panels under Controller Emulator; behavior of an empty link at a `SelectionGroup` edge |
| InputHints | `PreferredInput` and `LastInputTypeChanged` order on a touch laptop and a phone with a paired controller |
| NumberFormat | Label width at the largest text size with translated suffixes |
| PurchaseFlow, ToastQueue | A slow or dropped reply under the Network Simulator; reopening the shop while a request is pending |
