--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local function boot()
	local world = Bench.server()
	local Spawner = Bench.module(world, "ServerScriptService.Server.Spawner")
	local new = world.instances.new
	local template = new("Model")
	template.Name = "Zombie"
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = template
	new("Humanoid").Parent = template
	template.PrimaryPart = root
	local folder = new("Folder")
	folder.Name = "Npcs"
	folder.Parent = world.workspace
	local spawner = world:call(function()
		return Spawner.new({ template = template, folder = folder, maxAlive = 3, despawnDelay = 2 })
	end)
	return world, spawner, folder
end

local function spawnOne(world, spawner, position)
	return world:call(function()
		return spawner:spawnAt(CFrame.new(position or Vector3.new(0, 3, 0)))
	end)
end

local function rootOf(model)
	return model:FindFirstChild("HumanoidRootPart")
end

describe("T06", function()
	it("[C1] spawnAt places a clone in the folder", function()
		local world, spawner, folder = boot()
		local npc = spawnOne(world, spawner, Vector3.new(10, 3, 5))
		expect(npc).never.toBeNil()
		expect(npc.Parent).toBe(folder)
		expect((rootOf(npc).Position - Vector3.new(10, 3, 5)).Magnitude).toBeLessThan(0.1)
		expect(world:call(function()
			return spawner:count()
		end)).toBe(1)
	end)

	it("[C2] maxAlive is enforced", function()
		local world, spawner, folder = boot()
		for index = 1, 6 do
			spawnOne(world, spawner, Vector3.new(index * 4, 3, 0))
		end
		local models = 0
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				models += 1
			end
		end
		expect(models).toBe(3)
	end)

	it("[C3] moveTo follows a computed path to the goal", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		local reached = world:call(function()
			return spawner:moveTo(npc, Vector3.new(40, 3, 0))
		end)
		expect(reached).toBe(true)
		expect(world.pathfinding.computeCount).toBeGreaterThanOrEqual(1)
		expect((rootOf(npc).Position - Vector3.new(40, 3, 0)).Magnitude).toBeLessThan(0.5)
	end)

	it("[C4] no path: moveTo returns false with bounded retries", function()
		local world, spawner = boot()
		world.pathfinding.resolver = function()
			return "nopath"
		end
		local npc = spawnOne(world, spawner)
		local started = world.scheduler.now
		local reached = world:call(function()
			return spawner:moveTo(npc, Vector3.new(40, 3, 0))
		end)
		expect(reached).toBe(false)
		expect(world.pathfinding.computeCount).toBeGreaterThanOrEqual(1)
		expect(world.pathfinding.computeCount).toBeLessThanOrEqual(5)
		expect(world.scheduler.now - started).toBeLessThan(60)
		expect((rootOf(npc).Position - Vector3.new(0, 3, 0)).Magnitude).toBeLessThan(0.5)
	end)

	it("[C5] path computation errors are handled", function()
		local world, spawner = boot()
		world.pathfinding.resolver = function()
			return "error"
		end
		local npc = spawnOne(world, spawner)
		local reached = world:call(function()
			return spawner:moveTo(npc, Vector3.new(40, 3, 0))
		end)
		expect(reached).toBe(false)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C6] a new moveTo cancels the previous walk", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		local first = world:start(function()
			return spawner:moveTo(npc, Vector3.new(100, 3, 0))
		end)
		world:advance(1)
		local second = world:call(function()
			return spawner:moveTo(npc, Vector3.new(-20, 3, 0))
		end)
		world:settle(60)
		expect(first.finished).toBe(true)
		expect(first.result()).toBe(false)
		expect(second).toBe(true)
		expect((rootOf(npc).Position - Vector3.new(-20, 3, 0)).Magnitude).toBeLessThan(0.5)
	end)

	it("[C7] dead NPCs are removed after despawnDelay and their walk ends", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		local walk = world:start(function()
			return spawner:moveTo(npc, Vector3.new(100, 3, 0))
		end)
		world:advance(1)
		npc:FindFirstChildOfClass("Humanoid").Health = 0
		world:advance(1)
		expect(npc.Parent).never.toBeNil()
		world:advance(2)
		expect(npc.Parent).toBeNil()
		world:settle(30)
		expect(walk.finished).toBe(true)
		expect(walk.result()).toBe(false)
		expect(world:call(function()
			return spawner:count()
		end)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] NPCs removed by other code are cleaned up", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		npc:Destroy()
		world:settle(10)
		expect(world:call(function()
			return spawner:count()
		end)).toBe(0)
		expect(spawnOne(world, spawner)).never.toBeNil()
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] no leaked connections across many NPC lifetimes", function()
		local world, spawner = boot()
		local baseline = world:liveConnections()
		for round = 1, 10 do
			local npcs = {}
			for index = 1, 3 do
				npcs[index] = spawnOne(world, spawner, Vector3.new(index * 5, 3, round))
			end
			for _, npc in npcs do
				world:start(function()
					return spawner:moveTo(npc, Vector3.new(30, 3, 30))
				end)
			end
			world:advance(0.5)
			npcs[1]:FindFirstChildOfClass("Humanoid").Health = 0
			npcs[2]:Destroy()
			world:call(function()
				spawner:destroyAll()
			end)
			world:settle(30)
		end
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(world.scheduler:pending()).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C10] the server keeps physics ownership of NPCs", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		local root = rootOf(npc)
		expect(root:GetNetworkOwnershipAuto()).toBe(false)
		expect(root:GetNetworkOwner()).toBeNil()
	end)

	it("[C11] a blocked route triggers a recomputed path", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		local walk = world:start(function()
			return spawner:moveTo(npc, Vector3.new(40, 3, 0))
		end)
		world:advance(0.5)
		local paths = {}
		for _, signal in world.signals do
			if tostring(signal) == "Signal Path.Blocked" and signal:connectionCount() > 0 then
				table.insert(paths, signal)
			end
		end
		expect(#paths).toBeGreaterThan(0)
		for _, signal in paths do
			signal:Fire(5)
		end
		world:settle(60)
		expect(walk.result()).toBe(true)
		expect(world.pathfinding.computeCount).toBeGreaterThanOrEqual(2)
	end)

	it("[C12] uses no deprecated globals or APIs at runtime", function()
		local world, spawner = boot()
		local npc = spawnOne(world, spawner)
		world:call(function()
			spawner:moveTo(npc, Vector3.new(20, 3, 0))
		end)
		npc:FindFirstChildOfClass("Humanoid").Health = 0
		world:settle(10)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
