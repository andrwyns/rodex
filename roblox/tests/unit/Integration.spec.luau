--!nocheck
-- Runs the real server bootstrap (Main.server.luau) in a simulated server.
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted

local function boot()
	local world = World.new({ project = "roblox" })
	world:runScript("ServerScriptService.Server.Main")
	world:settle(5)
	local remotes = world.game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
	return world, remotes
end

describe("Server bootstrap", function()
	it("creates the declared remotes and installs one receipt handler", function()
		local world, remotes = boot()
		expect(remotes).never.toBeNil()
		expect(remotes:FindFirstChild("EquipItem").ClassName).toBe("RemoteEvent")
		expect(remotes:FindFirstChild("GetProfileSummary").ClassName).toBe("RemoteFunction")
		expect(world:receiptAssignments()).toBe(1)
	end)

	it("rejects equipping an unowned item, grants it by purchase, then allows it", function()
		local world, remotes = boot()
		local player = world.players.add({ UserId = 77 })
		world:settle(5)
		local function summary()
			local _, accepted, data = world:call(function()
				return remotes.GetProfileSummary:_clientInvoke(player)
			end)
			expect(accepted).toBe(true)
			return data
		end
		world:call(function()
			remotes.EquipItem:_clientFire(player, "sword_basic")
		end)
		expect(summary().equipped).toBeNil()

		local decision = world:deliverReceipt({ PurchaseId = "r-1", PlayerId = 77, ProductId = 1002 })
		expect(decision).toBe(Granted)
		world:advance(2)
		world:call(function()
			remotes.EquipItem:_clientFire(player, "sword_basic")
		end)
		expect(summary().equipped).toBe("sword_basic")
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("persists purchases across a shutdown", function()
		local world = boot()
		world.players.add({ UserId = 78 })
		world:settle(5)
		expect(world:deliverReceipt({ PurchaseId = "r-2", PlayerId = 78, ProductId = 1001 })).toBe(Granted)
		local finished = world:shutdown()
		expect(finished).toBe(true)
		local record = world.backend:peek("PlayerData_v1/global", "player_78")
		expect(record.data.coins).toBe(100)
		expect(record.session).toBeNil()
	end)
end)
