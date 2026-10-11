--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function boot()
	local world = Bench.server()
	local Inventory = Bench.module(world, "ServerScriptService.Server.Inventory")
	local equip = world:makeRemote("RemoteEvent", "Equip")
	local gift = world:makeRemote("RemoteFunction", "Gift")
	local inventory = world:call(function()
		local instance = Inventory.new({
			catalog = { sword = { giftable = true, maxStack = 10 }, badge = { giftable = false, maxStack = 1 } },
			equip = equip,
			gift = gift,
			giftDelay = 2,
		})
		instance:start()
		return instance
	end)
	return world, inventory, equip, gift
end

local function count(world, inventory, player, itemId)
	return world:call(function()
		return inventory:count(player, itemId or "sword")
	end)
end

local function give(world, inventory, player, itemId, amount)
	world:call(function()
		inventory:give(player, itemId, amount)
	end)
end

local function invoke(world, gift, player, ...)
	local args = table.pack(...)
	local _, ok = world:call(function()
		return gift:_clientInvoke(player, table.unpack(args, 1, args.n))
	end)
	return ok
end

describe("T07", function()
	it("[C1] give, count and equip work for owned items only", function()
		local world, inventory, equip = boot()
		local player = world.players.add()
		give(world, inventory, player, "sword", 3)
		expect(count(world, inventory, player)).toBe(3)
		world:call(function()
			equip:_clientFire(player, "badge")
		end)
		expect(world:call(function()
			return inventory:equipped(player)
		end)).toBeNil()
		world:call(function()
			equip:_clientFire(player, "sword")
		end)
		expect(world:call(function()
			return inventory:equipped(player)
		end)).toBe("sword")
	end)

	it("[C2] gifts leave the sender at once and arrive after giftDelay", function()
		local world, inventory, _, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 5)
		expect(invoke(world, gift, sender, receiver.UserId, "sword", 2)).toBe(true)
		expect(count(world, inventory, sender)).toBe(3)
		expect(count(world, inventory, receiver)).toBe(0)
		world:advance(1)
		expect(count(world, inventory, receiver)).toBe(0)
		world:advance(1.5)
		expect(count(world, inventory, receiver)).toBe(2)
	end)

	it("[C3] concurrent gifts cannot spend the same items twice", function()
		local world, inventory, _, gift = boot()
		local sender, first, second = world.players.add(), world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 5)
		local results = {}
		world:start(function()
			local _, ok = gift:_clientInvoke(sender, first.UserId, "sword", 5)
			results[1] = ok
		end)
		world:start(function()
			local _, ok = gift:_clientInvoke(sender, second.UserId, "sword", 5)
			results[2] = ok
		end)
		world:settle(10)
		local total = count(world, inventory, sender) + count(world, inventory, first) + count(world, inventory, second)
		expect(total).toBe(5)
		expect(count(world, inventory, sender)).toBeGreaterThanOrEqual(0)
		expect((results[1] == true and 1 or 0) + (results[2] == true and 1 or 0)).toBe(1)
	end)

	it("[C4] malformed counts and invalid items are rejected", function()
		local world, inventory, _, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 5)
		give(world, inventory, sender, "badge", 1)
		for _, args in
			{
				{ receiver.UserId, "sword", 0 / 0 },
				{ receiver.UserId, "sword", -2 },
				{ receiver.UserId, "sword", 1.5 },
				{ receiver.UserId, "sword", math.huge },
				{ receiver.UserId, "sword", "2" },
				{ receiver.UserId, "badge", 1 },
				{ receiver.UserId, "dragon", 1 },
				{ receiver.UserId, { "sword" }, 1 },
				{ tostring(receiver.UserId), "sword", 1 },
			}
		do
			expect(invoke(world, gift, sender, table.unpack(args)) == true).toBe(false)
			world:advance(1)
		end
		world:advance(5)
		expect(count(world, inventory, sender)).toBe(5)
		expect(count(world, inventory, sender, "badge")).toBe(1)
		expect(count(world, inventory, receiver)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C5] gifts to self or absent players are rejected", function()
		local world, inventory, _, gift = boot()
		local sender = world.players.add()
		give(world, inventory, sender, "sword", 5)
		expect(invoke(world, gift, sender, sender.UserId, "sword", 1) == true).toBe(false)
		world:advance(1)
		expect(invoke(world, gift, sender, 987654, "sword", 1) == true).toBe(false)
		world:advance(5)
		expect(count(world, inventory, sender)).toBe(5)
	end)

	it("[C6] undeliverable gifts return to the sender", function()
		local world, inventory, _, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 5)
		expect(invoke(world, gift, sender, receiver.UserId, "sword", 3)).toBe(true)
		world:advance(0.5)
		world.players.remove(receiver)
		world:advance(5)
		expect(count(world, inventory, sender)).toBe(5)
	end)

	it("[C7] gifting away an equipped item unequips it", function()
		local world, inventory, equip, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 2)
		world:call(function()
			equip:_clientFire(sender, "sword")
		end)
		expect(invoke(world, gift, sender, receiver.UserId, "sword", 2)).toBe(true)
		world:advance(3)
		expect(world:call(function()
			return inventory:equipped(sender)
		end)).toBeNil()
	end)

	it("[C8] receiver stack limits are respected", function()
		local world, inventory, _, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 10)
		give(world, inventory, receiver, "sword", 8)
		expect(invoke(world, gift, sender, receiver.UserId, "sword", 3) == true).toBe(false)
		world:advance(5)
		expect(count(world, inventory, receiver)).toBe(8)
		expect(count(world, inventory, sender)).toBe(10)
	end)

	it("[C9] gift requests are rate limited", function()
		local world, inventory, _, gift = boot()
		local sender, receiver = world.players.add(), world.players.add()
		give(world, inventory, sender, "sword", 10)
		local accepted = 0
		world:call(function()
			for _ = 1, 10 do
				local _, ok = gift:_clientInvoke(sender, receiver.UserId, "sword", 1)
				if ok == true then
					accepted += 1
				end
			end
		end)
		world:settle(10)
		expect(accepted).toBeGreaterThan(0)
		expect(accepted).toBeLessThanOrEqual(3)
		expect(count(world, inventory, sender) + count(world, inventory, receiver)).toBe(10)
	end)

	it("[C10] leaving players cause no errors or leaks", function()
		local world, inventory, equip, gift = boot()
		local warm = world.players.add()
		world.players.remove(warm)
		world:settle(5)
		local baseline = world:liveConnections()
		for _ = 1, 10 do
			local sender, receiver = world.players.add(), world.players.add()
			give(world, inventory, sender, "sword", 2)
			world:call(function()
				equip:_clientFire(sender, "sword")
				gift:_clientInvoke(sender, receiver.UserId, "sword", 1)
			end)
			world.players.remove(sender)
			world.players.remove(receiver)
		end
		world:settle(10)
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
