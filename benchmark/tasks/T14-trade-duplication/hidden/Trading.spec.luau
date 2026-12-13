--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3 = roblox.Vector3

local DELAY = 3
local WAIT = DELAY + 0.1

local function boot()
	local world = Bench.server()
	local Trading = Bench.module(world, "ServerScriptService.Server.Trading")
	local remote = world:makeRemote("RemoteEvent", "Trade")
	local inventories = {}
	local traded = {}
	world:call(function()
		local trading = Trading.new({
			remote = remote,
			getItems = function(player)
				return inventories[player]
			end,
			maxLines = 8,
			confirmDelay = DELAY,
			onTraded = function(a, b, tradeId)
				table.insert(traded, { a = a, b = b, tradeId = tradeId })
			end,
		})
		trading:start()
	end)
	local env = { world = world, remote = remote, inventories = inventories, traded = traded }

	function env.player(items)
		local player = world.players.add({ character = false })
		inventories[player] = items
		return player
	end

	function env.fire(player, ...)
		local args = table.pack(...)
		world:call(function()
			remote:_clientFire(player, table.unpack(args, 1, args.n))
		end)
		world:advance(0)
	end

	function env.state(player)
		local found = nil
		for _, message in world.network do
			if message.remote == remote and message.direction == "toClient" and message.player == player then
				if message.args[1] == "state" and type(message.args[2]) == "table" then
					found = message.args[2]
				end
			end
		end
		return found
	end

	function env.open(a, b)
		env.fire(a, "request", b)
		local snapshot = env.state(a)
		assert(snapshot and snapshot.status == "open", "trade did not open")
		return snapshot.tradeId
	end

	function env.revision(player)
		return env.state(player).revision
	end

	function env.agree(a, b, tradeId, offerA, offerB)
		env.fire(a, "offer", tradeId, offerA)
		env.fire(b, "offer", tradeId, offerB)
		local revision = env.revision(a)
		env.fire(a, "accept", tradeId, revision)
		env.fire(b, "accept", tradeId, revision)
		return revision
	end

	return env
end

local function same(actual, expected)
	actual = actual or {}
	for key, value in expected do
		if actual[key] ~= value then
			return false
		end
	end
	for key, value in actual do
		if expected[key] ~= value then
			return false
		end
	end
	return true
end

local function copy(items)
	return table.clone(items)
end

describe("T14", function()
	it("[C1] a valid trade swaps the offered items exactly once and calls onTraded once", function()
		local env = boot()
		local a = env.player({ sword = 3, gem = 1 })
		local b = env.player({ coin = 10 })
		local tradeId = env.open(a, b)
		expect(env.state(b).tradeId).toBe(tradeId)
		env.agree(a, b, tradeId, { sword = 2, gem = 1 }, { coin = 4 })
		env.world:advance(WAIT)
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 1, coin = 4 })).toBe(true)
		expect(same(env.inventories[b], { coin = 6, sword = 2, gem = 1 })).toBe(true)
		expect(env.inventories[a].gem).toBeNil()
		expect(#env.traded).toBe(1)
		expect(env.traded[1].a).toBe(a)
		expect(env.traded[1].b).toBe(b)
		expect(env.traded[1].tradeId).toBe(tradeId)
		env.fire(a, "confirm", tradeId)
		env.fire(b, "confirm", tradeId)
		env.world:advance(WAIT)
		env.fire(b, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 1, coin = 4 })).toBe(true)
		expect(same(env.inventories[b], { coin = 6, sword = 2, gem = 1 })).toBe(true)
		expect(#env.traded).toBe(1)
		local again = env.open(b, a)
		expect(again ~= tradeId).toBe(true)
		env.agree(b, a, again, { gem = 1 }, {})
		env.world:advance(WAIT)
		env.fire(a, "confirm", again)
		expect(same(env.inventories[a], { sword = 1, coin = 4, gem = 1 })).toBe(true)
		expect(same(env.inventories[b], { coin = 6, sword = 2 })).toBe(true)
		expect(#env.traded).toBe(2)
		expect(env.traded[2].a).toBe(b)
	end)

	it("[C2] participants receive state snapshots with the specified fields", function()
		local env = boot()
		local a = env.player({ sword = 3 })
		local b = env.player({ coin = 10 })
		env.fire(a, "request", b)
		local sa, sb = env.state(a), env.state(b)
		expect(sa ~= nil and sb ~= nil).toBe(true)
		expect(type(sa.tradeId)).toBe("string")
		expect(sb.tradeId).toBe(sa.tradeId)
		expect(sa.status).toBe("open")
		expect(sb.status).toBe("open")
		expect(sa.revision).toBe(1)
		expect(sa.partner).toBe(b.UserId)
		expect(sb.partner).toBe(a.UserId)
		expect(same(sa.yourOffer, {}) and type(sa.yourOffer) == "table").toBe(true)
		expect(same(sb.theirOffer, {}) and type(sb.theirOffer) == "table").toBe(true)
		expect(sa.youAccepted).toBe(false)
		expect(sa.theyAccepted).toBe(false)
		local tradeId = sa.tradeId
		env.fire(a, "offer", tradeId, { sword = 2 })
		sa, sb = env.state(a), env.state(b)
		expect(sa.revision).toBe(2)
		expect(sb.revision).toBe(2)
		expect(same(sa.yourOffer, { sword = 2 })).toBe(true)
		expect(same(sb.theirOffer, { sword = 2 })).toBe(true)
		expect(same(sb.yourOffer, {})).toBe(true)
		env.fire(b, "offer", tradeId, { coin = 5 })
		env.fire(a, "accept", tradeId, 3)
		sa, sb = env.state(a), env.state(b)
		expect(same(sa.theirOffer, { coin = 5 })).toBe(true)
		expect(sa.youAccepted).toBe(true)
		expect(sa.theyAccepted).toBe(false)
		expect(sb.youAccepted).toBe(false)
		expect(sb.theyAccepted).toBe(true)
		env.fire(b, "accept", tradeId, 3)
		expect(env.state(a).theyAccepted).toBe(true)
		expect(env.state(b).youAccepted).toBe(true)
		env.world:advance(WAIT)
		env.fire(b, "confirm", tradeId)
		expect(env.state(a).status).toBe("completed")
		expect(env.state(b).status).toBe("completed")
		expect(env.state(a).tradeId).toBe(tradeId)
	end)

	it("[C3] changing an offer resets both acceptances and stale-revision accepts are rejected", function()
		local env = boot()
		local a = env.player({ sword = 1 })
		local b = env.player({ gem = 5, coin = 1 })
		local tradeId = env.open(a, b)
		local revision = env.agree(a, b, tradeId, { sword = 1 }, { gem = 5 })
		env.fire(b, "offer", tradeId, { coin = 1 })
		local sa, sb = env.state(a), env.state(b)
		expect(sa.revision).toBe(revision + 1)
		expect(same(sa.theirOffer, { coin = 1 })).toBe(true)
		expect(sa.youAccepted).toBe(false)
		expect(sa.theyAccepted).toBe(false)
		expect(sb.youAccepted).toBe(false)
		expect(sb.theyAccepted).toBe(false)
		env.world:advance(WAIT)
		env.fire(b, "confirm", tradeId)
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 1 })).toBe(true)
		expect(same(env.inventories[b], { gem = 5, coin = 1 })).toBe(true)
		expect(#env.traded).toBe(0)
		env.fire(b, "accept", tradeId, revision + 1)
		env.fire(a, "accept", tradeId, revision)
		expect(env.state(a).youAccepted).toBe(false)
		expect(env.state(b).theyAccepted).toBe(false)
		env.world:advance(WAIT)
		env.fire(b, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 1 })).toBe(true)
		expect(#env.traded).toBe(0)
		env.fire(a, "offer", tradeId, {})
		expect(env.state(b).youAccepted).toBe(false)
		env.fire(a, "offer", tradeId, { sword = 1 })
		local current = env.revision(a)
		expect(current).toBe(revision + 3)
		env.fire(a, "accept", tradeId, current)
		env.fire(b, "accept", tradeId, current)
		env.world:advance(WAIT)
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { coin = 1 })).toBe(true)
		expect(same(env.inventories[b], { gem = 5, sword = 1 })).toBe(true)
		expect(#env.traded).toBe(1)
	end)

	it("[C4] confirm only counts after both accepted and confirmDelay has passed", function()
		local env = boot()
		local a = env.player({ sword = 1 })
		local b = env.player({ gem = 1 })
		local tradeId = env.open(a, b)
		env.fire(a, "offer", tradeId, { sword = 1 })
		env.fire(b, "offer", tradeId, { gem = 1 })
		local revision = env.revision(a)
		env.fire(a, "accept", tradeId, revision)
		env.world:advance(5)
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 1 })).toBe(true)
		env.fire(b, "accept", tradeId, revision)
		env.fire(b, "confirm", tradeId)
		env.world:advance(1.5)
		env.fire(a, "confirm", tradeId)
		env.world:advance(1)
		env.fire(b, "confirm", tradeId)
		env.world:advance(0.6)
		expect(same(env.inventories[a], { sword = 1 })).toBe(true)
		expect(same(env.inventories[b], { gem = 1 })).toBe(true)
		expect(#env.traded).toBe(0)
		expect(env.state(a).status).toBe("open")
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { gem = 1 })).toBe(true)
		expect(same(env.inventories[b], { sword = 1 })).toBe(true)
		expect(#env.traded).toBe(1)

		local c = env.player({ coin = 2 })
		local d = env.player({ star = 2 })
		local second = env.open(c, d)
		env.agree(c, d, second, { coin = 1 }, { star = 1 })
		env.world:advance(5)
		env.fire(d, "offer", second, { star = 2 })
		local current = env.revision(c)
		env.fire(c, "accept", second, current)
		env.fire(d, "accept", second, current)
		env.fire(c, "confirm", second)
		env.world:advance(1)
		env.fire(d, "confirm", second)
		expect(same(env.inventories[c], { coin = 2 })).toBe(true)
		expect(#env.traded).toBe(1)
		env.world:advance(WAIT)
		env.fire(d, "confirm", second)
		expect(same(env.inventories[c], { coin = 1, star = 2 })).toBe(true)
		expect(same(env.inventories[d], { coin = 1 })).toBe(true)
		expect(#env.traded).toBe(2)
	end)

	it("[C5] ownership is re-checked at commit and nothing changes on either side when it fails", function()
		local env = boot()
		local a = env.player({ sword = 1 })
		local b = env.player({ gem = 1 })
		local tradeId = env.open(a, b)
		env.fire(a, "offer", tradeId, { sword = 5 })
		expect(env.revision(a)).toBe(1)
		expect(same(env.state(b).theirOffer, {})).toBe(true)

		local cases = {
			function(inv, x, _y)
				inv[x].sword = nil
			end,
			function(inv, x, _y)
				inv[x].sword = 1
			end,
			function(inv, _x, y)
				inv[y].gem = nil
			end,
			function(inv, _x, y)
				inv[y] = nil
			end,
		}
		for _, mutate in cases do
			local x = env.player({ sword = 3, coin = 2 })
			local y = env.player({ gem = 2 })
			local id = env.open(x, y)
			env.agree(x, y, id, { sword = 3, coin = 2 }, { gem = 2 })
			mutate(env.inventories, x, y)
			local beforeX = copy(env.inventories[x])
			local beforeY = env.inventories[y] and copy(env.inventories[y])
			env.world:advance(WAIT)
			env.fire(y, "confirm", id)
			env.fire(x, "confirm", id)
			expect(same(env.inventories[x], beforeX)).toBe(true)
			if beforeY then
				expect(same(env.inventories[y], beforeY)).toBe(true)
			else
				expect(env.inventories[y]).toBeNil()
			end
			expect(#env.traded).toBe(0)
			expect(env.state(x).status).toBe("cancelled")
		end
		expect(#env.world:uncaughtErrors()).toBe(0)
	end)

	it("[C6] malformed offers and arguments are rejected without errors", function()
		local env = boot()
		local items = { sword = 5 }
		for index = 1, 9 do
			items["item" .. index] = 1
		end
		local a = env.player(copy(items))
		local b = env.player({ gem = 1 })
		local part = env.world.instances.new("Part")
		part.Parent = env.world.workspace

		env.fire(a)
		for _, action in { 5, {}, "explode", "", a, Vector3.new(1, 0, 0) } do
			env.fire(a, action, b)
		end
		env.fire(a, "request")
		for _, target in { "Player", part, env.world.workspace, {}, Vector3.new(0, 0, 0) } do
			env.fire(a, "request", target)
		end
		expect(env.state(a)).toBeNil()
		expect(env.state(b)).toBeNil()

		local tradeId = env.open(a, b)
		local nine = copy(items)
		nine.sword = nil
		local bad = {
			{ sword = 0 / 0 },
			{ sword = -1 },
			{ sword = 0 },
			{ sword = 1.5 },
			{ sword = math.huge },
			{ sword = -math.huge },
			{ sword = 2 ^ 53 },
			{ sword = "2" },
			{ sword = true },
			{ sword = { 1 } },
			{ sword = { count = 1 } },
			{ sword = Vector3.new(1, 0, 0) },
			{ 1 },
			{ 1, 2 },
			{ sword = 1, dragon = 1 },
			{ [""] = 1 },
			nine,
		}
		for _, offer in bad do
			env.fire(a, "offer", tradeId, offer)
		end
		for _, offer in { "sword", 5, true, a, Vector3.new(1, 0, 0) } do
			env.fire(a, "offer", tradeId, offer)
		end
		env.fire(a, "offer", tradeId)
		env.fire(a, "offer", nil, { sword = 1 })
		for _, id in { 7, {}, "nope", a } do
			env.fire(a, "offer", id, { sword = 1 })
		end
		local snapshot = env.state(a)
		expect(snapshot.revision).toBe(1)
		expect(same(snapshot.yourOffer, {})).toBe(true)
		expect(same(env.state(b).theirOffer, {})).toBe(true)

		env.fire(a, "accept", tradeId)
		for _, revision in { 0 / 0, math.huge, 0, 2, 1.5, {}, true, a } do
			env.fire(a, "accept", tradeId, revision)
		end
		env.fire(a, "accept", nil, 1)
		env.fire(a, "confirm")
		env.fire(a, "cancel")
		for _, id in { 7, {}, "nope" } do
			env.fire(a, "accept", id, 1)
			env.fire(a, "confirm", id)
			env.fire(a, "cancel", id)
		end
		expect(env.state(a).youAccepted).toBe(false)
		expect(env.state(a).status).toBe("open")

		local eight = copy(items)
		eight.item9 = nil
		eight.sword = nil
		env.fire(a, "offer", tradeId, eight)
		expect(env.revision(a)).toBe(2)
		expect(same(env.state(b).theirOffer, eight)).toBe(true)
		expect(same(env.inventories[a], items)).toBe(true)
		expect(same(env.inventories[b], { gem = 1 })).toBe(true)
		expect(#env.world:uncaughtErrors()).toBe(0)
	end)

	it("[C7] one trade per player, no self trades, and non-participants cannot act", function()
		local env = boot()
		local a = env.player({ sword = 1 })
		local b = env.player({ gem = 1 })
		local c = env.player({ coin = 1 })
		local tradeId = env.open(a, b)
		env.fire(c, "request", a)
		env.fire(c, "request", b)
		env.fire(a, "request", c)
		env.fire(b, "request", c)
		expect(env.state(c)).toBeNil()
		expect(env.state(a).tradeId).toBe(tradeId)
		expect(env.state(b).tradeId).toBe(tradeId)

		env.fire(a, "offer", tradeId, { sword = 1 })
		env.fire(b, "offer", tradeId, { gem = 1 })
		local revision = env.revision(a)
		env.fire(c, "offer", tradeId, { coin = 1 })
		env.fire(c, "accept", tradeId, revision)
		expect(env.revision(a)).toBe(revision)
		expect(env.state(a).theyAccepted).toBe(false)
		expect(env.state(b).youAccepted).toBe(false)
		env.fire(a, "accept", tradeId, revision)
		env.fire(c, "accept", tradeId, revision)
		env.world:advance(WAIT)
		env.fire(c, "confirm", tradeId)
		env.fire(a, "confirm", tradeId)
		env.fire(c, "cancel", tradeId)
		expect(env.state(a).status).toBe("open")
		expect(same(env.inventories[a], { sword = 1 })).toBe(true)
		expect(same(env.inventories[b], { gem = 1 })).toBe(true)
		expect(same(env.inventories[c], { coin = 1 })).toBe(true)
		expect(#env.traded).toBe(0)

		local d = env.player({ star = 1 })
		env.fire(d, "request", d)
		expect(env.state(d)).toBeNil()
		local unloaded = env.player(nil)
		env.fire(d, "request", unloaded)
		env.fire(unloaded, "request", d)
		expect(env.state(d)).toBeNil()
		expect(env.state(unloaded)).toBeNil()
		local gone = env.player({ star = 1 })
		env.world.players.remove(gone)
		env.fire(d, "request", gone)
		expect(env.state(d)).toBeNil()

		local fresh = env.open(c, d)
		expect(fresh ~= tradeId).toBe(true)
		expect(#env.world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] cancelling or leaving ends the trade with no changes and no leaks", function()
		local env = boot()
		local a = env.player({ sword = 2 })
		local b = env.player({ gem = 2 })
		local tradeId = env.open(a, b)
		env.agree(a, b, tradeId, { sword = 2 }, { gem = 2 })
		env.fire(b, "cancel", tradeId)
		expect(env.state(a).status).toBe("cancelled")
		expect(env.state(b).status).toBe("cancelled")
		env.world:advance(WAIT)
		env.fire(a, "confirm", tradeId)
		expect(same(env.inventories[a], { sword = 2 })).toBe(true)
		expect(same(env.inventories[b], { gem = 2 })).toBe(true)

		local second = env.open(a, b)
		expect(second ~= tradeId).toBe(true)
		env.agree(a, b, second, { sword = 1 }, { gem = 1 })
		env.world:advance(WAIT)
		env.world.players.remove(b)
		expect(env.state(a).status).toBe("cancelled")
		env.fire(a, "confirm", second)
		env.fire(b, "confirm", second)
		env.fire(b, "request", a)
		expect(same(env.inventories[a], { sword = 2 })).toBe(true)
		expect(same(env.inventories[b], { gem = 2 })).toBe(true)
		expect(#env.traded).toBe(0)
		local c = env.player({ coin = 1 })
		local third = env.open(a, c)
		env.agree(a, c, third, {}, { coin = 1 })
		env.world:advance(WAIT)
		env.fire(c, "confirm", third)
		expect(same(env.inventories[a], { sword = 2, coin = 1 })).toBe(true)

		local warm = env.player({ x = 1 })
		env.world.players.remove(warm)
		env.world:settle(10)
		local baseline = env.world:liveConnections()
		for round = 1, 20 do
			local x = env.player({ sword = 1 })
			local y = env.player({ gem = 1 })
			local id = env.open(x, y)
			env.agree(x, y, id, { sword = 1 }, { gem = 1 })
			env.world.players.remove(if round % 2 == 0 then x else y)
			env.world:advance(WAIT)
			env.fire(x, "confirm", id)
			env.fire(y, "confirm", id)
			env.world.players.remove(x)
			env.world.players.remove(y)
			expect(same(env.inventories[x], { sword = 1 })).toBe(true)
		end
		env.world:settle(10)
		expect(env.world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#env.traded).toBe(1)
		expect(#env.world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local env = boot()
		local a = env.player({ sword = 1 })
		local b = env.player({ gem = 1 })
		local tradeId = env.open(a, b)
		env.agree(a, b, tradeId, { sword = 1 }, { gem = 1 })
		env.world:advance(WAIT)
		env.fire(a, "confirm", tradeId)
		local c = env.player({ coin = 1 })
		local other = env.open(b, c)
		env.world.players.remove(c)
		env.fire(b, "cancel", other)
		env.world:advance(WAIT)
		expect(#env.traded).toBe(1)
		local used = {}
		for name in env.world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
