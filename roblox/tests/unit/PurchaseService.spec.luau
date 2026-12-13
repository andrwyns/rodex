--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local NotProcessedYet = roblox.Enum.ProductPurchaseDecision.NotProcessedYet
local STORE = "PlayerData_v1/global"
local COINS = 1001

local function server(shared, historyLimit, onGranted)
	local world =
		World.new({ project = "roblox", scheduler = shared and shared.scheduler, backend = shared and shared.backend })
	local PlayerDataStore = world:require("ServerScriptService.Server.PlayerDataStore")
	local PurchaseService = world:require("ServerScriptService.Server.PurchaseService")
	local playerData, purchases = world:call(function()
		local data = PlayerDataStore.new({
			storeName = "PlayerData_v1",
			template = { coins = 0, inventory = {}, purchaseHistory = {} },
			autosaveInterval = 30,
			lockExpiry = 120,
			maxRequestAttempts = 2,
		})
		data:start()
		local service = PurchaseService.new({
			playerData = data,
			products = {
				[COINS] = function(profileData)
					profileData.coins += 100
				end,
				[2002] = function()
					error("grant bug")
				end,
			},
			profileTimeout = 20,
			historyLimit = historyLimit,
			onGranted = onGranted,
		})
		service:start()
		return data, service
	end)
	return world, playerData, purchases
end

local function receipt(userId, purchaseId, productId)
	return {
		PurchaseId = purchaseId,
		PlayerId = userId,
		ProductId = productId or COINS,
		CurrencySpent = 10,
		PlaceIdWherePurchased = 1000,
	}
end

local function coinsInStore(world, userId)
	local record = world.backend:peek(STORE, "player_" .. userId)
	return record and record.data.coins
end

describe("PurchaseService", function()
	it("installs ProcessReceipt exactly once", function()
		local world = server()
		expect(world:receiptAssignments()).toBe(1)
	end)

	it("grants, records the PurchaseId durably, then returns PurchaseGranted", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 1 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(1, "p-1"))).toBe(Granted)
		expect(coinsInStore(world, 1)).toBe(100)
		local history = world.backend:peek(STORE, "player_1").data.purchaseHistory
		expect(history).toContain("p-1")
		expect(playerData:getProfile(player).Data.coins).toBe(100)
	end)

	it("does not grant twice when the same receipt is delivered again", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 2 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(2, "p-2"))).toBe(Granted)
		expect(world:deliverReceipt(receipt(2, "p-2"))).toBe(Granted)
		expect(playerData:getProfile(player).Data.coins).toBe(100)
		expect(coinsInStore(world, 2)).toBe(100)
	end)

	it("recognizes an old purchase after more than 200 purchases and a server change", function()
		local world = server()
		local ids = {}
		for i = 1, 200 do
			table.insert(ids, "p-" .. i)
		end
		world.backend:put(STORE, "player_12", { schema = 1, data = { coins = 20000, purchaseHistory = ids } })
		local player = world.players.add({ UserId = 12 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(12, "p-201"))).toBe(Granted)
		world.players.remove(player)
		world:settle(5)
		local nextWorld = server(world)
		nextWorld.players.add({ UserId = 12 })
		nextWorld:settle(5)
		expect(nextWorld:deliverReceipt(receipt(12, "p-1"))).toBe(Granted)
		expect(coinsInStore(nextWorld, 12)).toBe(20100)
	end)

	it("keeps known receipts and defers new grants when a configured history capacity is full", function()
		local world = server(nil, 1)
		world.players.add({ UserId = 13 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(13, "first"))).toBe(Granted)
		expect(world:deliverReceipt(receipt(13, "second"))).toBe(NotProcessedYet)
		expect(world:deliverReceipt(receipt(13, "first"))).toBe(Granted)
		expect(coinsInStore(world, 13)).toBe(100)
	end)

	it("handles two overlapping deliveries of one receipt with a single grant", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 3 })
		world:settle(5)
		world.backend.latency = 1
		local service = world.game:GetService("MarketplaceService")
		local decisions = {}
		for index = 1, 2 do
			world:start(function()
				decisions[index] = service.ProcessReceipt(receipt(3, "p-3"))
			end)
		end
		world:settle(30)
		expect(decisions[1]).toBe(Granted)
		expect(decisions[2]).toBe(Granted)
		expect(playerData:getProfile(player).Data.coins).toBe(100)
	end)

	it("returns NotProcessedYet when the save fails and grants only once after recovery", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 4 })
		world:settle(5)
		world.backend:failWhile(function()
			return true
		end)
		expect(world:deliverReceipt(receipt(4, "p-4"))).toBe(NotProcessedYet)
		expect(coinsInStore(world, 4)).toBe(0)
		world.backend:clearFaults()
		expect(world:deliverReceipt(receipt(4, "p-4"))).toBe(Granted)
		expect(playerData:getProfile(player).Data.coins).toBe(100)
		expect(coinsInStore(world, 4)).toBe(100)
	end)

	it("returns NotProcessedYet when the buyer is not in this server", function()
		local world = server()
		expect(world:deliverReceipt(receipt(5, "p-5"))).toBe(NotProcessedYet)
	end)

	it("waits for a profile that is still loading", function()
		local world, playerData = server()
		world.backend.latency = 3
		local player = world.players.add({ UserId = 6 })
		expect(world:deliverReceipt(receipt(6, "p-6"))).toBe(Granted)
		expect(playerData:getProfile(player).Data.coins).toBe(100)
	end)

	it("leaves unknown products unresolved without changing data", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 7 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(7, "p-7", 424242))).toBe(NotProcessedYet)
		expect(playerData:getProfile(player).Data.coins).toBe(0)
	end)

	it("leaves data unchanged when a grant function errors", function()
		local world, playerData = server()
		local player = world.players.add({ UserId = 8 })
		world:settle(5)
		expect(world:deliverReceipt(receipt(8, "p-8", 2002))).toBe(NotProcessedYet)
		expect(#playerData:getProfile(player).Data.purchaseHistory).toBe(0)
	end)

	it("grants once on a new server after a crash that lost the unsaved grant", function()
		local serverA = server()
		local playerA = serverA.players.add({ UserId = 9 })
		serverA:settle(5)
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		expect(serverA:deliverReceipt(receipt(9, "p-9"))).toBe(NotProcessedYet)
		serverA.backend:clearFaults()
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		serverA:advance(130)
		local serverB, dataB = server(serverA)
		local playerB = serverB.players.add({ UserId = 9 })
		serverB:settle(30)
		expect(serverB:deliverReceipt(receipt(9, "p-9"))).toBe(Granted)
		expect(serverB:deliverReceipt(receipt(9, "p-9"))).toBe(Granted)
		expect(dataB:getProfile(playerB).Data.coins).toBe(100)
		expect(coinsInStore(serverB, 9)).toBe(100)
		expect(playerA).never.toBeNil()
	end)

	it("calls onGranted once per durable grant, never for a failed save or a repeat delivery", function()
		local granted = {}
		local world = server(nil, nil, function(player, grantedReceipt)
			table.insert(granted, { player = player, id = grantedReceipt.PurchaseId })
			error("hook bug")
		end)
		local player = world.players.add({ UserId = 14 })
		world:settle(5)
		world.backend:failWhile(function()
			return true
		end)
		expect(world:deliverReceipt(receipt(14, "g-1"))).toBe(NotProcessedYet)
		expect(#granted).toBe(0)
		world.backend:clearFaults()
		expect(world:deliverReceipt(receipt(14, "g-1"))).toBe(Granted)
		expect(world:deliverReceipt(receipt(14, "g-1"))).toBe(Granted)
		world.backend.latency = 1
		local service = world.game:GetService("MarketplaceService")
		local decisions = {}
		for index = 1, 2 do
			world:start(function()
				decisions[index] = service.ProcessReceipt(receipt(14, "g-2"))
			end)
		end
		world:settle(30)
		expect(decisions[1]).toBe(Granted)
		expect(decisions[2]).toBe(Granted)
		expect(#granted).toBe(2)
		expect(granted[1].player).toBe(player)
		expect(granted[1].id).toBe("g-1")
		expect(granted[2].id).toBe("g-2")
		expect(world:warningsMatching("onGranted failed")).toBe(2)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
