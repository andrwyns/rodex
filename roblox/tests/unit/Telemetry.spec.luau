--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Enum = roblox.Enum
local Granted = Enum.ProductPurchaseDecision.PurchaseGranted
local NotProcessedYet = Enum.ProductPurchaseDecision.NotProcessedYet
local METHODS = { "LogEconomyEvent", "LogOnboardingFunnelStepEvent", "LogFunnelStepEvent", "LogCustomEvent" }

local function fakeAnalytics(world)
	local fake = { calls = {}, fail = false, yield = 0 }
	for _, method in METHODS do
		fake[method] = function(self, ...)
			assert(self == fake, "called without the service as self")
			if fake.yield > 0 then
				world.scheduler.task.wait(fake.yield)
			end
			if fake.fail then
				error("analytics unavailable")
			end
			table.insert(fake.calls, { method = method, args = table.pack(...) })
		end
	end
	return fake
end

local function setup(options)
	local world = World.new({ project = "roblox" })
	local Telemetry = world:require("ServerScriptService.Server.Telemetry")
	local fake = fakeAnalytics(world)
	local config = table.clone(options or {})
	config.analytics = fake
	local player = world.players.add({ UserId = 41 })
	local telemetry = world:call(function()
		return Telemetry.new(config)
	end)
	return world, telemetry, fake, player, Telemetry
end

local function dataStore(world)
	local PlayerDataStore = world:require("ServerScriptService.Server.PlayerDataStore")
	return world:call(function()
		local store = PlayerDataStore.new({
			storeName = "PlayerData_v1",
			template = { coins = 0, inventory = {}, purchaseHistory = {} },
			autosaveInterval = 30,
			lockExpiry = 120,
			maxRequestAttempts = 2,
		})
		store:start()
		return store
	end)
end

describe("Telemetry economy events", function()
	it("logs sources and sinks with the documented argument order", function()
		local _, telemetry, fake, player = setup()
		expect(telemetry:source(player, "Coins", 50, 50, Enum.AnalyticsEconomyTransactionType.Gameplay)).toBe(true)
		expect(
			telemetry:sink(
				player,
				"Coins",
				30,
				20,
				"Shop",
				"DoubleJumpUpgrade",
				{ "Category - Movement", nil, "Level - 10" }
			)
		).toBe(true)
		expect(#fake.calls).toBe(2)
		local source = fake.calls[1].args
		expect(fake.calls[1].method).toBe("LogEconomyEvent")
		expect(source[1]).toBe(player)
		expect(source[2]).toBe(Enum.AnalyticsEconomyFlowType.Source)
		expect(source[3]).toBe("Coins")
		expect(source[4]).toBe(50)
		expect(source[5]).toBe(50)
		expect(source[6]).toBe("Gameplay")
		expect(source[7]).toBeNil()
		expect(source[8]).toBeNil()
		local sink = fake.calls[2].args
		expect(sink[2]).toBe(Enum.AnalyticsEconomyFlowType.Sink)
		expect(sink[6]).toBe("Shop")
		expect(sink[7]).toBe("DoubleJumpUpgrade")
		expect(sink[8]).toEqual({ CustomField01 = "Category - Movement", CustomField03 = "Level - 10" })
		expect(telemetry:counters().sent).toBe(2)
	end)

	it("rejects invalid amounts, balances, names, flows and fields without calling the engine", function()
		local _, telemetry, fake, player = setup()
		local bad = {
			{ "Coins", 0, 10, "Gameplay" },
			{ "Coins", -5, 10, "Gameplay" },
			{ "Coins", 0 / 0, 10, "Gameplay" },
			{ "Coins", math.huge, 10, "Gameplay" },
			{ "Coins", 5, -0.5, "Gameplay" },
			{ "Coins", 5, 0 / 0, "Gameplay" },
			{ "Coins", 5, math.huge, "Gameplay" },
			{ "", 5, 10, "Gameplay" },
			{ string.rep("c", 51), 5, 10, "Gameplay" },
			{ "Coins\n", 5, 10, "Gameplay" },
			{ "Coins", 5, 10, "" },
			{ "Coins", 5, 10, Enum.KeyCode.A },
			{ "Coins", 5, 10, "Gameplay", "" },
			{ "Coins", 5, 10, "Gameplay", nil, { [4] = "x" } },
			{ "Coins", 5, 10, "Gameplay", nil, { Class = "Mage" } },
			{ "Coins", 5, 10, "Gameplay", nil, { {} } },
			{ "Coins", 5, 10, "Gameplay", nil, { 0 / 0 } },
			{ "Coins", 5, 10, "Gameplay", nil, { "" } },
			{ "Coins", 5, 10, "Gameplay", nil, { string.rep("f", 51) } },
			{ "Coins", 5, 10, "Gameplay", nil, "Mage" },
		}
		for _, case in bad do
			expect(telemetry:source(player, table.unpack(case, 1, 6))).toBe(false)
		end
		expect(select(2, telemetry:sink(player, "Coins", 5, 10, Enum.AnalyticsEconomyTransactionType.IAP))).toBe(
			"transaction type does not match flow"
		)
		expect(telemetry:sink(player, "Coins", 5, 10, "TimedReward")).toBe(false)
		expect(telemetry:sink(player, "Coins", 5, 10, "Onboarding")).toBe(false)
		expect(telemetry:source(player, "Coins", 5, 10, "ContextualPurchase")).toBe(false)
		expect(telemetry:source({ UserId = 1 }, "Coins", 5, 10, "Gameplay")).toBe(false)
		expect(#fake.calls).toBe(0)
		expect(telemetry:counters().invalid).toBe(#bad + 5)
		expect(telemetry:source(player, "Coins", 5, 0, "Shop", nil, { 3, true })).toBe(true)
		expect(fake.calls[1].args[8]).toEqual({ CustomField01 = "3", CustomField02 = "true" })
	end)

	it("drops events for a player who already left", function()
		local world, telemetry, fake, player = setup()
		world.players.remove(player)
		expect(select(2, telemetry:source(player, "Coins", 5, 10, "Gameplay"))).toBe("player left")
		expect(telemetry:event(player, "Quit")).toBe(false)
		expect(telemetry:onboardingStep(player, 1)).toBe(false)
		expect(telemetry:counters().inactive).toBe(3)
		expect(#fake.calls).toBe(0)
	end)

	it("caps currencies and transaction types and strips SKUs past the cap", function()
		local _, telemetry, fake, player = setup({ maxCurrencies = 2, maxTransactionTypes = 2, maxSkus = 1 })
		expect(telemetry:source(player, "Coins", 1, 1, "Gameplay")).toBe(true)
		expect(telemetry:source(player, "Gems", 1, 1, "Gameplay")).toBe(true)
		expect(select(2, telemetry:source(player, "Gold", 1, 1, "Gameplay"))).toBe("cardinality cap")
		expect(telemetry:sink(player, "Coins", 1, 0, "Shop", "Potion")).toBe(true)
		expect(telemetry:source(player, "Coins", 1, 1, "Quest")).toBe(false)
		expect(telemetry:sink(player, "Gems", 1, 0, "Shop", "Sword")).toBe(true)
		expect(telemetry:sink(player, "Gems", 1, 0, "Shop", "Potion")).toBe(true)
		expect(telemetry:counters().cardinality).toBe(2)
		expect(telemetry:counters().skuStripped).toBe(1)
		expect(fake.calls[4].args[7]).toBeNil()
		expect(fake.calls[4].args[3]).toBe("Gems")
		expect(fake.calls[5].args[7]).toBe("Potion")
	end)
end)

describe("Telemetry custom events", function()
	it("logs counters and values and caps event names", function()
		local _, telemetry, fake, player = setup({ maxEventNames = 2 })
		expect(telemetry:event(player, "MissionStarted")).toBe(true)
		expect(telemetry:event(player, "MissionCompletedDuration", 120, { "Map - Desert" })).toBe(true)
		expect(telemetry:event(player, "MissionStarted")).toBe(true)
		expect(select(2, telemetry:event(player, "ZombieKilled"))).toBe("cardinality cap")
		expect(telemetry:event(player, "Mission", 0 / 0)).toBe(false)
		expect(telemetry:event(player, "")).toBe(false)
		expect(#fake.calls).toBe(3)
		expect(fake.calls[1].method).toBe("LogCustomEvent")
		expect(fake.calls[1].args[2]).toBe("MissionStarted")
		expect(fake.calls[1].args[3]).toBe(1)
		expect(fake.calls[2].args[3]).toBe(120)
		expect(fake.calls[2].args[4]).toEqual({ CustomField01 = "Map - Desert" })
		local counters = telemetry:counters()
		expect(counters.cardinality).toBe(1)
		expect(counters.invalid).toBe(2)
	end)

	it("strips custom fields once the combination cap is reached but keeps the event", function()
		local _, telemetry, fake, player = setup({ maxFieldCombinations = 1 })
		expect(telemetry:event(player, "Harvest", 1, { "Plant - Turnip" })).toBe(true)
		expect(telemetry:event(player, "Harvest", 1, { "Plant - Turnip" })).toBe(true)
		expect(telemetry:event(player, "Harvest", 1, { "Plant - Cabbage" })).toBe(true)
		expect(fake.calls[2].args[4]).toEqual({ CustomField01 = "Plant - Turnip" })
		expect(fake.calls[3].args[4]).toBeNil()
		expect(telemetry:counters().fieldsStripped).toBe(1)
	end)

	it("drops names and field values that identify the player", function()
		local world, telemetry, fake = setup()
		local player = world.players.add({ UserId = 1234567, Name = "SkyBuilder" })
		world.instances.stateOf(player).props.DisplayName = "Skye"
		expect(telemetry:event(player, "Visit", 1, { "Host - skybuilder" })).toBe(false)
		expect(telemetry:event(player, "Skye_Joined")).toBe(false)
		expect(telemetry:event(player, "Visit", 1, { "User 1234567" })).toBe(false)
		expect(telemetry:sink(player, "Coins", 1, 0, "Shop", "Gift for SkyBuilder")).toBe(false)
		expect(telemetry:onboardingStep(player, 1, "Met Skye")).toBe(false)
		expect(telemetry:counters().privacy).toBe(5)
		expect(#fake.calls).toBe(0)
		expect(telemetry:event(player, "Visit", 1, { "Level - 12" })).toBe(true)
		local openWorld, open = setup({ privacyGuard = false })
		local other = openWorld.players.add({ UserId = 1234567, Name = "SkyBuilder" })
		expect(open:event(other, "Visit", 1, { "User 1234567", "Host - SkyBuilder" })).toBe(true)
	end)
end)

describe("Telemetry funnels", function()
	it("logs onboarding steps once per player and validates step numbers", function()
		local _, telemetry, fake, player = setup()
		expect(telemetry:onboardingStep(player, 1, "Player Joined")).toBe(true)
		expect(select(2, telemetry:onboardingStep(player, 1, "Player Joined"))).toBe("step already logged")
		expect(telemetry:onboardingStep(player, 2)).toBe(true)
		for _, step in { 0, 101, 1.5, 0 / 0, "3" } do
			expect(telemetry:onboardingStep(player, step)).toBe(false)
		end
		expect(telemetry:onboardingStep(player, 100)).toBe(true)
		expect(#fake.calls).toBe(3)
		expect(fake.calls[1].method).toBe("LogOnboardingFunnelStepEvent")
		expect(fake.calls[1].args[2]).toBe(1)
		expect(fake.calls[1].args[3]).toBe("Player Joined")
		expect(fake.calls[2].args[3]).toBeNil()
		local counters = telemetry:counters()
		expect(counters.duplicate).toBe(1)
		expect(counters.invalid).toBe(5)
	end)

	it("separates recurring funnel sessions and dedupes steps inside one session", function()
		local _, telemetry, fake, player = setup()
		local first = telemetry:newSessionId()
		local second = telemetry:newSessionId()
		expect(first).never.toBe(second)
		expect(telemetry:funnelStep(player, "ArmoryCheckout", first, 1, "Opened Store")).toBe(true)
		expect(telemetry:funnelStep(player, "ArmoryCheckout", first, 2, "Viewed Item")).toBe(true)
		expect(telemetry:funnelStep(player, "ArmoryCheckout", first, 2, "Viewed Item")).toBe(false)
		expect(telemetry:funnelStep(player, "ArmoryCheckout", second, 1, "Opened Store")).toBe(true)
		expect(telemetry:funnelStep(player, "Upgrade", nil, 1)).toBe(true)
		expect(telemetry:funnelStep(player, "Upgrade", nil, 1)).toBe(false)
		expect(telemetry:funnelStep(player, nil, first, 1)).toBe(false)
		expect(#fake.calls).toBe(4)
		local args = fake.calls[1].args
		expect(fake.calls[1].method).toBe("LogFunnelStepEvent")
		expect(args[2]).toBe("ArmoryCheckout")
		expect(args[3]).toBe(first)
		expect(args[4]).toBe(1)
		expect(args[5]).toBe("Opened Store")
		expect(fake.calls[4].args[3]).toBeNil()
		expect(telemetry:counters().duplicate).toBe(2)
	end)

	it("remembers a bounded number of sessions per funnel and caps funnel names", function()
		local _, telemetry, fake, player = setup({ maxSessionsPerFunnel = 2, maxFunnels = 1 })
		for _, session in { "a", "b", "c" } do
			expect(telemetry:funnelStep(player, "Shop", session, 1)).toBe(true)
		end
		expect(telemetry:funnelStep(player, "Shop", "c", 1)).toBe(false)
		expect(telemetry:funnelStep(player, "Shop", "a", 1)).toBe(true)
		expect(select(2, telemetry:funnelStep(player, "Upgrade", "a", 1))).toBe("cardinality cap")
		expect(#fake.calls).toBe(4)
		expect(#telemetry._players[player].funnels.Shop.order).toBe(2)
	end)

	it("forgets a player's funnel state when the player leaves", function()
		local world, telemetry, fake, player = setup()
		world:call(function()
			telemetry:start()
		end)
		expect(telemetry:onboardingStep(player, 1)).toBe(true)
		telemetry:playerRemoving(player)
		expect(telemetry:onboardingStep(player, 1)).toBe(true)
		expect(#fake.calls).toBe(2)
		world.game:GetService("Players").PlayerRemoving:Connect(function(leaving)
			telemetry:onboardingStep(leaving, 2, "Left")
		end)
		world.players.remove(player)
		world:settle(1)
		expect(#fake.calls).toBe(3)
		expect(telemetry._players[player]).toBeNil()
		telemetry:stop()
	end)
end)

describe("Telemetry delivery", function()
	it("keeps within the per-minute request budget and refills over time", function()
		local world, telemetry, fake, player = setup({
			requestsPerMinute = function(players)
				return 2 + players
			end,
		})
		for _ = 1, 3 do
			expect(telemetry:event(player, "Tick")).toBe(true)
		end
		expect(select(2, telemetry:event(player, "Tick"))).toBe("rate limited")
		world:advance(20)
		expect(telemetry:event(player, "Tick")).toBe(true)
		expect(telemetry:event(player, "Tick")).toBe(false)
		expect(#fake.calls).toBe(4)
		expect(telemetry:counters().rateLimited).toBe(2)
	end)

	it("uses 120 plus 20 per player as the default budget", function()
		local _, telemetry, _, player = setup()
		for _ = 1, 140 do
			telemetry:event(player, "Tick")
		end
		expect(telemetry:counters().rateLimited).toBe(0)
		expect(telemetry:event(player, "Tick")).toBe(false)
		expect(telemetry:counters().rateLimited).toBe(1)
	end)

	it("never yields the caller and counts engine failures", function()
		local world, telemetry, fake, player = setup()
		fake.yield = 5
		local started = world.scheduler.now
		local ok = world:call(function()
			return telemetry:event(player, "Slow")
		end)
		expect(ok).toBe(true)
		expect(world.scheduler.now).toBe(started)
		expect(#fake.calls).toBe(0)
		world:settle(10)
		expect(#fake.calls).toBe(1)
		fake.yield = 0
		fake.fail = true
		expect(telemetry:event(player, "Broken")).toBe(true)
		expect(telemetry:event(player, "Broken")).toBe(true)
		local counters = telemetry:counters()
		expect(counters.sent).toBe(3)
		expect(counters.failed).toBe(2)
		expect(telemetry:lastFailure()).toMatch("analytics unavailable")
		expect(world:warningsMatching("%[Telemetry%]")).toBe(1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)

describe("Telemetry adapters", function()
	it("logs the committed balance and the inferred amount after an Inventory purchase", function()
		local world, telemetry, fake = setup()
		local Inventory = world:require("ServerScriptService.Server.Inventory")
		local store = dataStore(world)
		local player = world.players.add({ UserId = 51 })
		world:settle(5)
		local profile = store:getProfile(player)
		profile:update(function(data)
			data.coins = 120
		end)
		local inventory = Inventory.new({
			definitions = { potion = { maxStack = 3 } },
			catalog = { potion = { price = 25, currency = "coins" } },
		})
		local function buy(amount)
			return telemetry:commit(player, profile, function(data)
				if inventory:buy(data, data.inventory, "potion", amount) then
					return { { flow = "sink", currency = "coins", transactionType = "Shop", sku = "potion" } }
				end
				return nil
			end)
		end
		local ok, flows = buy(2)
		expect(ok).toBe(true)
		expect(#flows).toBe(1)
		expect(#fake.calls).toBe(1)
		local args = fake.calls[1].args
		expect(args[2]).toBe(Enum.AnalyticsEconomyFlowType.Sink)
		expect(args[4]).toBe(50)
		expect(args[5]).toBe(70)
		expect(args[5]).toBe(profile.Data.coins)
		expect(args[7]).toBe("potion")
		local failedOk, failedFlows = buy(2)
		expect(failedOk).toBe(true)
		expect(failedFlows).toBeNil()
		expect(#fake.calls).toBe(1)
		telemetry:commit(player, profile, function(data)
			data.coins += 30
			return { { flow = "source", currency = "coins", transactionType = "Gameplay", amount = 30 } }
		end)
		expect(fake.calls[2].args[4]).toBe(30)
		expect(fake.calls[2].args[5]).toBe(100)
		telemetry:commit(player, profile, function(data)
			data.coins += 5
			return { { flow = "sink", currency = "coins", transactionType = "Shop" } }
		end)
		expect(#fake.calls).toBe(2)
		expect(telemetry:counters().invalid).toBe(1)
	end)

	it("logs an IAP source with the server balance only after a durable grant", function()
		local world = World.new({ project = "roblox" })
		local Telemetry = world:require("ServerScriptService.Server.Telemetry")
		local PurchaseService = world:require("ServerScriptService.Server.PurchaseService")
		local store = dataStore(world)
		local telemetry = world:call(function()
			return Telemetry.new():start()
		end)
		local products, onGranted = telemetry:purchases({
			[1001] = function(data)
				data.coins += 100
			end,
			[1002] = function(data)
				data.inventory.sword = 1
			end,
		}, { [1001] = { currency = "coins", sku = "Coins100" } })
		world:call(function()
			PurchaseService.new({ playerData = store, products = products, onGranted = onGranted }):start()
		end)
		local player = world.players.add({ UserId = 61 })
		world:settle(5)
		store:getProfile(player):update(function(data)
			data.coins = 20
		end)
		local function receipt(id, productId)
			return { PurchaseId = id, PlayerId = 61, ProductId = productId or 1001 }
		end
		world.backend:failWhile(function()
			return true
		end)
		expect(world:deliverReceipt(receipt("p-1"))).toBe(NotProcessedYet)
		expect(#world:analyticsEvents()).toBe(0)
		world.backend:clearFaults()
		expect(world:deliverReceipt(receipt("p-1"))).toBe(Granted)
		expect(world:deliverReceipt(receipt("p-1"))).toBe(Granted)
		expect(world:deliverReceipt(receipt("p-2", 1002))).toBe(Granted)
		world:settle(1)
		local events = world:analyticsEvents()
		expect(#events).toBe(1)
		expect(events[1].kind).toBe("LogEconomyEvent")
		expect(events[1].player).toBe(player)
		expect(events[1].flowType).toBe(Enum.AnalyticsEconomyFlowType.Source)
		expect(events[1].amount).toBe(100)
		expect(events[1].endingBalance).toBe(120)
		expect(events[1].transactionType).toBe("IAP")
		expect(events[1].itemSku).toBe("Coins100")
		world.backend:failWhile(function()
			return true
		end)
		expect(world:deliverReceipt(receipt("p-3"))).toBe(NotProcessedYet)
		expect(telemetry._grants["p-3"]).never.toBeNil()
		world.backend:clearFaults()
		world.players.remove(player)
		world:settle(5)
		expect(telemetry._grants["p-3"]).toBeNil()
	end)
end)
