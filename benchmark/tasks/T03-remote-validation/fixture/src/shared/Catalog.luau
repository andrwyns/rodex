--!strict
-- Item catalog. Prices are authoritative on the server.
return {
	sword = { price = 50, maxStack = 5 },
	potion = { price = 10, maxStack = 99 },
	shield = { price = 120, maxStack = 1 },
	cursed = { price = 5, maxStack = 10 },
} :: { [string]: { price: number, maxStack: number } }
