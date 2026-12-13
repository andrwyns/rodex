--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local MODES = {
	squad = {
		placeId = 2002,
		players = 4,
		maxPartySize = 2,
		skill = { base = 100, perSecond = 10, max = 400 },
		regionAfter = 20,
	},
}

local function cluster()
	local scheduler = World.Scheduler.new()
	return { scheduler = scheduler, memoryStore = World.MemoryStoreBackend.new(scheduler) }
end

local function lobby(shared, options)
	local world = World.new({ project = "roblox", scheduler = shared.scheduler, memoryStore = shared.memoryStore })
	local Matchmaker = world:require("ServerScriptService.Server.Matchmaker")
	local mm = world:call(function()
		local opts = {
			modes = MODES,
			heartbeat = 5,
			ticketTtl = 30,
			leaseTtl = 15,
			claimTimeout = 20,
			retryDelay = 1,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return Matchmaker.new(opts)
	end)
	return world, mm
end

local function enqueue(world, mm, players, skill, region)
	return world:call(function()
		return mm:enqueue(players, "squad", skill or 1000, region or "eu")
	end)
end

local function tick(world, mm)
	world:call(function()
		mm:tick()
	end)
end

local function ticket(shared, id)
	return shared.memoryStore:peek("MM_Tickets_squad", id)
end

local function slot(shared, serverId)
	return shared.memoryStore:peek("MM_Slots_squad", serverId)
end

local function record(shared, serverId)
	return shared.memoryStore:peek("MM_Matches", serverId)
end

local function matchCount(shared)
	local count = 0
	for key in shared.memoryStore:_map("MM_Matches") do
		if shared.memoryStore:peek("MM_Matches", key) then
			count += 1
		end
	end
	return count
end

local function running(shared, serverId, members, options)
	shared.memoryStore:put("MM_Matches", serverId, {
		matchId = "match-" .. serverId,
		mode = "squad",
		placeId = 2002,
		members = members,
		tickets = {},
		status = "ready",
		skill = 1000,
		region = "eu",
	}, 300)
	local world = World.new({
		project = "roblox",
		scheduler = shared.scheduler,
		memoryStore = shared.memoryStore,
		privateServerId = serverId,
	})
	local Matchmaker = world:require("ServerScriptService.Server.Matchmaker")
	local events = { ready = {}, backfilled = {}, rejected = {} }
	local receiver = world:call(function()
		local opts = {
			arrivalTimeout = 60,
			heartbeat = 5,
			slotTtl = 30,
			onReady = function(players, value, reason)
				table.insert(events.ready, { players = players, record = value, reason = reason })
			end,
			onBackfilled = function(player, value)
				table.insert(events.backfilled, { player = player, record = value })
			end,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return Matchmaker.receive(opts):start()
	end)
	local players = {}
	for _, userId in members do
		players[userId] = world.players.add({ UserId = userId })
	end
	world:advance(1)
	return world, receiver, events, players
end

local function open(world, receiver, capacity)
	return world:call(function()
		return receiver:openSlots(capacity)
	end)
end

describe("Matchmaker backfill", function()
	it("fills advertised slots before forming a new match and admits only listed members", function()
		local shared = cluster()
		local worldD, receiver, events, original = running(shared, "server-1", { 1, 2, 3, 4 })
		expect(#events.ready).toBe(1)
		worldD.players.remove(original[3])
		worldD.players.remove(original[4])
		expect(open(worldD, receiver, 4)).toBe(2)
		local advert = slot(shared, "server-1")
		expect(advert.open).toBe(2)
		expect(advert.matchId).toBe("match-server-1")
		expect(advert.skill).toBe(1000)
		expect(advert.region).toBe("eu")

		local worldL, mm = lobby(shared)
		local p = {}
		for userId = 11, 14 do
			p[userId] = worldL.players.add({ UserId = userId })
		end
		local pair = enqueue(worldL, mm, { p[11], p[12] })
		worldL:advance(1)
		local first = enqueue(worldL, mm, { p[13] })
		local second = enqueue(worldL, mm, { p[14] })
		tick(worldL, mm)
		expect(matchCount(shared)).toBe(1)
		local claimed = ticket(shared, pair)
		expect(claimed.status).toBe("matched")
		expect(claimed.serverId).toBe("server-1")
		expect(claimed.matchId).toBe("match-server-1")
		expect(claimed.fillId).never.toBeNil()
		expect(ticket(shared, first).status).toBe("waiting")
		expect(ticket(shared, second).status).toBe("waiting")
		local fills = record(shared, "server-1").fills
		expect(#fills).toBe(1)
		expect(fills[1].status).toBe("ready")
		expect(fills[1].members).toEqual({ 11, 12 })
		expect(slot(shared, "server-1").open).toBe(0)
		expect(mm:stats().filled).toBe(1)
		worldD:advance(6)
		expect(slot(shared, "server-1").open).toBe(0)

		worldL:call(function()
			mm:start()
		end)
		worldL:advance(3)
		expect(#worldL.teleport.requests).toBe(1)
		local request = worldL.teleport.requests[1]
		expect(request.placeId).toBe(2002)
		expect(request.reservedServerId).toBe("server-1")
		expect(request.teleportData).toEqual({ matchId = "match-server-1", mode = "squad" })
		expect(#request.players).toBe(2)
		expect(p[11].Parent).toBeNil()

		local joined = {}
		for _, player in request.players do
			joined[player.UserId] =
				worldD.players.add({ UserId = player.UserId, joinData = { TeleportData = request.teleportData } })
		end
		local intruder = worldD.players.add({ UserId = 99, joinData = { TeleportData = request.teleportData } })
		worldD:advance(1)
		expect(receiver:isAdmitted(joined[11])).toBe(true)
		expect(receiver:isAdmitted(joined[12])).toBe(true)
		expect(receiver:isAdmitted(intruder)).toBe(false)
		expect(worldD.players.kickMessage(intruder)).never.toBeNil()
		expect(#events.backfilled).toBe(2)
		expect(#receiver:admitted()).toBe(4)
		worldD:advance(6)
		expect(slot(shared, "server-1").open).toBe(0)
		worldD.players.remove(joined[12])
		worldD:advance(12)
		expect(#worldL.teleport.requests).toBe(2)
		expect(worldL.teleport.requests[2].players).toEqual({ p[13] })
		expect(worldL.teleport.requests[2].reservedServerId).toBe("server-1")
		expect(ticket(shared, second).status).toBe("waiting")
	end)

	it("keeps parties whole and respects the skill and region windows", function()
		local shared = cluster()
		local worldD, receiver, _, original = running(shared, "server-2", { 1, 2, 3, 4 })
		worldD.players.remove(original[4])
		expect(open(worldD, receiver, 4)).toBe(1)
		local worldL, mm = lobby(shared)
		local pair = enqueue(worldL, mm, { worldL.players.add(), worldL.players.add() }, 1000, "eu")
		worldL:advance(1)
		local far = enqueue(worldL, mm, { worldL.players.add() }, 2000, "eu")
		local abroad = enqueue(worldL, mm, { worldL.players.add() }, 1000, "us")
		local near = enqueue(worldL, mm, { worldL.players.add() }, 1050, "eu")
		tick(worldL, mm)
		expect(ticket(shared, pair).status).toBe("waiting")
		expect(ticket(shared, far).status).toBe("waiting")
		expect(ticket(shared, abroad).status).toBe("waiting")
		local value = ticket(shared, near)
		expect(value.status).toBe("matched")
		expect(value.serverId).toBe("server-2")
		expect(slot(shared, "server-2").open).toBe(0)
	end)

	it("withdraws slots that stop being refreshed or are closed", function()
		local shared = cluster()
		local worldD, receiver, _, original = running(shared, "server-3", { 1, 2, 3, 4 })
		worldD.players.remove(original[3])
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		shared.memoryStore:failWhile(function(request)
			return request.server == worldD.jobId
		end)
		worldD:advance(25)
		expect(slot(shared, "server-3")).never.toBeNil()
		worldD:advance(6)
		expect(slot(shared, "server-3")).toBeNil()
		local worldL, mm = lobby(shared)
		local a = enqueue(worldL, mm, { worldL.players.add() })
		local b = enqueue(worldL, mm, { worldL.players.add() })
		tick(worldL, mm)
		expect(ticket(shared, a).status).toBe("waiting")
		expect(ticket(shared, b).status).toBe("waiting")
		expect(mm:stats().filled).toBe(0)
		expect(record(shared, "server-3").fills).toBeNil()

		local other = cluster()
		local worldE, closing, _, players = running(other, "server-4", { 1, 2 })
		worldE.players.remove(players[2])
		expect(open(worldE, closing, 2)).toBe(1)
		worldE:call(function()
			closing:closeSlots()
		end)
		expect(other.memoryStore:peek("MM_Slots_squad", "server-4")).toBeNil()
		worldE:advance(12)
		expect(other.memoryStore:peek("MM_Slots_squad", "server-4")).toBeNil()
	end)

	it("never lets two matchers fill the same slots", function()
		local shared = cluster()
		local worldD, receiver, _, original = running(shared, "server-5", { 1, 2, 3, 4 })
		worldD.players.remove(original[3])
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		local worldL, owner = lobby(shared)
		local early = {
			enqueue(worldL, owner, { worldL.players.add() }),
			enqueue(worldL, owner, { worldL.players.add() }),
		}
		local worldA, a = lobby(shared)
		local worldB, b = lobby(shared)
		a._leader.squad = true
		b._leader.squad = true
		shared.memoryStore:stallNext({ method = "UpdateAsync", map = "MM_Slots_squad", server = worldA.jobId }, 10)
		local stalled = worldA:start(function()
			a:_match("squad", MODES.squad)
		end)
		worldA:advance(1)
		local saved = {}
		for index, id in early do
			local value, sortKey = ticket(shared, id)
			saved[index] = { value = value, sortKey = sortKey }
			local hidden = table.clone(value)
			hidden.status = "matched"
			shared.memoryStore:put("MM_Tickets_squad", id, hidden, 30, sortKey)
		end
		local late = {
			enqueue(worldL, owner, { worldL.players.add() }),
			enqueue(worldL, owner, { worldL.players.add() }),
		}
		worldB:call(function()
			b:_match("squad", MODES.squad)
		end)
		for index, id in early do
			shared.memoryStore:put("MM_Tickets_squad", id, saved[index].value, 30, saved[index].sortKey)
		end
		worldA:advance(15)
		stalled.result()
		local fills = record(shared, "server-5").fills
		expect(#fills).toBe(1)
		expect(#fills[1].members).toBe(2)
		for _, id in late do
			expect(ticket(shared, id).fillId).toBe(fills[1].id)
		end
		for _, id in early do
			expect(ticket(shared, id).status).toBe("waiting")
		end
		expect(slot(shared, "server-5").open).toBe(0)
		expect(a:stats().filled).toBe(0)
		expect(a:stats().aborted).toBe(1)
	end)

	it("teleports and admits backfilled players only after the fill is confirmed", function()
		local shared = cluster()
		local worldD, receiver, events, original = running(shared, "server-6", { 1, 2, 3, 4 })
		worldD.players.remove(original[3])
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		local worldL, owner = lobby(shared)
		local first = enqueue(worldL, owner, { worldL.players.add({ UserId = 21 }) })
		local second = enqueue(worldL, owner, { worldL.players.add({ UserId = 22 }) })
		local worldM, matcher = lobby(shared, { leaseTtl = 1000 })
		shared.memoryStore:stallNext({ method = "UpdateAsync", key = second, server = worldM.jobId }, 12)
		worldL:call(function()
			owner:start()
		end)
		worldM:start(function()
			matcher:tick()
		end)
		worldL:advance(8)
		local claimed = ticket(shared, first)
		expect(claimed.status).toBe("matched")
		expect(claimed.fillId).never.toBeNil()
		expect(record(shared, "server-6").fills[1].status).toBe("forming")
		expect(#worldL.teleport.requests).toBe(0)
		local early = worldD.players.add({ UserId = 21 })
		worldD:advance(1)
		expect(receiver:isAdmitted(early)).toBe(false)
		expect(#events.backfilled).toBe(0)
		worldL:advance(10)
		expect(record(shared, "server-6").fills[1].status).toBe("ready")
		expect(#worldL.teleport.requests).toBe(2)
		for _, request in worldL.teleport.requests do
			expect(request.reservedServerId).toBe("server-6")
		end
		local arrived = worldD.players.add({ UserId = 21 })
		worldD:advance(1)
		expect(receiver:isAdmitted(arrived)).toBe(true)
	end)

	it("claims no ticket for a fill until the match record lists it", function()
		local shared = cluster()
		local worldD, receiver, _, original = running(shared, "server-9", { 1, 2, 3, 4 })
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		local worldL, owner = lobby(shared)
		local id = enqueue(worldL, owner, { worldL.players.add() })
		local worldM, matcher = lobby(shared)
		local touched = 0
		shared.memoryStore:failWhile(function(request)
			if request.server == worldM.jobId and request.key == id then
				touched += 1
			end
			return false
		end)
		shared.memoryStore:failNext(1, { method = "UpdateAsync", map = "MM_Matches", server = worldM.jobId })
		tick(worldM, matcher)
		expect(touched).toBe(0)
		expect(matcher:stats().aborted).toBe(1)
		local value = ticket(shared, id)
		expect(value.status).toBe("waiting")
		expect(value.fillId).toBeNil()
		expect(record(shared, "server-9").fills).toBeNil()
		expect(slot(shared, "server-9").open).toBe(1)
	end)

	it("returns reserved slots and claims when a fill fails", function()
		local shared = cluster()
		local worldD, receiver, _, original = running(shared, "server-7", { 1, 2, 3, 4 })
		worldD.players.remove(original[3])
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		local worldL, owner = lobby(shared)
		local first = enqueue(worldL, owner, { worldL.players.add() })
		local second = enqueue(worldL, owner, { worldL.players.add() })
		local worldM, matcher = lobby(shared)
		shared.memoryStore:failNext(1, { method = "UpdateAsync", key = second, server = worldM.jobId })
		tick(worldM, matcher)
		expect(matcher:stats().aborted).toBe(1)
		local value = ticket(shared, first)
		expect(value.status).toBe("waiting")
		expect(value.fillId).toBeNil()
		expect(#record(shared, "server-7").fills).toBe(0)
		local advert = slot(shared, "server-7")
		expect(advert.open).toBe(2)
		expect(#advert.fills).toBe(0)
		tick(worldM, matcher)
		expect(matcher:stats().filled).toBe(1)
	end)

	it("reopens slots and refuses late arrivals when backfilled players never come", function()
		local shared = cluster()
		local worldD, receiver, events, original = running(shared, "server-8", { 1, 2, 3, 4 })
		worldD.players.remove(original[4])
		open(worldD, receiver, 4)
		local worldL, owner = lobby(shared)
		enqueue(worldL, owner, { worldL.players.add({ UserId = 31 }) })
		tick(worldL, owner)
		expect(#record(shared, "server-8").fills).toBe(1)
		worldD:advance(30)
		expect(slot(shared, "server-8").open).toBe(0)
		worldD:advance(36)
		expect(slot(shared, "server-8").open).toBe(1)
		expect(#record(shared, "server-8").fills).toBe(0)
		local late = worldD.players.add({ UserId = 31 })
		worldD:advance(1)
		expect(receiver:isAdmitted(late)).toBe(false)
		expect(#events.backfilled).toBe(0)
	end)
end)
