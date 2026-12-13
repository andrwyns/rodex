--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

describe("Harness", function()
	it("removes a kicked player and respawns on LoadCharacter", function()
		local world = World.new()
		local player = world.players.add({ Name = "Kicked" })
		local removing = 0
		world.env.game:GetService("Players").PlayerRemoving:Connect(function(leaving)
			if leaving == player then
				removing += 1
			end
		end)
		local first = player.Character
		world:call(function()
			player:LoadCharacter()
		end)
		expect(player.Character ~= nil and player.Character ~= first).toBe(true)
		world:call(function()
			player:Kick("bye")
		end)
		expect(removing).toBe(1)
		expect(player.Parent).toBe(nil)
		expect(world.players.kickMessage(player)).toBe("bye")
	end)

	it("builds look-at frames that face the target", function()
		local world = World.new()
		local CF, V3 = world.env.CFrame, world.env.Vector3
		local function near(a, b)
			return (a - b).Magnitude < 1e-4
		end
		expect(near(CF.lookAt(V3.zero, V3.new(0, 0, -5)).LookVector, V3.new(0, 0, -1))).toBe(true)
		expect(near(CF.lookAt(V3.zero, V3.new(3, 0, -3)).LookVector, V3.new(1, 0, -1).Unit)).toBe(true)
		expect(near(CF.new(V3.new(1, 2, 3), V3.new(1, 2, 10)).LookVector, V3.new(0, 0, 1))).toBe(true)
		expect(near(CF.lookAt(V3.zero, V3.new(4, 0, 0)).RightVector, V3.new(0, 0, 1))).toBe(true)
		local up = CF.lookAt(V3.zero, V3.new(0, 9, 0))
		expect(near(up.LookVector, V3.new(0, 1, 0))).toBe(true)
		expect(up.RightVector.Magnitude).toBeCloseTo(1, 4)
		expect(near(CF.new(1, 2, 3).Position, V3.new(1, 2, 3))).toBe(true)
	end)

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

	it("simulates memory store sorted maps: order, expiration, limits and UpdateAsync retries", function()
		local world = World.new()
		local service = world.game:GetService("MemoryStoreService")
		local map = world:call(function()
			return service:GetSortedMap("Test")
		end)
		world:call(function()
			map:SetAsync("a", 1, 60, 2)
			map:SetAsync("b", 2, 60, 1)
			map:SetAsync("c", 3, 60, "x")
			map:SetAsync("d", 4, 60)
			map:SetAsync("short", 5, 5, 0)
		end)
		local order = {}
		for _, item in
			world:call(function()
				return map:GetRangeAsync(roblox.Enum.SortDirection.Ascending, 10)
			end)
		do
			table.insert(order, item.key)
		end
		expect(order).toEqual({ "short", "b", "a", "c", "d" })
		world:advance(6)
		expect(world:call(function()
			return map:GetAsync("short")
		end)).toBeNil()
		world.memoryStore:conflictOnce("Test", "a", function(value)
			return value + 10
		end)
		local calls = 0
		local value, sortKey = world:call(function()
			return map:UpdateAsync("a", function(old, oldSortKey)
				calls += 1
				return old + 1, oldSortKey
			end, 60)
		end)
		expect(calls).toBe(2)
		expect(value).toBe(12)
		expect(sortKey).toBe(2)
		expect(world:call(function()
			return map:UpdateAsync("a", function()
				return nil
			end, 60)
		end)).toBeNil()
		expect(world.memoryStore:peek("Test", "a")).toBe(12)
		expect(function()
			world:call(function()
				map:SetAsync("a", 1, 3888001)
			end)
		end).toThrow("InvalidExpirationTime")
		expect(function()
			world:call(function()
				map:GetRangeAsync(roblox.Enum.SortDirection.Ascending, 201)
			end)
		end).toThrow("200")
		expect(function()
			world:call(function()
				map:SetAsync(string.rep("k", 129), 1, 60)
			end)
		end).toThrow("128")
		expect(function()
			world:call(function()
				map:SetAsync("big", string.rep("x", 33 * 1024), 60)
			end)
		end).toThrow("ItemValueSizeTooLarge")
		expect(function()
			world:call(function()
				service:GetQueue("Q")
			end)
		end).toThrow("HARNESS_UNSUPPORTED")
	end)

	it("validates TeleportAsync routing and copies teleport data", function()
		local world = World.new()
		local player = world.players.add()
		local teleport = world.game:GetService("TeleportService")
		local options = world:call(function()
			local made = world.env.Instance.new("TeleportOptions")
			made.ReservedServerId = "reserved"
			made:SetTeleportData({ hint = "a", fn = print })
			return made
		end)
		local result = world:call(function()
			return teleport:TeleportAsync(1, { player }, options)
		end)
		expect(result.PrivateServerId).toBe("reserved")
		expect(world.teleport.requests[1].teleportData).toEqual({ hint = "a" })
		options.VipServerId = "vip"
		expect(function()
			world:call(function()
				teleport:TeleportAsync(1, { player }, options)
			end)
		end).toThrow("Incompatible Parameters")
		world:advance(2)
		expect(player.Parent).toBeNil()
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

	it("runs render-step bindings in priority order each frame until unbound", function()
		local world = World.new({ isClient = true })
		local run = world.game:GetService("RunService")
		local order = {}
		world:call(function()
			run:BindToRenderStep("late", 201, function(dt)
				table.insert(order, "late:" .. string.format("%.3f", dt))
			end)
			run:BindToRenderStep("early", 199, function()
				table.insert(order, "early")
			end)
			run:BindToRenderStep("broken", 300, function()
				error("boom")
			end)
		end)
		world:step(1, 0.02)
		expect(table.concat(order, ",")).toBe("early,late:0.020")
		expect(#world:uncaughtErrors()).toBe(1)
		expect(world:renderSteps()[1].name).toBe("early")
		run:UnbindFromRenderStep("early")
		run:UnbindFromRenderStep("broken")
		world:step(1)
		expect(table.concat(order, ",")).toBe("early,late:0.020,late:0.017")
		expect(function()
			run:BindToRenderStep("enum", roblox.Enum.RenderPriority.Camera, function() end)
		end).toThrow("Enum.RenderPriority.X.Value")
		local serverRun = World.new().game:GetService("RunService")
		expect(function()
			serverRun:BindToRenderStep("server", 1, function() end)
		end).toThrow("only be used from the client")
	end)

	it("mounts the Studio folders and loads modules by DataModel path", function()
		local world = World.new({ project = "roblox" })
		local Validate = world:require("ReplicatedStorage.Shared.Validate")
		expect(type(Validate.string)).toBe("function")
		expect(roblox.Vector3.new(3, 4, 0).Magnitude).toBe(5)
	end)

	it("moves parts with BulkMoveTo and fires only CFrame changes in FireCFrameChanged mode", function()
		local world = World.new()
		local env = world.env
		local first, second = world.instances.new("Part"), world.instances.new("Part")
		first.Parent, second.Parent = world.workspace, world.workspace
		local changed = {}
		first.Changed:Connect(function(name)
			table.insert(changed, name)
		end)
		local positionSignals = 0
		first:GetPropertyChangedSignal("Position"):Connect(function()
			positionSignals += 1
		end)
		world.workspace:BulkMoveTo(
			{ first, second },
			{ env.CFrame.new(1, 2, 3), env.CFrame.new(4, 5, 6) },
			env.Enum.BulkMoveMode.FireCFrameChanged
		)
		expect(first.Position).toEqual(env.Vector3.new(1, 2, 3))
		expect(second.Position).toEqual(env.Vector3.new(4, 5, 6))
		expect(table.concat(changed, ",")).toBe("CFrame")
		expect(positionSignals).toBe(0)
		world.workspace:BulkMoveTo({ first }, { env.CFrame.new(0, 1, 0) })
		expect(table.concat(changed, ",")).toBe("CFrame,CFrame,Position,Orientation,Rotation")
		expect(positionSignals).toBe(1)
		expect(world.perf.bulkMoves).toBe(2)
		expect(world.perf.bulkMovedParts).toBe(3)
		expect(function()
			world.workspace:BulkMoveTo({ first, second }, { env.CFrame.new() })
		end).toThrow("same length")
		expect(function()
			world.workspace:BulkMoveTo({ world.instances.new("Folder") }, { env.CFrame.new() })
		end).toThrow("BaseParts")
	end)

	it("fires PreRender and RenderStepped before Heartbeat on a client and never on a server", function()
		local client = World.new({ isClient = true })
		local order = {}
		local runService = client.game:GetService("RunService")
		runService.Heartbeat:Connect(function()
			table.insert(order, "Heartbeat")
		end)
		runService.PreRender:Connect(function(delta)
			table.insert(order, "PreRender" .. string.format("%.3f", delta))
		end)
		runService.RenderStepped:Connect(function()
			table.insert(order, "RenderStepped")
		end)
		client:step(1, 0.025)
		expect(table.concat(order, ",")).toBe("PreRender0.025,RenderStepped,Heartbeat")
		local server = World.new()
		local rendered = 0
		server.game:GetService("RunService").PreRender:Connect(function()
			rendered += 1
		end)
		server:step(3)
		expect(rendered).toBe(0)
	end)
end)
