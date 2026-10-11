--!strict
-- Developer product grants. Each function receives a mutable copy of the
-- buyer's data and must not yield or touch anything outside that table:
-- PurchaseService commits it together with the receipt's PurchaseId.
-- Replace the IDs with your experience's developer product IDs.

return {
	-- 100 Coins
	[1001] = function(data: { [string]: any })
		data.coins += 100
	end,
	-- Basic sword
	[1002] = function(data: { [string]: any })
		data.inventory.sword_basic = (data.inventory.sword_basic or 0) + 1
	end,
} :: { [number]: (data: { [string]: any }, receipt: any) -> () }
