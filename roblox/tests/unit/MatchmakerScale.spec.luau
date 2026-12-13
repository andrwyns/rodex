--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local MODES = {
	duel = { placeId = 2001, players = 2, maxPartySize = 1 },
	squad = { placeId = 2002, players = 4, maxPartySize = 2 },
}

local function cluster()
	local scheduler = World.Scheduler.new()
	return { scheduler = scheduler, memoryStore = World.MemoryStoreBackend.new(scheduler) }
end

local function lobby(shared, options)
	local world = World.new({ project = "roblox", scheduler = shared.scheduler, memoryStore = shared.memoryStore })
	local Matchmaker = world:require("ServerScriptService.Server.Matchmaker")
	local mm = world:call(function()
		local opts = { modes = MODES, heartbeat = 5, ticketTtl = 30, leaseTtl = 15, claimTimeout = 20 }
		for key, value in options or {} do
			opts[key] = value
		end
		return Matchmaker.new(opts)
	end)
	return world, mm
end

local function mapName(mode, shard)
	return if shard <= 1 then "MM_Tickets_" .. mode else "MM_Tickets" .. shard .. "_" .. mode
end

local function seed(shared, world, count, describeTicket)
	local base = math.floor(world:now()) - 1000
	local tickets = {}
	for index = 1, count do
		local spec = describeTicket and describeTicket(index) or {}
		local key = string.format("t%04d", index)
		local shard = spec.shard or 1
		shared.memoryStore:put(mapName("duel", shard), key, {
			mode = "duel",
			members = { 100000 + index },
			size = 1,
			skill = 1000,
			region = spec.region or "eu",
			enqueuedAt = base + index,
			status = "waiting",
		}, 600, base + index)
		tickets[index] = { key = key, map = mapName("duel", shard) }
	end
	return tickets
end

local function status(shared, entry)
	local value = shared.memoryStore:peek(entry.map, entry.key)
	return value and value.status
end

local function ready(shared)
	local list = {}
	for key in shared.memoryStore:_map("MM_Matches") do
		local value = shared.memoryStore:peek("MM_Matches", key)
		if value and value.status == "ready" then
			value.serverId = key
			table.insert(list, value)
		end
	end
	return list
end

local function tick(world, mm)
	world:call(function()
		mm:tick()
	end)
end

describe("Matchmaker scale", function()
	it("matches more than 200 waiting tickets oldest first with bounded work per tick", function()
		local shared = cluster()
		local world, mm = lobby(shared, { matchesPerTick = 10 })
		local tickets = seed(shared, world, 250)
		tick(world, mm)
		local stats = mm:stats()
		expect(stats.formed).toBe(10)
		expect(stats.rangeReads).toBe(4)
		expect(stats.scanned).toBe(250)
		expect(stats.rangeUnits).toBe(252)
		expect(shared.memoryStore:callCount("GetRangeAsync")).toBe(stats.rangeReads)
		for index, entry in tickets do
			expect(status(shared, entry)).toBe(if index <= 20 then "matched" else "waiting")
		end
		for _ = 1, 12 do
			local before = mm:stats()
			tick(world, mm)
			local after = mm:stats()
			expect(after.formed - before.formed).toBeLessThan(11)
			expect(after.rangeUnits - before.rangeUnits).toBeLessThan(400 + 2 + 50 + 2)
		end
		local seen = {}
		local records = ready(shared)
		expect(#records).toBe(125)
		for _, record in records do
			expect(#record.tickets).toBe(2)
			for _, key in record.tickets do
				expect(seen[key]).toBeNil()
				seen[key] = true
			end
		end
		for _, entry in tickets do
			expect(status(shared, entry)).toBe("matched")
		end
	end)

	it("sweeps past unmatchable old tickets so younger ones are not starved", function()
		local shared = cluster()
		local world, mm = lobby(shared, { scanLimit = 20 })
		local tickets = seed(shared, world, 30, function(index)
			return { region = if index > 28 then "eu" else "r" .. index }
		end)
		tick(world, mm)
		expect(mm:stats().formed).toBe(0)
		expect(mm:stats().scanned).toBe(20)
		tick(world, mm)
		expect(mm:stats().formed).toBe(1)
		expect(status(shared, tickets[29])).toBe("matched")
		expect(status(shared, tickets[30])).toBe("matched")
		expect(status(shared, tickets[1])).toBe("waiting")
		tick(world, mm)
		tick(world, mm)
		expect(mm:stats().formed).toBe(1)
		expect(mm:stats().rangeReads).toBe(16)
	end)

	it("routes each party to a shard by user ID, keeps it there and matches across shards", function()
		local shared = cluster()
		local world, mm = lobby(shared, { shards = 4 })
		local a = world.players.add({ UserId = 5 })
		local first = world:call(function()
			return mm:enqueue({ a }, "duel", 1000, "eu")
		end)
		expect(shared.memoryStore:peek("MM_Tickets2_duel", first)).never.toBeNil()
		expect(shared.memoryStore:peek("MM_Tickets_duel", first)).toBeNil()
		local pair = world:call(function()
			return mm:enqueue(
				{ world.players.add({ UserId = 7 }), world.players.add({ UserId = 4 }) },
				"squad",
				1000,
				"eu"
			)
		end)
		expect(shared.memoryStore:peek("MM_Tickets_squad", pair)).never.toBeNil()
		local cancelled = world.players.add({ UserId = 10 })
		local doomed = world:call(function()
			return mm:enqueue({ cancelled }, "squad", 1000, "eu")
		end)
		expect(shared.memoryStore:peek("MM_Tickets3_squad", doomed)).never.toBeNil()
		expect(world:call(function()
			return mm:cancel(cancelled)
		end)).toBe(true)
		expect(shared.memoryStore:peek("MM_Tickets3_squad", doomed)).toBeNil()
		world:call(function()
			mm:start()
		end)
		world:advance(60)
		expect(shared.memoryStore:peek("MM_Tickets2_duel", first).status).toBe("waiting")
		local b = world.players.add({ UserId = 6 })
		local second = world:call(function()
			return mm:enqueue({ b }, "duel", 1000, "eu")
		end)
		expect(shared.memoryStore:peek("MM_Tickets3_duel", second)).never.toBeNil()
		world:advance(15)
		expect(#world.teleport.requests).toBe(2)
		expect(world.teleport.requests[1].reservedServerId).toBe(world.teleport.requests[2].reservedServerId)
		expect(a.Parent).toBeNil()
		expect(b.Parent).toBeNil()
	end)

	it("orders the merged pool across shards by enqueue time", function()
		local shared = cluster()
		local world, mm = lobby(shared, { shards = 4, matchesPerTick = 1 })
		local tickets = seed(shared, world, 40, function(index)
			return { shard = index % 4 + 1 }
		end)
		tick(world, mm)
		expect(status(shared, tickets[1])).toBe("matched")
		expect(status(shared, tickets[2])).toBe("matched")
		for index = 3, 40 do
			expect(status(shared, tickets[index])).toBe("waiting")
		end
		expect(mm:stats().rangeReads).toBe(9)
	end)

	it("never matches a ticket twice when two matchers scan the same shards", function()
		local shared = cluster()
		local worldA, a = lobby(shared, { shards = 4 })
		local worldB, b = lobby(shared, { shards = 4 })
		local tickets = seed(shared, worldA, 40, function(index)
			return { shard = index % 4 + 1 }
		end)
		a._leader.duel = true
		b._leader.duel = true
		local first = worldA:start(function()
			a:_match("duel", MODES.duel)
		end)
		local second = worldB:start(function()
			b:_match("duel", MODES.duel)
		end)
		worldA:settle()
		first.result()
		second.result()
		local owner = {}
		local records = ready(shared)
		for _, record in records do
			for _, key in record.tickets do
				expect(owner[key]).toBeNil()
				owner[key] = record.matchId
			end
		end
		local matched = 0
		for _, entry in tickets do
			local value = shared.memoryStore:peek(entry.map, entry.key)
			if value.status == "matched" then
				matched += 1
				expect(value.matchId).toBe(owner[entry.key])
			else
				expect(owner[entry.key]).toBeNil()
			end
		end
		expect(matched).toBe(2 * #records)
		expect(#records).toBeGreaterThan(0)
		expect(a:stats().aborted + b:stats().aborted).toBeGreaterThan(0)
	end)
end)
