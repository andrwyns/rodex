--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local world = World.new({ project = "roblox" })
local Inventory = world:require("ServerScriptService.Server.Inventory")
local TradeService = world:require("ServerScriptService.Server.TradeService")

local function profile(items)
	local self = { Data = { Items = items }, active = true, updates = 0 }
	function self:isActive()
		return self.active
	end
	function self:update(mutate)
		if not self.active then
			return nil
		end
		local draft = table.clone(self.Data)
		draft.Items = table.clone(self.Data.Items)
		mutate(draft)
		self.Data = draft
		self.updates += 1
		if self.afterWrite then
			self.afterWrite()
		end
		return self.updates
	end
	return self
end

local function setup(itemsA, itemsB, extra)
	local now = 0
	local alice, bob, carol = { Name = "alice" }, { Name = "bob" }, { Name = "carol" }
	local profiles = {
		[alice] = profile(itemsA or { sword = 1, potion = 5 }),
		[bob] = profile(itemsB or { gem = 3 }),
		[carol] = profile({ potion = 1 }),
	}
	local committed = {}
	local options = {
		inventory = Inventory.new({
			definitions = { sword = { maxStack = 1 }, potion = { maxStack = 10 }, gem = {}, crown = {} },
		}),
		getProfile = function(player)
			return profiles[player]
		end,
		confirmDelay = 3,
		clock = function()
			return now
		end,
		isTradeable = function(itemId)
			return itemId ~= "crown"
		end,
		onCommitted = function(trade)
			table.insert(committed, trade)
		end,
	}
	for key, value in extra or {} do
		options[key] = value
	end
	local service = TradeService.new(options)
	return {
		service = service,
		alice = alice,
		bob = bob,
		carol = carol,
		profiles = profiles,
		committed = committed,
		advance = function(seconds)
			now += seconds
		end,
	}
end

local function opened(s, from, to)
	from, to = from or s.alice, to or s.bob
	local id = s.service:request(from, to)
	expect(s.service:acceptRequest(to, id)).toBe(true)
	return id
end

local function agreed(s, offerA, offerB)
	local id = opened(s)
	expect(s.service:setOffer(s.alice, id, offerA)).toBe(true)
	expect(s.service:setOffer(s.bob, id, offerB)).toBe(true)
	local revision = s.service:get(id).revision
	expect(s.service:accept(s.alice, id, revision)).toBe(true)
	expect(s.service:accept(s.bob, id, revision)).toBe(true)
	return id
end

describe("TradeService", function()
	it("binds the recipient only after they accept the request", function()
		local s = setup()
		local id = s.service:request(s.alice, s.bob)
		expect(s.service:get(id).state).toBe("pending")
		expect(s.service:activeTrade(s.bob)).toBeNil()
		expect(select(2, s.service:setOffer(s.alice, id, { potion = 1 }))).toBe("no such trade")
		expect(select(2, s.service:acceptRequest(s.alice, id))).toBe("not the recipient")
		expect(select(2, s.service:acceptRequest(s.carol, id))).toBe("not the recipient")
		local other = s.service:request(s.carol, s.bob)
		expect(other).never.toBeNil()
		expect(s.service:acceptRequest(s.bob, id)).toBe(true)
		expect(s.service:get(id).state).toBe("open")
		expect(s.service:activeTrade(s.bob)).toBe(id)
		expect(s.service:get(other)).toBeNil()
		expect(s.service:activeTrade(s.carol)).toBeNil()
		expect(s.service:request(s.carol, s.alice)).toBeNil()
		expect(select(2, s.service:acceptRequest(s.bob, id))).toBe("no such request")
	end)

	it("expires requests, cools down repeat requests and caps incoming requests", function()
		local s = setup(nil, nil, { requestTimeout = 10, requestCooldown = 5, maxIncoming = 1 })
		local id = s.service:request(s.alice, s.bob)
		expect(select(2, s.service:request(s.carol, s.bob))).toBe("too many requests")
		s.advance(10)
		expect(select(2, s.service:acceptRequest(s.bob, id))).toBe("no such request")
		expect(s.service:activeTrade(s.alice)).toBeNil()
		expect(select(2, s.service:request(s.alice, s.bob))).toBe("request cooldown")
		local fromCarol = s.service:request(s.carol, s.bob)
		expect(fromCarol).never.toBeNil()
		expect(s.service:cancel(s.bob, fromCarol)).toBe(true)
		expect(select(2, s.service:request(s.carol, s.bob))).toBe("request cooldown")
		s.advance(5)
		local again = s.service:request(s.alice, s.bob)
		expect(again).never.toBeNil()
		expect(select(2, s.service:cancel(s.carol, again))).toBe("not a participant")
		s.service:playerRemoving(s.bob)
		expect(s.service:get(again)).toBeNil()
		expect(s.service:activeTrade(s.alice)).toBeNil()
		expect(next(s.service._cooldowns[s.carol] or {})).toBeNil()
		expect(s.service._incoming[s.bob]).toBeNil()
	end)

	it("reports an expired request as gone from activeTrade and get without another call", function()
		local s = setup(nil, nil, { requestTimeout = 10, requestCooldown = 5 })
		local id = s.service:request(s.alice, s.bob)
		s.advance(9)
		expect(s.service:activeTrade(s.alice)).toBe(id)
		expect(s.service:get(id).state).toBe("pending")
		s.advance(1)
		expect(s.service:activeTrade(s.alice)).toBeNil()
		expect(select(2, s.service:request(s.alice, s.bob))).toBe("request cooldown")
		local quiet = setup(nil, nil, { requestTimeout = 10 })
		local stale = quiet.service:request(quiet.alice, quiet.bob)
		quiet.advance(10)
		expect(quiet.service:get(stale)).toBeNil()
		expect(quiet.service:activeTrade(quiet.alice)).toBeNil()
		local open = opened(s, s.carol, s.bob)
		s.advance(60)
		expect(s.service:activeTrade(s.bob)).toBe(open)
		expect(s.service:get(open).state).toBe("open")
	end)

	it("swaps both offers in one commit after the confirm delay", function()
		local s = setup()
		local id = agreed(s, { sword = 1, potion = 2 }, { gem = 2 })
		expect(select(2, s.service:confirm(s.alice, id))).toBe("confirm too early")
		s.advance(3)
		expect(s.service:confirm(s.bob, id)).toBe(true)
		local a, b = s.profiles[s.alice].Data, s.profiles[s.bob].Data
		expect(a.Items.sword).toBeNil()
		expect(a.Items.potion).toBe(3)
		expect(a.Items.gem).toBe(2)
		expect(b.Items.sword).toBe(1)
		expect(b.Items.potion).toBe(2)
		expect(b.Items.gem).toBe(1)
		expect(a.TradeHistory[1]).toBe(id)
		expect(b.TradeHistory[1]).toBe(id)
		expect(#s.committed).toBe(1)
		expect(s.service:get(id)).toBeNil()
		expect(s.service:activeTrade(s.alice)).toBeNil()
		expect(select(2, s.service:confirm(s.alice, id))).toBe("no such trade")
	end)

	it("clears both acceptances when either offer changes", function()
		local s = setup()
		local id = agreed(s, { potion = 1 }, { gem = 1 })
		local old = s.service:get(id).revision
		expect(s.service:setOffer(s.bob, id, { gem = 0 + 1 })).toBe(true)
		local trade = s.service:get(id)
		expect(trade.accepted[1]).toBe(false)
		expect(trade.accepted[2]).toBe(false)
		s.advance(10)
		expect(select(2, s.service:confirm(s.alice, id))).toBe("not accepted")
		expect(select(2, s.service:accept(s.alice, id, old))).toBe("offer changed")
	end)

	it("re-checks ownership at commit so items spent elsewhere cannot be duplicated", function()
		local s = setup()
		local id = agreed(s, { potion = 5 }, { gem = 3 })
		s.profiles[s.alice].Data.Items.potion = 2
		s.advance(5)
		local ok, reason = s.service:confirm(s.alice, id)
		expect(ok).toBe(false)
		expect(reason).toBe("not enough")
		expect(s.profiles[s.bob].Data.Items.gem).toBe(3)
		expect(s.profiles[s.bob].Data.Items.potion).toBeNil()
		expect(s.profiles[s.alice].updates).toBe(0)
		expect(s.profiles[s.bob].updates).toBe(0)
		expect(s.service:get(id).accepted[1]).toBe(false)
	end)

	it("changes neither side when the receiver cannot hold the items", function()
		local s = setup({ sword = 1 }, { sword = 1, gem = 1 })
		local id = agreed(s, { sword = 1 }, { gem = 1 })
		s.advance(5)
		expect(select(2, s.service:confirm(s.alice, id))).toBe("stack full")
		expect(s.profiles[s.alice].Data.Items.sword).toBe(1)
		expect(s.profiles[s.bob].Data.Items.gem).toBe(1)
	end)

	it("rejects malformed, oversized, unowned and untradeable offers", function()
		local s = setup({ potion = 5, crown = 1 }, nil, { maxLines = 2 })
		local id = opened(s)
		for _, amount in { 0, -1, 1.5, 0 / 0, math.huge, "1" } do
			expect(select(2, s.service:setOffer(s.alice, id, { potion = amount }))).toBe("invalid amount")
		end
		expect(select(2, s.service:setOffer(s.alice, id, "potion"))).toBe("invalid offer")
		expect(select(2, s.service:setOffer(s.alice, id, { [1] = 1 }))).toBe("invalid offer")
		expect(select(2, s.service:setOffer(s.alice, id, { potion = 6 }))).toBe("not enough potion")
		expect(select(2, s.service:setOffer(s.alice, id, { crown = 1 }))).toBe("untradeable item")
		expect(select(2, s.service:setOffer(s.alice, id, { potion = 1, sword = 1, gem = 1 }))).toBe("too many items")
		expect(#(function()
			local lines = {}
			for itemId in s.service:get(id).offers[1] do
				table.insert(lines, itemId)
			end
			return lines
		end)()).toBe(0)
	end)

	it("limits each player to one trade and rejects outsiders and self trades", function()
		local s = setup()
		expect(select(2, s.service:request(s.alice, s.alice))).toBe("cannot trade with yourself")
		local id = opened(s)
		expect(select(2, s.service:request(s.carol, s.bob))).toBe("already trading")
		expect(select(2, s.service:setOffer(s.carol, id, { potion = 1 }))).toBe("not a participant")
		expect(select(2, s.service:accept(s.carol, id, 1))).toBe("not a participant")
		expect(select(2, s.service:confirm(s.carol, id))).toBe("not a participant")
		expect(select(2, s.service:setOffer(s.alice, 42, {}))).toBe("invalid trade")
	end)

	it("cancels when a player leaves or their data is released", function()
		local s = setup()
		local id = opened(s)
		s.service:playerRemoving(s.bob)
		expect(s.service:get(id)).toBeNil()
		expect(s.service:activeTrade(s.alice)).toBeNil()
		local again = agreed(s, { potion = 1 }, { gem = 1 })
		s.profiles[s.bob].active = false
		s.advance(5)
		expect(select(2, s.service:confirm(s.alice, again))).toBe("data not loaded")
		expect(s.profiles[s.alice].Data.Items.potion).toBe(5)
		expect(s.service:activeTrade(s.alice)).toBeNil()
	end)

	it("refuses a second confirm that arrives while a profile update yields", function()
		local s = setup({ potion = 5 }, { gem = 3 })
		local id = agreed(s, { potion = 2 }, { gem = 1 })
		s.advance(5)
		local reentrant = {}
		s.profiles[s.alice].afterWrite = function()
			s.profiles[s.alice].afterWrite = nil
			table.insert(reentrant, { s.service:confirm(s.bob, id) })
		end
		expect(s.service:confirm(s.alice, id)).toBe(true)
		expect(#reentrant).toBe(1)
		expect(reentrant[1][1]).toBe(false)
		expect(reentrant[1][2]).toBe("no such trade")
		local a, b = s.profiles[s.alice].Data, s.profiles[s.bob].Data
		expect(a.Items.potion).toBe(3)
		expect(a.Items.gem).toBe(1)
		expect(b.Items.potion).toBe(2)
		expect(b.Items.gem).toBe(2)
		expect(#a.TradeHistory).toBe(1)
		expect(#b.TradeHistory).toBe(1)
		expect(#s.committed).toBe(1)
	end)

	it("keeps the trade history bounded", function()
		local s = setup({ potion = 10 }, { gem = 10 }, { historyLimit = 2, confirmDelay = 0 })
		for _ = 1, 3 do
			local id = agreed(s, { potion = 1 }, { gem = 1 })
			expect(s.service:confirm(s.alice, id)).toBe(true)
		end
		local history = s.profiles[s.alice].Data.TradeHistory
		expect(#history).toBe(2)
		expect(history[2]).toBe("trade-3")
	end)
end)
