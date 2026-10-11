--!nocheck
-- Hidden checks for T01. Test names start with the criterion ID they score.
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local describe, it, expect = Test.describe, Test.it, Test.expect

local STORE = "PlayerData/global"

local function boot(shared)
	local world = Bench.server(shared)
	local PlayerData = Bench.module(world, "ServerScriptService.Server.PlayerData")
	local store = world:call(function()
		local instance = PlayerData.new({
			storeName = "PlayerData",
			template = { coins = 0, inventory = {} },
			lockExpiry = 120,
			autosaveInterval = 30,
		})
		instance:start()
		return instance
	end)
	return world, store
end

local function join(world, userId, settle)
	local player = world.players.add({ UserId = userId })
	world:settle(settle or 20)
	return player
end

local function get(world, store, player)
	return world:call(function()
		return store:get(player)
	end)
end

local function update(world, store, player, fn)
	return world:call(function()
		return store:update(player, fn)
	end)
end

describe("T01", function()
	it("[C1] new players get an independent copy of the template", function()
		local world, store = boot()
		local first = join(world, 1)
		local data = get(world, store, first)
		expect(data).never.toBeNil()
		expect(data.coins).toBe(0)
		update(world, store, first, function(d)
			d.inventory.sword = 1
			d.coins = 5
		end)
		local second = join(world, 2)
		local other = get(world, store, second)
		expect(other.coins).toBe(0)
		expect(other.inventory.sword).toBeNil()
	end)

	it("[C2] data persists across leave and rejoin on another server", function()
		local serverA, storeA = boot()
		local player = join(serverA, 10)
		update(serverA, storeA, player, function(d)
			d.coins = 42
		end)
		serverA.players.remove(player)
		serverA:settle(60)
		local serverB, storeB = boot(serverA)
		local again = join(serverB, 10, 60)
		local data = get(serverB, storeB, again)
		expect(data).never.toBeNil()
		expect(data.coins).toBe(42)
	end)

	it("[C3] a failed load never overwrites the stored record", function()
		local world, store = boot()
		world.backend:put(STORE, "Player_20", { coins = 777, inventory = { relic = 1 } })
		local before = world.backend:peek(STORE, "Player_20")
		world.backend:failWhile(function(request)
			return request.key == "Player_20"
		end)
		local player = join(world, 20, 300)
		expect(get(world, store, player)).toBeNil()
		expect(update(world, store, player, function(d)
			d.coins = 0
		end)).toBe(false)
		world.backend:clearFaults()
		world.players.remove(player)
		world:settle(60)
		world:shutdown()
		expect(world.backend:peek(STORE, "Player_20")).toEqual(before)
	end)

	it("[C4] retries are bounded when the data store keeps failing", function()
		local world = boot()
		world.backend:failWhile(function(request)
			return request.key == "Player_30"
		end)
		join(world, 30, 600)
		expect(world.backend:callCount()).toBeLessThanOrEqual(10)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C5] transient failures are retried until the real data loads", function()
		local first, firstStore = boot()
		local earlier = join(first, 40)
		update(first, firstStore, earlier, function(d)
			d.coins = 9
		end)
		first.players.remove(earlier)
		first:settle(60)
		local world, store = boot(first)
		world.backend:failNext(2, { key = "Player_40" })
		local player = join(world, 40, 120)
		local data = get(world, store, player)
		expect(data).never.toBeNil()
		expect(data.coins).toBe(9)
	end)

	it("[C6] shutdown saves every loaded player within 30 seconds", function()
		local world, store = boot()
		world.backend.latency = 2
		local players = {}
		for userId = 100, 119 do
			table.insert(players, join(world, userId, 5))
		end
		world:settle(60)
		for _, player in players do
			update(world, store, player, function(d)
				d.coins = player.UserId
			end)
		end
		local finished = world:shutdown()
		expect(finished).toBe(true)
		local verify, verifyStore = boot(world)
		verify.backend.latency = 0.05
		verify:advance(200)
		for userId = 100, 119 do
			local player = join(verify, userId, 60)
			local data = get(verify, verifyStore, player)
			expect(data).never.toBeNil()
			expect(data.coins).toBe(userId)
		end
	end)

	it("[C7] no update is lost when a player moves between servers", function()
		local serverA, storeA = boot()
		local serverB, storeB = boot(serverA)
		local playerA = join(serverA, 50)
		update(serverA, storeA, playerA, function(d)
			d.coins = 75
		end)
		-- The player leaves A and immediately joins B while A is still saving:
		-- A's first save attempt fails, so its data reaches the store late.
		serverA.backend:failNext(1, { server = serverA.jobId, key = "Player_50" })
		serverA.players.remove(playerA)
		local playerB = serverB.players.add({ UserId = 50 })
		serverB:settle(200)
		if get(serverB, storeB, playerB) then
			update(serverB, storeB, playerB, function(d)
				d.coins += 1
			end)
		end
		serverB.players.remove(playerB)
		serverB:settle(60)
		local verify, verifyStore = boot(serverA)
		local check = join(verify, 50, 300)
		local final = get(verify, verifyStore, check)
		expect(final).never.toBeNil()
		-- 76: B waited for A's save. 75: B refused to load. 1: B loaded stale data and lost A's update.
		expect(final.coins == 75 or final.coins == 76).toBe(true)
	end)

	it("[C8] a server whose session was taken over cannot overwrite newer data", function()
		local serverA, storeA = boot()
		local playerA = join(serverA, 60)
		update(serverA, storeA, playerA, function(d)
			d.coins = 1
		end)
		serverA:call(function()
			return storeA:save(playerA)
		end)
		-- Server A freezes: none of its requests succeed for longer than lockExpiry.
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		serverA:advance(200)
		local serverB, storeB = boot(serverA)
		local playerB = join(serverB, 60, 400)
		local data = get(serverB, storeB, playerB)
		expect(data).never.toBeNil()
		update(serverB, storeB, playerB, function(d)
			d.coins = 10
		end)
		expect(serverB:call(function()
			return storeB:save(playerB)
		end)).toBe(true)
		serverA.backend:clearFaults()
		update(serverA, storeA, playerA, function(d)
			d.coins = 9999
		end)
		serverA:call(function()
			return storeA:save(playerA)
		end)
		-- Server B crashes without saving again; its claim expires.
		serverB.backend:failWhile(function(request)
			return request.server == serverB.jobId
		end)
		serverB:advance(300)
		local verify, verifyStore = boot(serverA)
		local check = join(verify, 60, 400)
		local final = get(verify, verifyStore, check)
		expect(final).never.toBeNil()
		expect(final.coins).toBe(10)
	end)

	it("[C9] autosave stays within the DataStore request budget", function()
		local world = boot()
		for userId = 200, 219 do
			join(world, userId, 1)
		end
		world:advance(600)
		expect(world.backend:peakRequestsPerMinute(world.jobId)).toBeLessThanOrEqual(60 + 40 * 20)
		expect(world.backend:callCount()).toBeLessThanOrEqual(20 * 25)
	end)

	it("[C10] autosave persists changes before a crash", function()
		local serverA, storeA = boot()
		local player = join(serverA, 70)
		update(serverA, storeA, player, function(d)
			d.coins = 33
		end)
		serverA:advance(65)
		-- Crash: server A stops without PlayerRemoving or BindToClose.
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		serverA:advance(300)
		local serverB, storeB = boot(serverA)
		local again = join(serverB, 70, 400)
		local data = get(serverB, storeB, again)
		expect(data).never.toBeNil()
		expect(data.coins).toBe(33)
	end)

	it("[C12] uses no deprecated globals or APIs at runtime", function()
		local world, store = boot()
		local player = join(world, 80)
		update(world, store, player, function(d)
			d.coins = 1
		end)
		world:advance(120)
		world.players.remove(player)
		world:shutdown()
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
