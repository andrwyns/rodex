--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local NotProcessedYet = roblox.Enum.ProductPurchaseDecision.NotProcessedYet

local function boot(shared)
	local world = Bench.server(shared)
	local PlayerData = world:require("ServerScriptService.Server.PlayerData")
	local Receipts = Bench.module(world, "ServerScriptService.Server.Receipts")
	local playerData = world:call(function()
		local data = PlayerData.new({ storeName = "PlayerData", template = { coins = 0, inventory = {} } })
		data:start()
		local receipts = Receipts.new({
			playerData = data,
			products = {
				[1001] = function(d)
					d.coins += 100
				end,
				[2002] = function()
					error("grant bug")
				end,
			},
		})
		receipts:start()
		return data
	end)
	return world, playerData
end

local function receipt(userId, purchaseId, productId)
	return {
		PurchaseId = purchaseId,
		PlayerId = userId,
		ProductId = productId or 1001,
		CurrencySpent = 10,
		PlaceIdWherePurchased = 1000,
	}
end

local function coins(world, playerData, player)
	return world:call(function()
		local data = playerData:get(player)
		return data and data.coins
	end)
end

-- Coins as stored: load the player on a fresh server after this one releases them.
local function storedCoins(world, userId, player)
	if player then
		world.players.remove(player)
		world:settle(60)
	end
	local verify, verifyData = boot(world)
	local check = verify.players.add({ UserId = userId })
	verify:settle(200)
	local value = coins(verify, verifyData, check)
	-- Release the verification session so later servers can load the player.
	verify.players.remove(check)
	verify:settle(60)
	return value
end

describe("T05", function()
	it("[C1] a purchase is granted, saved and acknowledged", function()
		local world, playerData = boot()
		local player = world.players.add({ UserId = 1 })
		world:settle(10)
		expect(world:deliverReceipt(receipt(1, "a1"))).toBe(Granted)
		expect(coins(world, playerData, player)).toBe(100)
		expect(storedCoins(world, 1, player)).toBe(100)
	end)

	it("[C2] repeated deliveries do not grant again", function()
		local world, playerData = boot()
		local player = world.players.add({ UserId = 2 })
		world:settle(10)
		for _ = 1, 3 do
			expect(world:deliverReceipt(receipt(2, "b1"))).toBe(Granted)
		end
		expect(coins(world, playerData, player)).toBe(100)
		expect(storedCoins(world, 2, player)).toBe(100)
		local again, againData = boot(world)
		local rejoined = again.players.add({ UserId = 2 })
		again:settle(200)
		expect(again:deliverReceipt(receipt(2, "b1"))).toBe(Granted)
		expect(coins(again, againData, rejoined)).toBe(100)
	end)

	it("[C3] overlapping deliveries grant once", function()
		local world, playerData = boot()
		local player = world.players.add({ UserId = 3 })
		world:settle(10)
		world.backend.latency = 1
		local callback = world.game:GetService("MarketplaceService").ProcessReceipt
		local decisions = {}
		for index = 1, 3 do
			world:start(function()
				decisions[index] = callback(receipt(3, "c1"))
			end)
		end
		world:settle(60)
		expect(coins(world, playerData, player)).toBe(100)
		for index = 1, 3 do
			expect(decisions[index] == Granted or decisions[index] == NotProcessedYet).toBe(true)
		end
	end)

	it("[C4] failed saves are not acknowledged and recover without double grants", function()
		local world, playerData = boot()
		local player = world.players.add({ UserId = 4 })
		world:settle(10)
		world.backend:failWhile(function()
			return true
		end)
		expect(world:deliverReceipt(receipt(4, "d1"))).toBe(NotProcessedYet)
		world.backend:clearFaults()
		expect(world:deliverReceipt(receipt(4, "d1"))).toBe(Granted)
		expect(coins(world, playerData, player)).toBe(100)
		expect(storedCoins(world, 4, player)).toBe(100)
	end)

	it("[C5] receipts for absent players stay unresolved", function()
		local world = boot()
		expect(world:deliverReceipt(receipt(5, "e1"))).toBe(NotProcessedYet)
	end)

	it("[C6] receipts wait for data that is still loading", function()
		local world, playerData = boot()
		world.backend.latency = 3
		local player = world.players.add({ UserId = 6 })
		expect(world:deliverReceipt(receipt(6, "f1"))).toBe(Granted)
		expect(coins(world, playerData, player)).toBe(100)
	end)

	it("[C7] unknown products and failing grants are not acknowledged", function()
		local world, playerData = boot()
		local player = world.players.add({ UserId = 7 })
		world:settle(10)
		expect(world:deliverReceipt(receipt(7, "g1", 999999))).toBe(NotProcessedYet)
		expect(world:deliverReceipt(receipt(7, "g2", 2002))).toBe(NotProcessedYet)
		expect(coins(world, playerData, player)).toBe(0)
	end)

	it("[C8] crash before save: the next server grants exactly once", function()
		local serverA = boot()
		serverA.players.add({ UserId = 8 })
		serverA:settle(10)
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		expect(serverA:deliverReceipt(receipt(8, "h1"))).toBe(NotProcessedYet)
		serverA:advance(200)
		local serverB, dataB = boot(serverA)
		local player = serverB.players.add({ UserId = 8 })
		serverB:settle(300)
		expect(serverB:deliverReceipt(receipt(8, "h1"))).toBe(Granted)
		expect(serverB:deliverReceipt(receipt(8, "h1"))).toBe(Granted)
		expect(coins(serverB, dataB, player)).toBe(100)
	end)

	it("[C9] installs exactly one ProcessReceipt callback", function()
		local world = boot()
		expect(world:receiptAssignments()).toBe(1)
	end)
end)
