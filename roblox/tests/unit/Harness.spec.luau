--!nocheck
-- Self-tests for the simulated DataModel. If these fail, every other result is suspect.
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

describe("Harness", function()
	it("advances virtual time only through the scheduler", function()
		local world = World.new()
		local elapsed = world:call(function()
			return world.env.task.wait(30)
		end)
		expect(elapsed).toBeCloseTo(30, 3)
		expect(world.scheduler.now).toBeCloseTo(30, 3)
	end)

	it("rejects misspelled properties and members like the engine", function()
		local world = World.new()
		local part = world.instances.new("Part")
		expect(function()
			part.Anchord = true
		end).toThrow("is not a valid member of Part")
		expect(function()
			return part.Colour
		end).toThrow("is not a valid member")
		part.Anchored = true
		expect(part.Anchored).toBe(true)
	end)

	it("reports engine members it does not simulate as unsupported", function()
		local world = World.new()
		local humanoid = world.instances.new("Humanoid")
		expect(function()
			humanoid:BuildRigFromAttachments()
		end).toThrow("HARNESS_UNSUPPORTED")
	end)

	it("locks Parent after Destroy and disconnects the instance's signals", function()
		local world = World.new()
		local folder = world.instances.new("Folder")
		local connection = folder.ChildAdded:Connect(function() end)
		folder:Destroy()
		expect(connection.Connected).toBe(false)
		expect(function()
			folder.Parent = world.workspace
		end).toThrow("locked")
	end)

	it("reruns UpdateAsync transforms on a concurrent write and forbids yielding", function()
		local world = World.new()
		local store = world:call(function()
			return world.game:GetService("DataStoreService"):GetDataStore("Test")
		end)
		world.backend:put("Test/global", "k", { n = 1 })
		world.backend:conflictOnce("Test/global", "k", function(value)
			value.n = 10
			return value
		end)
		local calls = 0
		local result = world:call(function()
			return store:UpdateAsync("k", function(value)
				calls += 1
				value.n += 1
				return value
			end)
		end)
		expect(calls).toBe(2)
		expect(result.n).toBe(11)
		expect(function()
			world:call(function()
				return store:UpdateAsync("k", function(value)
					world.env.task.wait(1)
					return value
				end)
			end)
		end).toThrow("cannot yield")
	end)

	it("strips functions and metatables from remote arguments", function()
		local world = World.new()
		local remote = world:makeRemote("RemoteEvent", "R")
		local received
		remote.OnServerEvent:Connect(function(_player, payload, fn)
			received = { payload = payload, fn = fn }
		end)
		local player = world.players.add()
		world:call(function()
			remote:_clientFire(
				player,
				setmetatable({ a = 1 }, {
					__index = function()
						return 5
					end,
				}),
				print
			)
		end)
		expect(received.payload.a).toBe(1)
		expect(getmetatable(received.payload)).toBeNil()
		expect(received.fn).toBeNil()
	end)

	it("mounts the Rojo project and loads modules by DataModel path", function()
		local world = World.new({ project = "roblox" })
		local Validate = world:require("ReplicatedStorage.Shared.Validate")
		expect(type(Validate.string)).toBe("function")
		expect(roblox.Vector3.new(3, 4, 0).Magnitude).toBe(5)
	end)
end)
