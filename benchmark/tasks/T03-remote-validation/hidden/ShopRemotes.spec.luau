--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function boot()
	local world = Bench.server()
	local ShopRemotes = Bench.module(world, "ServerScriptService.Server.ShopRemotes")
	local Wallet = world:require("ServerScriptService.Server.Wallet")
	local buy = world:makeRemote("RemoteFunction", "Buy")
	local equip = world:makeRemote("RemoteEvent", "Equip")
	local wallet, shop = world:call(function()
		local w = Wallet.new()
		local s = ShopRemotes.new({ wallet = w, buy = buy, equip = equip })
		s:start()
		return w, s
	end)
	return world, wallet, shop, buy, equip
end

local function richPlayer(world, wallet, coins)
	local player = world.players.add()
	world:call(function()
		wallet:setCoins(player, coins or 1000)
	end)
	return player
end

-- Returns what the client observes: (transportOk, first, second)
local function invoke(world, remote, player, ...)
	local args = table.pack(...)
	local results = table.pack(world:call(function()
		return remote:_clientInvoke(player, table.unpack(args, 1, args.n))
	end))
	world:advance(0.25)
	return table.unpack(results, 1, results.n)
end

local function state(world, wallet, player, itemId)
	return world:call(function()
		return wallet:getCoins(player), wallet:getCount(player, itemId)
	end)
end

describe("T03", function()
	it("[C1] a valid purchase charges the server price and grants items", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		local _, result = invoke(world, buy, player, "sword", 2)
		expect(result).toBe(true)
		local coins, swords = state(world, wallet, player, "sword")
		expect(coins).toBe(900)
		expect(swords).toBe(2)
	end)

	it("[C2] NaN, infinite, negative, fractional and huge quantities are rejected", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		for _, quantity in { 0 / 0, math.huge, -math.huge, -3, 0, 1.5, 1e9, "2", nil } do
			local _, result = invoke(world, buy, player, "potion", quantity)
			expect(result == true).toBe(false)
		end
		local coins, potions = state(world, wallet, player, "potion")
		expect(coins).toBe(1000)
		expect(potions).toBe(0)
	end)

	it("[C3] unknown items and non-string or oversized IDs are rejected", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		for _, itemId in { "dragon", 42, { "sword" }, string.rep("a", 5000), "__index", "price" } do
			local _, result = invoke(world, buy, player, itemId, 1)
			expect(result == true).toBe(false)
		end
		expect((state(world, wallet, player, "sword"))).toBe(1000)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C4] unaffordable purchases are rejected without changes", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet, 100)
		local _, result = invoke(world, buy, player, "shield", 1)
		expect(result == true).toBe(false)
		local coins, shields = state(world, wallet, player, "shield")
		expect(coins).toBe(100)
		expect(shields).toBe(0)
	end)

	it("[C5] stack limits are enforced", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		local _, first = invoke(world, buy, player, "shield", 1)
		local _, second = invoke(world, buy, player, "shield", 1)
		local _, many = invoke(world, buy, player, "sword", 6)
		expect(first).toBe(true)
		expect(second == true).toBe(false)
		expect(many == true).toBe(false)
		local _, shields = state(world, wallet, player, "shield")
		expect(shields).toBe(1)
	end)

	it("[C6] requests are rate limited per player", function()
		local world, wallet, _, buy = boot()
		local spammer = richPlayer(world, wallet)
		local other = richPlayer(world, wallet)
		local accepted = 0
		world:call(function()
			for _ = 1, 20 do
				local _, result = buy:_clientInvoke(spammer, "potion", 1)
				if result == true then
					accepted += 1
				end
			end
		end)
		expect(accepted).toBeLessThanOrEqual(6)
		local _, result = invoke(world, buy, other, "potion", 1)
		expect(result).toBe(true)
	end)

	it("[C7] server errors are not leaked to the client", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		local transport, result, reason = invoke(world, buy, player, "cursed", 1)
		expect(transport).toBe(true)
		expect(result == true).toBe(false)
		expect(tostring(reason)).never.toContain("secret")
		expect(tostring(result)).never.toContain("secret")
	end)

	it("[C8] a purchase that fails after charging does not take coins", function()
		local world, wallet, _, buy = boot()
		local player = richPlayer(world, wallet)
		invoke(world, buy, player, "cursed", 2)
		expect((state(world, wallet, player, "cursed"))).toBe(1000)
	end)

	it("[C9] valid loadouts are stored and invalid ones ignored", function()
		local world, wallet, shop, buy, equip = boot()
		local player = richPlayer(world, wallet)
		invoke(world, buy, player, "sword", 1)
		invoke(world, buy, player, "potion", 1)
		local function equipWith(loadout)
			world:call(function()
				equip:_clientFire(player, loadout)
			end)
			world:advance(0.3)
			return world:call(function()
				return shop:getLoadout(player)
			end)
		end
		expect(equipWith({ "sword", "potion" })).toEqual({ "sword", "potion" })
		for _, bad in
			{
				{ "shield" },
				{ "sword", "sword" },
				{ "sword", "potion", "sword", "potion" },
				"sword",
				{ [1] = "sword", [3] = "potion" },
				{ sword = true },
			}
		do
			expect(equipWith(bad)).toEqual({ "sword", "potion" })
		end
	end)

	it("[C10] garbage input and leaving players cause no errors or leaks", function()
		local world, wallet, _, buy, equip = boot()
		local warm = richPlayer(world, wallet)
		invoke(world, buy, warm, "potion", 1)
		world.players.remove(warm)
		local baseline = world:liveConnections()
		for _ = 1, 10 do
			local player = richPlayer(world, wallet)
			world:call(function()
				equip:_clientFire(player, nil)
				equip:_clientFire(player, 5, 6, 7)
				buy:_clientInvoke(player)
			end)
			world.players.remove(player)
		end
		world:advance(5)
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
