--!nocheck
local roblox = require("@lune/roblox")
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Enum = roblox.Enum

local MODES = {
	duel = {
		placeId = 2001,
		players = 2,
		maxPartySize = 1,
		skill = { base = 100, perSecond = 10, max = 400 },
		regionAfter = 20,
	},
	squad = { placeId = 2002, players = 4, maxPartySize = 2 },
}

local function cluster()
	local scheduler = World.Scheduler.new()
	return { scheduler = scheduler, memoryStore = World.MemoryStoreBackend.new(scheduler) }
end

local function lobby(shared, options)
	local world = World.new({ project = "roblox", scheduler = shared.scheduler, memoryStore = shared.memoryStore })
	local Matchmaker = world:require("ServerScriptService.Server.Matchmaker")
	local requeued = {}
	local mm = world:call(function()
		local opts = {
			modes = MODES,
			heartbeat = 5,
			ticketTtl = 30,
			leaseTtl = 15,
			claimTimeout = 20,
			retryDelay = 1,
			floodDelay = 3,
			departTimeout = 10,
			onRequeued = function(players, reason)
				table.insert(requeued, { count = #players, reason = reason })
			end,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return Matchmaker.new(opts)
	end)
	return world, mm, requeued
end

local function enqueue(world, mm, players, mode, skill, region)
	return world:call(function()
		return mm:enqueue(players, mode, skill or 1000, region or "eu")
	end)
end

local function tick(world, mm)
	world:call(function()
		mm:tick()
	end)
end

local function ticket(shared, mode, id)
	return shared.memoryStore:peek("MM_Tickets_" .. mode, id)
end

local function matches(shared, status)
	local list = {}
	for key in shared.memoryStore:_map("MM_Matches") do
		local value = shared.memoryStore:peek("MM_Matches", key)
		if value and (status == nil or value.status == status) then
			value.serverId = key
			table.insert(list, value)
		end
	end
	return list
end

local function destination(shared, serverId, options)
	local world = World.new({
		project = "roblox",
		scheduler = shared.scheduler,
		memoryStore = shared.memoryStore,
		privateServerId = serverId,
	})
	local Matchmaker = world:require("ServerScriptService.Server.Matchmaker")
	local events = { ready = {}, abandoned = {}, rejected = {} }
	local receiver = world:call(function()
		local opts = {
			arrivalTimeout = 60,
			onReady = function(players, record, reason)
				table.insert(events.ready, { players = players, record = record, reason = reason })
			end,
			onAbandon = function(players, record, reason)
				table.insert(events.abandoned, { players = players, record = record, reason = reason })
			end,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return Matchmaker.receive(opts):start()
	end)
	return world, receiver, events
end

local function putRecord(shared, serverId, members, extra)
	local record =
		{ matchId = "match-1", mode = "duel", placeId = 2001, members = members, tickets = {}, status = "ready" }
	for key, value in extra or {} do
		record[key] = value
	end
	shared.memoryStore:put("MM_Matches", serverId, record, 300)
	return record
end

describe("Matchmaker queue", function()
	it("stores a validated waiting ticket ordered by enqueue time with a short expiration", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local a, b = world.players.add({ UserId = 1 }), world.players.add({ UserId = 2 })
		local id = enqueue(world, mm, { a }, "duel", 1200, "eu")
		local value, sortKey, ttl = ticket(shared, "duel", id)
		expect(value.status).toBe("waiting")
		expect(value.size).toBe(1)
		expect(value.members[1]).toBe(1)
		expect(sortKey).toBe(value.enqueuedAt)
		expect(ttl).toBeCloseTo(30, 1)
		local _, reason = enqueue(world, mm, { a }, "duel")
		expect(reason).toBe("player unavailable")
		_, reason = enqueue(world, mm, { b }, "nope")
		expect(reason).toBe("unknown mode")
		_, reason = enqueue(world, mm, { b, world.players.add() }, "duel")
		expect(reason).toBe("party size")
		_, reason = enqueue(world, mm, { b }, "duel", 0 / 0)
		expect(reason).toBe("invalid skill")
	end)

	it("keeps tickets alive with heartbeats and lets a crashed lobby's tickets expire", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local id = enqueue(world, mm, { world.players.add() }, "duel")
		world:call(function()
			mm:start()
		end)
		world:advance(90)
		expect(ticket(shared, "duel", id)).never.toBeNil()
		mm:stop()
		world:advance(40)
		expect(ticket(shared, "duel", id)).toBeNil()
	end)

	it("cancels a waiting ticket and shrinks or cancels a party when members leave", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local solo = world.players.add()
		local soloId = enqueue(world, mm, { solo }, "duel")
		expect(world:call(function()
			return mm:cancel(solo)
		end)).toBe(true)
		expect(ticket(shared, "duel", soloId)).toBeNil()
		local a, b = world.players.add(), world.players.add()
		local partyId = enqueue(world, mm, { a, b }, "squad")
		world:call(function()
			mm:start()
		end)
		world.players.remove(a)
		world:advance(1)
		local value = ticket(shared, "squad", partyId)
		expect(value.size).toBe(1)
		expect(value.members[1]).toBe(b.UserId)
		world.players.remove(b)
		world:advance(1)
		expect(ticket(shared, "squad", partyId)).toBeNil()
		expect(mm:ticketOf(b)).toBeNil()
	end)

	it("leaves no stale ticket when members leave while the ticket is being written", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		world:call(function()
			mm:start()
		end)
		local solo = world.players.add()
		shared.memoryStore:stallNext({ method = "SetAsync", map = "MM_Tickets_duel" }, 1)
		local pending = world:start(function()
			return mm:enqueue({ solo }, "duel", 1000, "eu")
		end)
		world:advance(0.1)
		world.players.remove(solo)
		world:advance(2)
		expect(pending.finished).toBe(true)
		expect(pending.result()).toBeNil()
		expect(shared.memoryStore:size("MM_Tickets_duel")).toBe(0)

		local a, b = world.players.add(), world.players.add()
		shared.memoryStore:stallNext({ method = "SetAsync", map = "MM_Tickets_squad" }, 1)
		local party = world:start(function()
			return mm:enqueue({ a, b }, "squad", 1000, "eu")
		end)
		world:advance(0.1)
		world.players.remove(a)
		world:advance(2)
		local id = party.result()
		expect(id).never.toBeNil()
		local value = ticket(shared, "squad", id)
		expect(value.size).toBe(1)
		expect(value.members[1]).toBe(b.UserId)
	end)

	it("stays within the documented request-unit budget for a busy lobby", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		for _ = 1, 10 do
			enqueue(world, mm, { world.players.add() }, "squad")
		end
		world:call(function()
			mm:start()
		end)
		world:advance(300)
		expect(shared.memoryStore:peakUnitsPerMinute()).toBeLessThan(0.25 * (1000 + 120 * 10))
	end)
end)

describe("Matchmaker matching", function()
	it("forms one match from the oldest compatible tickets and leaves the rest waiting", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local ids = {}
		for userId = 1, 3 do
			ids[userId] = enqueue(world, mm, { world.players.add({ UserId = userId }) }, "duel")
			world:advance(1)
		end
		tick(world, mm)
		local ready = matches(shared, "ready")
		expect(#ready).toBe(1)
		table.sort(ready[1].members)
		expect(ready[1].members).toEqual({ 1, 2 })
		expect(ready[1].placeId).toBe(2001)
		for userId = 1, 2 do
			local value = ticket(shared, "duel", ids[userId])
			expect(value.status).toBe("matched")
			expect(value.matchId).toBe(ready[1].matchId)
			expect(value.serverId).toBe(ready[1].serverId)
		end
		expect(ticket(shared, "duel", ids[3]).status).toBe("waiting")
	end)

	it("widens the skill window with wait time", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		enqueue(world, mm, { world.players.add() }, "duel", 1000)
		enqueue(world, mm, { world.players.add() }, "duel", 1300)
		tick(world, mm)
		expect(#matches(shared)).toBe(0)
		world:advance(10)
		tick(world, mm)
		expect(#matches(shared)).toBe(0)
		world:advance(15)
		tick(world, mm)
		expect(#matches(shared, "ready")).toBe(1)
	end)

	it("mixes regions only after regionAfter", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		enqueue(world, mm, { world.players.add() }, "duel", 1000, "eu")
		enqueue(world, mm, { world.players.add() }, "duel", 1000, "us")
		world:advance(10)
		tick(world, mm)
		expect(#matches(shared)).toBe(0)
		world:advance(12)
		tick(world, mm)
		expect(#matches(shared, "ready")).toBe(1)
	end)

	it("fills a match from whole parties without splitting or overfilling them", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local p = {}
		for userId = 1, 5 do
			p[userId] = world.players.add({ UserId = userId })
		end
		local pair = enqueue(world, mm, { p[1], p[2] }, "squad")
		local single = enqueue(world, mm, { p[3] }, "squad")
		local other = enqueue(world, mm, { p[4], p[5] }, "squad")
		tick(world, mm)
		local ready = matches(shared, "ready")
		expect(#ready).toBe(1)
		table.sort(ready[1].members)
		expect(ready[1].members).toEqual({ 1, 2, 4, 5 })
		expect(ticket(shared, "squad", pair).status).toBe("matched")
		expect(ticket(shared, "squad", other).status).toBe("matched")
		expect(ticket(shared, "squad", single).status).toBe("waiting")
	end)

	it("lets only the lease holder match and fails over after the lease expires", function()
		local shared = cluster()
		local worldA, a = lobby(shared)
		local worldB, b = lobby(shared)
		enqueue(worldB, b, { worldB.players.add() }, "duel")
		enqueue(worldB, b, { worldB.players.add() }, "duel")
		local first = worldA:start(function()
			a:tick()
		end)
		local second = worldB:start(function()
			b:tick()
		end)
		worldA:settle()
		first.result()
		second.result()
		expect(a:isLeader("duel") ~= b:isLeader("duel")).toBe(true)
		expect(#matches(shared, "ready")).toBe(1)
		tick(worldB, b)
		expect(b:isLeader("duel")).toBe(false)
		worldB:call(function()
			b:start()
		end)
		worldB:advance(20)
		expect(b:isLeader("duel")).toBe(true)
		enqueue(worldB, b, { worldB.players.add() }, "duel")
		enqueue(worldB, b, { worldB.players.add() }, "duel")
		worldB:advance(6)
		expect(#matches(shared, "ready")).toBe(2)
	end)

	it("never lets a stalled matcher claim tickets another matcher already matched", function()
		local shared = cluster()
		local worldA, a = lobby(shared)
		local worldB, b = lobby(shared)
		local ids = {
			enqueue(worldB, b, { worldB.players.add() }, "duel"),
			enqueue(worldB, b, { worldB.players.add() }, "duel"),
		}
		shared.memoryStore:stallNext({ method = "SetAsync", map = "MM_Matches", server = worldA.jobId }, 20)
		local stalled = worldA:start(function()
			a:tick()
		end)
		worldA:advance(16)
		tick(worldB, b)
		expect(b:isLeader("duel")).toBe(true)
		worldA:advance(10)
		stalled.result()
		local ready = matches(shared, "ready")
		expect(#ready).toBe(1)
		expect(#matches(shared)).toBe(1)
		for _, id in ids do
			expect(ticket(shared, "duel", id).matchId).toBe(ready[1].matchId)
		end
	end)

	it("claims no ticket until the match record is written", function()
		local shared = cluster()
		local world, mm = lobby(shared)
		local ids = {
			enqueue(world, mm, { world.players.add() }, "duel"),
			enqueue(world, mm, { world.players.add() }, "duel"),
		}
		shared.memoryStore:failNext(1, { method = "SetAsync", map = "MM_Matches" })
		shared.memoryStore:stallNext({ method = "UpdateAsync", map = "MM_Matches" }, 30)
		world:start(function()
			mm:tick()
		end)
		world:advance(5)
		expect(#matches(shared)).toBe(0)
		for _, id in ids do
			local value = ticket(shared, "duel", id)
			expect(value.status).toBe("waiting")
			expect(value.matchId).toBeNil()
		end
		shared.memoryStore:clearFaults()
		tick(world, mm)
		expect(#matches(shared, "ready")).toBe(1)
	end)

	it("releases claimed tickets and drops the record when a claim fails", function()
		local shared = cluster()
		local worldA, a = lobby(shared)
		local worldB, b = lobby(shared)
		local first = enqueue(worldB, b, { worldB.players.add() }, "duel")
		worldB:advance(1)
		local second = enqueue(worldB, b, { worldB.players.add() }, "duel")
		shared.memoryStore:failNext(1, { method = "UpdateAsync", key = second, server = worldA.jobId })
		tick(worldA, a)
		expect(#matches(shared)).toBe(0)
		local value = ticket(shared, "duel", first)
		expect(value.status).toBe("waiting")
		expect(value.matchId).toBeNil()
	end)
end)

describe("Matchmaker hand-off", function()
	it("teleports every lobby's party to one reserved server with non-secret teleport data", function()
		local shared = cluster()
		local worldA, a = lobby(shared)
		local worldB, b = lobby(shared)
		local worldC, c = lobby(shared)
		local pb, pc = worldB.players.add({ UserId = 11 }), worldC.players.add({ UserId = 12 })
		local idB = enqueue(worldB, b, { pb }, "duel")
		local idC = enqueue(worldC, c, { pc }, "duel")
		tick(worldA, a)
		local record = matches(shared, "ready")[1]
		worldB:call(function()
			b:start()
		end)
		worldC:call(function()
			c:start()
		end)
		worldB:advance(3)
		local requests = {}
		for _, request in worldB.teleport.requests do
			table.insert(requests, request)
		end
		for _, request in worldC.teleport.requests do
			table.insert(requests, request)
		end
		expect(#requests).toBe(2)
		for _, request in requests do
			expect(request.placeId).toBe(2001)
			expect(request.reservedServerId).toBe(record.serverId)
			expect(request.teleportData).toEqual({ matchId = record.matchId, mode = "duel" })
		end
		expect(pb.Parent).toBeNil()
		expect(pc.Parent).toBeNil()
		expect(ticket(shared, "duel", idB)).toBeNil()
		expect(ticket(shared, "duel", idC)).toBeNil()

		local worldD, _, events = destination(shared, record.serverId)
		for _, request in requests do
			for _, player in request.players do
				worldD.players.add({ UserId = player.UserId, joinData = { TeleportData = request.teleportData } })
			end
		end
		worldD:advance(1)
		expect(#events.ready).toBe(1)
		expect(events.ready[1].reason).toBe("complete")
		expect(#events.ready[1].players).toBe(2)
	end)

	it("waits for the match to be confirmed and requeues a claim that never is", function()
		local shared = cluster()
		local worldA, a = lobby(shared, { leaseTtl = 1000 })
		local worldB, b = lobby(shared)
		local first = worldB.players.add()
		local id = enqueue(worldB, b, { first }, "duel")
		enqueue(worldB, b, { worldB.players.add() }, "duel")
		local _, sortKey = ticket(shared, "duel", id)
		shared.memoryStore:stallNext({ method = "UpdateAsync", map = "MM_Matches", server = worldA.jobId }, 1000)
		worldA:start(function()
			a:tick()
		end)
		worldA:advance(1)
		expect(ticket(shared, "duel", id).status).toBe("matched")
		worldB:call(function()
			b:start()
		end)
		worldB:advance(30)
		expect(#worldB.teleport.requests).toBe(0)
		local value, requeuedKey = ticket(shared, "duel", id)
		expect(value.status).toBe("waiting")
		expect(requeuedKey).toBe(sortKey)
		expect(select(2, b:ticketOf(first))).toBe("waiting")
	end)

	it("retries a failing TeleportAsync and requeues the party at its original place", function()
		local shared = cluster()
		local world, mm, requeued = lobby(shared)
		local player = world.players.add()
		local id = enqueue(world, mm, { player }, "duel")
		enqueue(world, mm, { world.players.add() }, "duel")
		local _, sortKey = ticket(shared, "duel", id)
		world.teleport.handler = function()
			return "error", "HTTP 503 (injected)"
		end
		tick(world, mm)
		tick(world, mm)
		world:advance(5)
		expect(#world.teleport.requests).toBe(6)
		local value, key = ticket(shared, "duel", id)
		expect(value.status).toBe("waiting")
		expect(value.matchId).toBeNil()
		expect(key).toBe(sortKey)
		expect(select(2, mm:ticketOf(player))).toBe("waiting")
		expect(requeued[1].reason).toBe("teleport error")
	end)

	it("retries TeleportInitFailed with the provided options and requeues after the limit", function()
		local shared = cluster()
		local world, mm, requeued = lobby(shared)
		local unlucky, lucky = world.players.add({ UserId = 21 }), world.players.add({ UserId = 22 })
		local id = enqueue(world, mm, { unlucky }, "duel")
		enqueue(world, mm, { lucky }, "duel")
		world.teleport.handler = function()
			return { [21] = Enum.TeleportResult.Failure }
		end
		world:call(function()
			mm:start()
		end)
		world:advance(12)
		local sent = {}
		for _, request in world.teleport.requests do
			if request.players[1] == unlucky or request.players[2] == unlucky then
				table.insert(sent, request)
			end
		end
		expect(#sent).toBe(3)
		for _, request in sent do
			expect(request.reservedServerId).toBe(sent[1].reservedServerId)
		end
		expect(lucky.Parent).toBeNil()
		expect(unlucky.Parent).never.toBeNil()
		expect(ticket(shared, "duel", id).status).toBe("waiting")
		expect(select(2, mm:ticketOf(unlucky))).toBe("waiting")
		expect(requeued[1].reason).toBe("teleport init failed")
	end)

	it("re-sends to players who never leave and requeues them after the limit", function()
		local shared = cluster()
		local world, mm, requeued = lobby(shared)
		local player = world.players.add()
		enqueue(world, mm, { player }, "duel")
		enqueue(world, mm, { world.players.add() }, "duel")
		world.teleport.handler = function()
			return "stall"
		end
		world:call(function()
			mm:start()
		end)
		world:advance(60)
		expect(#world.teleport.requests).toBeGreaterThan(2)
		expect(requeued[1].reason).toBe("never departed")
		expect(player.Parent).never.toBeNil()
	end)
end)

describe("Matchmaker arrivals", function()
	it("admits players from the match record and never from teleport data", function()
		local shared = cluster()
		putRecord(shared, "server-1", { 1, 2 })
		local world, receiver, events = destination(shared, "server-1")
		local member = world.players.add({ UserId = 1, joinData = { TeleportData = { matchId = "match-1" } } })
		local intruder = world.players.add({ UserId = 3, joinData = { TeleportData = { matchId = "match-1" } } })
		world:advance(1)
		expect(receiver:isAdmitted(member)).toBe(true)
		expect(receiver:isAdmitted(intruder)).toBe(false)
		expect(world.players.kickMessage(intruder)).never.toBeNil()
		local other = world.players.add({ UserId = 2, joinData = { TeleportData = { matchId = "spoofed" } } })
		world:advance(1)
		expect(receiver:isAdmitted(other)).toBe(true)
		expect(#events.ready).toBe(1)
		expect(events.ready[1].reason).toBe("complete")
		expect(#events.ready[1].players).toBe(2)
	end)

	it("starts at the arrival timeout with enough players and rejects late arrivals", function()
		local shared = cluster()
		putRecord(shared, "server-2", { 1, 2, 3 })
		local world, receiver, events = destination(shared, "server-2", { minPlayers = 2 })
		world.players.add({ UserId = 1 })
		world.players.add({ UserId = 2 })
		world:advance(30)
		expect(#events.ready).toBe(0)
		world:advance(31)
		expect(#events.ready).toBe(1)
		expect(events.ready[1].reason).toBe("timeout")
		expect(#events.ready[1].players).toBe(2)
		local late = world.players.add({ UserId = 3 })
		world:advance(1)
		expect(receiver:isAdmitted(late)).toBe(false)
	end)

	it("abandons the match when too few players arrive", function()
		local shared = cluster()
		putRecord(shared, "server-3", { 1, 2, 3 })
		local world, _, events = destination(shared, "server-3", { minPlayers = 3 })
		world.players.add({ UserId = 1 })
		world.players.add({ UserId = 2 })
		world:advance(61)
		expect(#events.ready).toBe(0)
		expect(#events.abandoned).toBe(1)
		expect(events.abandoned[1].reason).toBe("timeout")
	end)

	it("rejects everyone when the server has no match record", function()
		local shared = cluster()
		local world, receiver, events = destination(shared, "")
		local player = world.players.add({ UserId = 1, joinData = { TeleportData = { matchId = "match-1" } } })
		world:advance(1)
		expect(receiver:isAdmitted(player)).toBe(false)
		expect(world.players.kickMessage(player)).never.toBeNil()
		expect(events.abandoned[1].reason).toBe("no match record")
	end)

	it("hands admitted players to RoundService", function()
		local shared = cluster()
		putRecord(shared, "server-4", { 1, 2 })
		local round
		local world, receiver = destination(shared, "server-4", {
			onReady = function(players)
				round = { players = players }
			end,
		})
		local RoundService = world:require("ServerScriptService.Server.RoundService")
		world.players.add({ UserId = 1 })
		world.players.add({ UserId = 2 })
		world:advance(1)
		expect(#round.players).toBe(2)
		local service = world:call(function()
			return RoundService.new({
				minPlayers = #round.players,
				intermission = 0,
				roundLength = 60,
				results = 5,
				isEligible = function(player)
					return receiver:isAdmitted(player)
				end,
			})
		end)
		world:call(function()
			service:update(0)
			service:update(0)
		end)
		expect(service:state()).toBe("Playing")
		expect(#service:alive()).toBe(2)
	end)
end)
