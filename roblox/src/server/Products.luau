--!strict

return {
	[1001] = function(data: { [string]: any })
		data.coins += 100
	end,
	[1002] = function(data: { [string]: any })
		data.inventory.sword_basic = (data.inventory.sword_basic or 0) + 1
	end,
} :: { [number]: (data: { [string]: any }, receipt: any) -> () }
