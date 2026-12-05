--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local STORE = "PlayerData_v1/global"
local TEMPLATE = { coins = 0, inventory = {} }

local function server(shared, options)
	local world = World.new({
		project = "roblox",
		scheduler = shared and shared.scheduler,
		backend = shared and shared.backend,
	})
	local PlayerDataStore = world:require("ServerScriptService.Server.PlayerDataStore")
	local store = world:call(function()
		local opts = { storeName = "PlayerData_v1", template = TEMPLATE, autosaveInterval = 30, lockExpiry = 120 }
		for key, value in options or {} do
			opts[key] = value
		end
		return PlayerDataStore.new(opts)
	end)
	return world, store
end

local function join(world, store, userId)
	local player = world.players.add({ UserId = userId })
	local profile, reason = world:call(function()
		return store:loadAsync(player)
	end)
	return player, profile, reason
end

describe("PlayerDataStore", function()
	it("creates template data for a new player and takes the session lock", function()
		local world, store = server()
		local _, profile = join(world, store, 1)
		expect(profile).never.toBeNil()
		expect(profile.IsNew).toBe(true)
		expect(profile.Data.coins).toBe(0)
		local record = world.backend:peek(STORE, "player_1")
		expect(record.session).never.toBeNil()
		expect(world.backend:callCount("SetAsync")).toBe(0)
	end)

	it("loads existing data and fills fields added to the template later", function()
		local world, store = server()
		world.backend:put(STORE, "player_2", { data = { coins = 50 }, schema = 1 })
		local _, profile = join(world, store, 2)
		expect(profile.IsNew).toBe(false)
		expect(profile.Data.coins).toBe(50)
		expect(type(profile.Data.inventory)).toBe("table")
	end)

	it("fills nested record fields without merging arrays or overwriting stored values", function()
		local world, store = server(nil, {
			template = {
				coins = 0,
				settings = { music = true, volume = 5 },
				tags = { "starter", "daily" },
				inventory = {},
			},
		})
		world.backend:put(STORE, "player_3", {
			data = { coins = 7, settings = { volume = 2 }, tags = { "veteran" }, inventory = { sword = 1 } },
			schema = 1,
		})
		local _, profile = join(world, store, 3)
		expect(profile.Data.settings.volume).toBe(2)
		expect(profile.Data.settings.music).toBe(true)
		expect(#profile.Data.tags).toBe(1)
		expect(profile.Data.tags[1]).toBe("veteran")
		expect(profile.Data.inventory.sword).toBe(1)
	end)

	it("leaves a newer schema untouched when an older server opens it", function()
		local world, store = server()
		world.backend:put(STORE, "player_20", { data = { coins = 14 }, schema = 2 })
		local _, profile, reason = join(world, store, 20)
		expect(profile).toBeNil()
		expect(reason).toBe("newer schema")
		local record = world.backend:peek(STORE, "player_20")
		expect(record.session).toBeNil()
		expect(record.schema).toBe(2)
	end)

	it("resolves failed migrations without holding a session lock or losing data", function()
		local migrateFails = true
		local world, store = server(nil, {
			schemaVersion = 2,
			migrate = function(data)
				data.coins += 1
				if migrateFails then
					error("migration failed")
				end
				return data
			end,
		})
		world.backend:put(STORE, "player_21", { data = { coins = 14 }, schema = 1 })
		local player, profile, reason = join(world, store, 21)
		expect(profile).toBeNil()
		expect(reason).toMatch("migration")
		local record = world.backend:peek(STORE, "player_21")
		expect(record.session).toBeNil()
		expect(record.schema).toBe(1)
		expect(record.data.coins).toBe(14)
		migrateFails = false
		local retry = world:call(function()
			return store:loadAsync(player)
		end)
		expect(retry.Data.coins).toBe(15)
	end)

	it("never creates a profile from a failed load and bounds its retries", function()
		local world, store = server(nil, { maxRequestAttempts = 3 })
		world.backend:put(STORE, "player_3", { data = { coins = 999 }, schema = 1 })
		world.backend:failWhile(function()
			return true
		end)
		local player, profile, reason = join(world, store, 3)
		expect(profile).toBeNil()
		expect(reason).toMatch("^error")
		expect(world.backend:callCount("UpdateAsync")).toBe(3)
		expect(store:getProfile(player)).toBeNil()
		world.backend:clearFaults()
		expect(world.backend:peek(STORE, "player_3").data.coins).toBe(999)
	end)

	it("retries a transient failure with backoff and then loads", function()
		local world, store = server()
		world.backend:failNext(1, { method = "UpdateAsync" })
		local _, profile = join(world, store, 4)
		expect(profile).never.toBeNil()
		expect(world.scheduler.now).toBeGreaterThan(0.5)
	end)

	it("refuses to overwrite a record it cannot read", function()
		local world, store = server()
		world.backend:put(STORE, "player_5", "not a table")
		local _, profile, reason = join(world, store, 5)
		expect(profile).toBeNil()
		expect(reason).toBe("corrupt")
		expect(world.backend:peek(STORE, "player_5")).toBe("not a table")
	end)

	it("respects another server's live lock and loads after that server releases", function()
		local serverA, storeA = server()
		local serverB, storeB = server(serverA, { lockWaitAttempts = 3, lockRetryDelay = 2 })
		local playerA, profileA = join(serverA, storeA, 6)
		serverA:call(function()
			profileA:update(function(data)
				data.coins = 75
			end)
		end)
		local _, profileB, reason = join(serverB, storeB, 6)
		expect(profileB).toBeNil()
		expect(reason).toBe("locked")
		serverA:call(function()
			return storeA:releaseAsync(playerA)
		end)
		local _, profileB2 = join(serverB, storeB, 6)
		expect(profileB2).never.toBeNil()
		expect(profileB2.Data.coins).toBe(75)
	end)

	it("takes over an expired lock, and the stale server cannot overwrite afterwards", function()
		local serverA, storeA = server()
		local serverB, storeB = server(serverA)
		local playerA, profileA = join(serverA, storeA, 7)
		serverA.backend:failWhile(function(request)
			return request.server == serverA.jobId
		end)
		serverA:advance(130)
		local _, profileB = join(serverB, storeB, 7)
		expect(profileB).never.toBeNil()
		serverB:call(function()
			profileB:update(function(data)
				data.coins = 10
			end)
			return profileB:saveAsync()
		end)
		serverA.backend:clearFaults()
		serverA:call(function()
			profileA:update(function(data)
				data.coins = 9999
			end)
		end)
		local saved = serverA:call(function()
			return profileA:saveAsync()
		end)
		expect(saved).toBe(false)
		expect(profileA:isActive()).toBe(false)
		expect(serverA.players.kickMessage(playerA)).never.toBeNil()
		expect(serverA.backend:peek(STORE, "player_7").data.coins).toBe(10)
	end)

	it("releases once when PlayerRemoving and BindToClose both fire", function()
		local world, store = server()
		world:call(function()
			store:start()
		end)
		local player = world.players.add({ UserId = 8 })
		world:settle(5)
		local profile = store:getProfile(player)
		expect(profile).never.toBeNil()
		world:call(function()
			profile:update(function(data)
				data.coins = 12
			end)
		end)
		local before = world.backend:callCount("UpdateAsync")
		world.players.remove(player)
		local finished = world:shutdown()
		expect(finished).toBe(true)
		local record = world.backend:peek(STORE, "player_8")
		expect(record.data.coins).toBe(12)
		expect(record.session).toBeNil()
		expect(world.backend:callCount("UpdateAsync") - before).toBe(1)
	end)

	it("saves every loaded player within the shutdown window despite slow requests", function()
		local world, store = server()
		world.backend.latency = 2
		world:call(function()
			store:start()
		end)
		local players = {}
		for userId = 100, 119 do
			table.insert(players, world.players.add({ UserId = userId }))
		end
		world:settle(30)
		for _, player in players do
			world:call(function()
				store:getProfile(player):update(function(data)
					data.coins = player.UserId
				end)
			end)
		end
		local finished, elapsed = world:shutdown()
		expect(finished).toBe(true)
		expect(elapsed).toBeLessThan(30)
		for _, player in players do
			local record = world.backend:peek(STORE, "player_" .. player.UserId)
			expect(record.data.coins).toBe(player.UserId)
			expect(record.session).toBeNil()
		end
	end)

	it("releases the lock when the player leaves during loading", function()
		local world, store = server()
		world.backend.latency = 3
		local player = world.players.add({ UserId = 9 })
		local handle = world:start(function()
			return store:loadAsync(player)
		end)
		world:advance(1)
		world.players.remove(player)
		world:settle(30)
		local profile, reason = handle.result()
		expect(profile).toBeNil()
		expect(reason).toBe("left")
		expect(world.backend:peek(STORE, "player_9").session).toBeNil()
	end)

	it("applies updates atomically: a failing mutation changes nothing", function()
		local world, store = server()
		local _, profile = join(world, store, 10)
		local ok = pcall(function()
			profile:update(function(data)
				data.coins = 500
				error("grant failed halfway")
			end)
		end)
		expect(ok).toBe(false)
		expect(profile.Data.coins).toBe(0)
	end)

	it("autosaves dirty data, refreshes its lock and stays within the request budget", function()
		local world, store = server()
		world:call(function()
			store:start()
		end)
		local player = world.players.add({ UserId = 11 })
		world:settle(5)
		world:call(function()
			store:getProfile(player):update(function(data)
				data.coins = 3
			end)
		end)
		world:advance(65)
		local record = world.backend:peek(STORE, "player_11")
		expect(record.data.coins).toBe(3)
		expect(record.session.time).toBeGreaterThan(world:now() - 40)
		expect(world.backend:peakRequestsPerMinute(world.jobId)).toBeLessThanOrEqual(60 + 40)
	end)

	it("keeps the newest data when another writer forces the transform to rerun", function()
		local world, store = server()
		local _, profile = join(world, store, 12)
		world:call(function()
			profile:update(function(data)
				data.coins = 40
			end)
		end)
		world.backend:conflictOnce(STORE, "player_12", function(value)
			value.savedAt = 1
			return value
		end)
		local saved = world:call(function()
			return profile:saveAsync()
		end)
		expect(saved).toBe(true)
		expect(world.backend:peek(STORE, "player_12").data.coins).toBe(40)
	end)

	it("raises no uncaught errors while running", function()
		local world, store = server()
		world:call(function()
			store:start()
		end)
		for userId = 200, 205 do
			world.players.add({ UserId = userId })
		end
		world:advance(120)
		world:shutdown()
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
