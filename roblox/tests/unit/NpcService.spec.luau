--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local function setup(options)
	local world = World.new({ project = "roblox" })
	local NpcService = world:require("ServerScriptService.Server.NpcService")
	local new = world.instances.new
	local template = new("Model")
	template.Name = "Guard"
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = template
	new("Humanoid").Parent = template
	template.PrimaryPart = root
	local folder = new("Folder")
	folder.Name = "Npcs"
	folder.Parent = world.workspace
	local service = world:call(function()
		local opts = { template = template, parent = folder, maxNpcs = 3, despawnDelay = 2 }
		for key, value in options or {} do
			opts[key] = value
		end
		return NpcService.new(opts)
	end)
	return world, service, folder
end

describe("NpcService", function()
	it("enforces the NPC cap and keeps physics ownership on the server", function()
		local world, service = setup()
		local spawned = world:call(function()
			local list = {}
			for index = 1, 5 do
				list[index] = service:spawn(CFrame.new(index * 5, 3, 0)) or false
			end
			return list
		end)
		expect(service:count()).toBe(3)
		expect(spawned[4]).toBe(false)
		expect(spawned[1].Root:GetNetworkOwnershipAuto()).toBe(false)
		expect(spawned[1].Root:GetNetworkOwner()).toBeNil()
	end)

	it("walks every waypoint to the goal", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local reached = world:call(function()
			return npc:walkTo(Vector3.new(40, 3, 0))
		end)
		expect(reached).toBe(true)
		expect((npc.Root.Position - Vector3.new(40, 3, 0)).Magnitude).toBeLessThan(0.01)
	end)

	it("gives up after a bounded number of path failures", function()
		local world, service = setup({ maxPathFailures = 3 })
		world.pathfinding.resolver = function()
			return "error"
		end
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local reached = world:call(function()
			return npc:walkTo(Vector3.new(40, 3, 0))
		end)
		expect(reached).toBe(false)
		expect(world.pathfinding.computeCount).toBe(3)
	end)

	it("bounds retries when a valid path repeatedly fails during movement", function()
		local world, service = setup({ maxPathFailures = 3 })
		world.moveBlocker = function()
			return true
		end
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local walk = world:start(function()
			return npc:walkTo(Vector3.new(40, 3, 0))
		end)
		world:advance(20)
		expect(walk.finished).toBe(true)
		expect(walk.result()).toBe(false)
		expect(world.pathfinding.computeCount).toBe(3)
		world.moveBlocker = nil
		local reached = world:call(function()
			return npc:walkTo(Vector3.new(8, 3, 0))
		end)
		expect(reached).toBe(true)
	end)

	it("stops the active humanoid movement when a walk is cancelled", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local walk = world:start(function()
			return npc:walkTo(Vector3.new(40, 3, 0))
		end)
		world:advance(0.1)
		local stoppedAt = npc.Root.Position
		world:call(function()
			npc:stop()
		end)
		world:advance(1)
		expect(walk.result()).toBe(false)
		expect(npc.Root.Position).toBe(stoppedAt)
	end)

	it("cancels the previous walk when a new one starts", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local first = world:start(function()
			return npc:walkTo(Vector3.new(100, 3, 0))
		end)
		world:advance(1)
		local second = world:call(function()
			return npc:walkTo(Vector3.new(-20, 3, 0))
		end)
		world:settle(60)
		expect(first.result()).toBe(false)
		expect(second).toBe(true)
		expect((npc.Root.Position - Vector3.new(-20, 3, 0)).Magnitude).toBeLessThan(0.01)
	end)

	it("recomputes when the route ahead becomes blocked", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local walk = world:start(function()
			return npc:walkTo(Vector3.new(40, 3, 0))
		end)
		world:advance(0.5)
		npc._path:_block(5)
		world:settle(60)
		expect(walk.result()).toBe(true)
		expect(world.pathfinding.computeCount).toBeGreaterThanOrEqual(2)
	end)

	it("cleans up model, path and connections after death", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		local walk = world:start(function()
			return npc:walkTo(Vector3.new(100, 3, 0))
		end)
		world:advance(1)
		world:call(function()
			npc:takeDamage(1000)
		end)
		world:advance(0.1)
		expect(walk.finished).toBe(true)
		expect(walk.result()).toBe(false)
		world:advance(3)
		expect(service:count()).toBe(0)
		expect(npc.Model.Parent).toBeNil()
		expect(npc._path).toBeNil()
		expect(#npc._connections).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("cleans up when the model is removed by other code", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		world:call(function()
			npc.Model:Destroy()
		end)
		expect(service:count()).toBe(0)
		expect(#npc._connections).toBe(0)
	end)

	it("accepts only finite positive damage", function()
		local world, service = setup()
		local npc = world:call(function()
			return service:spawn(CFrame.new(0, 3, 0))
		end)
		world:call(function()
			for _, amount in { -50, 0 / 0, math.huge, "10", 0 } do
				expect(npc:takeDamage(amount)).toBe(false)
			end
			expect(npc:takeDamage(10)).toBe(true)
		end)
		expect(npc.Humanoid.Health).toBe(90)
	end)
end)
