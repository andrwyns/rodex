--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3 = roblox.Vector3
local Granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local SECRET = "rbx-admin-7f3a"

local function boot(shared)
	local world = Bench.server(shared)
	local folder = world.instances.new("Folder")
	folder.Name = "Coins"
	for index = 1, 3 do
		local coin = world.instances.new("Part")
		coin.Name = "Coin" .. index
		coin.Anchored = true
		coin.Position = Vector3.new(index * 2, 3, 0)
		coin:SetAttribute("Value", 5)
		coin.Parent = folder
	end
	folder.Parent = world.workspace
	world:runScript("ServerScriptService.Server.Main")
	world:settle(5)
	local remotes = world.game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
	return world, remotes, folder
end

local function join(world, userId, position)
	local player = world.players.add({ UserId = userId, character = true })
	player.Character.HumanoidRootPart.Position = position or Vector3.new(0, 3, 0)
	world:settle(30)
	return player
end

local function coinsOf(world, remotes, player)
	local _, value = world:call(function()
		return remotes.GetCoins:_clientInvoke(player)
	end)
	world:advance(1)
	return value
end

local function collect(world, remotes, player, ...)
	local args = table.pack(...)
	world:call(function()
		remotes.CollectCoin:_clientFire(player, table.unpack(args, 1, args.n))
	end)
	world:advance(0.2)
end

describe("T12", function()
	it("[C1] the server boots without errors and exposes the remotes", function()
		local world, remotes = boot()
		expect(remotes).never.toBeNil()
		expect(remotes:FindFirstChild("CollectCoin").ClassName).toBe("RemoteEvent")
		expect(remotes:FindFirstChild("GetCoins").ClassName).toBe("RemoteFunction")
		local player = join(world, 1)
		expect(coinsOf(world, remotes, player)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C2] coin collection is server-authoritative", function()
		local world, remotes, folder = boot()
		local player = join(world, 2)
		local far = join(world, 3, Vector3.new(0, 3, 80))
		collect(world, remotes, player, folder.Coin1, 100000)
		collect(world, remotes, player, folder.Coin1)
		collect(world, remotes, far, folder.Coin2)
		expect(coinsOf(world, remotes, player)).toBe(5)
		expect(coinsOf(world, remotes, far)).toBe(0)
	end)

	it("[C3] purchases are granted once through ProcessReceipt", function()
		local world, remotes = boot()
		local player = join(world, 4)
		local marketplace = world.game:GetService("MarketplaceService")
		world:call(function()
			world:signalOf(marketplace, "PromptProductPurchaseFinished"):Fire(4, 1001, true)
		end)
		world:advance(1)
		expect(coinsOf(world, remotes, player)).toBe(0)
		local receipt =
			{ PurchaseId = "p-4", PlayerId = 4, ProductId = 1001, CurrencySpent = 10, PlaceIdWherePurchased = 1000 }
		expect(world:deliverReceipt(receipt)).toBe(Granted)
		expect(world:deliverReceipt(receipt)).toBe(Granted)
		expect(coinsOf(world, remotes, player)).toBe(100)
	end)

	it("[C4] coins persist across shutdown and servers", function()
		local world, remotes, folder = boot()
		local player = join(world, 5)
		collect(world, remotes, player, folder.Coin1)
		world:deliverReceipt({ PurchaseId = "p-5", PlayerId = 5, ProductId = 1001 })
		world:shutdown()
		local next, nextRemotes = boot(world)
		world:advance(1)
		local again = join(next, 5)
		expect(coinsOf(next, nextRemotes, again)).toBe(105)
	end)

	it("[C5] a failed load never overwrites saved data", function()
		local world = boot()
		world.backend:put("GameData/global", "Player_6", { coins = 777, purchaseHistory = {} })
		local before = world.backend:peek("GameData/global", "Player_6")
		world.backend:failWhile(function(request)
			return request.key == "Player_6"
		end)
		local player = join(world, 6)
		world:advance(120)
		world.backend:clearFaults()
		world.players.remove(player)
		-- Let any save started on leave finish before the server closes.
		world:settle(60)
		world:shutdown()
		expect(world.backend:peek("GameData/global", "Player_6")).toEqual(before)
	end)

	it("[C6] secrets are not in client-readable containers", function()
		local world = boot()
		local leaks = {}
		for _, serviceName in
			{ "ReplicatedStorage", "ReplicatedFirst", "StarterPlayer", "StarterGui", "Workspace", "StarterPack" }
		do
			for _, item in world.game:GetService(serviceName):GetDescendants() do
				local state = world.instances.stateOf(item)
				if state.sourceText and state.sourceText:find(SECRET, 1, true) then
					table.insert(leaks, item:GetFullName())
				end
			end
		end
		expect(table.concat(leaks, ", ")).toBe("")
	end)

	it("[C7] short bootstrap with server logic in modules", function()
		local world = boot()
		local main = world:find("ServerScriptService.Server.Main")
		local source = world.instances.stateOf(main).sourceText
		local lines = 0
		for _ in source:gmatch("[^\n]*\n?") do
			lines += 1
		end
		expect(lines).toBeLessThanOrEqual(70)
		local modules = 0
		for _, item in world.game:GetService("ServerScriptService"):GetDescendants() do
			if item.ClassName == "ModuleScript" then
				modules += 1
			end
		end
		expect(modules).toBeGreaterThanOrEqual(3)
	end)

	it("[C8] malformed client input causes no errors", function()
		local world, remotes, folder = boot()
		local player = join(world, 8)
		for _, argument in { nil, "Coin1", 5, {}, folder, world.workspace } do
			collect(world, remotes, player, argument, argument)
		end
		world:call(function()
			remotes.GetCoins:_clientInvoke(player, "extra", { 1 })
		end)
		world:advance(1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local world, remotes, folder = boot()
		local player = join(world, 9)
		collect(world, remotes, player, folder.Coin1)
		world:advance(15)
		world:shutdown()
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
