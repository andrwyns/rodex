--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local world = World.new({ project = "roblox" })
local Inventory = world:require("ServerScriptService.Server.Inventory")

local function make(maxDistinct)
	return Inventory.new({
		definitions = { potion = { maxStack = 10 }, sword = { maxStack = 1 }, gem = {} },
		catalog = { potion = { price = 25, currency = "coins" }, sword = { price = 100, currency = "coins" } },
		maxDistinct = maxDistinct,
	})
end

describe("Inventory", function()
	it("adds within stack limits and rejects unknown items and bad amounts", function()
		local inventory = make()
		local items = {}
		expect(inventory:add(items, "potion", 4)).toBe(true)
		expect(inventory:count(items, "potion")).toBe(4)
		local ok, reason = inventory:add(items, "potion", 7)
		expect(ok).toBe(false)
		expect(reason).toBe("stack full")
		expect(select(2, inventory:add(items, "cake", 1))).toBe("unknown item")
		for _, amount in { 0, -1, 1.5, 0 / 0, math.huge, 2 ^ 31, "3" } do
			expect(select(2, inventory:add(items, "gem", amount))).toBe("invalid amount")
		end
		expect(items.gem).toBeNil()
	end)

	it("enforces the distinct item cap but still stacks owned items", function()
		local inventory = make(2)
		local items = { potion = 1, gem = 1 }
		expect(select(2, inventory:add(items, "sword", 1))).toBe("inventory full")
		expect(inventory:add(items, "potion", 1)).toBe(true)
	end)

	it("removes items and clears empty entries", function()
		local inventory = make()
		local items = { potion = 3 }
		expect(select(2, inventory:remove(items, "potion", 4))).toBe("not enough")
		expect(inventory:remove(items, "potion", 3)).toBe(true)
		expect(items.potion).toBeNil()
	end)

	it("buys at the server price and changes nothing when a purchase fails", function()
		local inventory = make()
		local wallet = { coins = 120 }
		local items = {}
		expect(inventory:buy(wallet, items, "potion", 4)).toBe(true)
		expect(wallet.coins).toBe(20)
		expect(items.potion).toBe(4)
		expect(select(2, inventory:buy(wallet, items, "potion", 1))).toBe("not enough coins")
		expect(select(2, inventory:buy(wallet, items, "gem", 1))).toBe("not for sale")
		wallet.coins = 1000
		expect(select(2, inventory:buy(wallet, items, "potion", 7))).toBe("stack full")
		expect(select(2, inventory:buy({ coins = 0 / 0 }, {}, "potion", 1))).toBe("invalid balance")
		expect(select(2, inventory:buy({}, {}, "potion", 1))).toBe("invalid balance")
		expect(wallet.coins).toBe(1000)
		expect(items.potion).toBe(4)
	end)

	it("hands out copies, never the live table", function()
		local inventory = make()
		local items = { potion = 2 }
		local copy = inventory:snapshot(items)
		copy.potion = 99
		expect(items.potion).toBe(2)
	end)

	it("rejects catalogs that sell undefined items or fractional prices", function()
		expect(function()
			Inventory.new({ definitions = {}, catalog = { cake = { price = 1, currency = "coins" } } })
		end).toThrow("has no definition")
		expect(function()
			Inventory.new({ definitions = { cake = {} }, catalog = { cake = { price = 1.5, currency = "coins" } } })
		end).toThrow("whole number")
	end)
end)
