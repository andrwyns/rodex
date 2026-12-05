--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

describe("Cleanup", function()
	it("releases functions, instances, connections and objects in reverse order", function()
		local world = World.new({ project = "roblox" })
		local Cleanup = world:require("ReplicatedStorage.Shared.Cleanup")
		local order = {}
		local part = world.instances.new("Part")
		part.Parent = world.workspace
		local event = world.instances.new("BindableEvent")
		local fired = 0
		world:call(function()
			local cleanup = Cleanup.new()
			cleanup:add(function()
				table.insert(order, "first")
			end)
			expect(cleanup:add(part)).toBe(part)
			local connection = cleanup:connect(event.Event, function()
				fired += 1
			end)
			cleanup:add({
				destroy = function()
					table.insert(order, "object")
				end,
			})
			cleanup:add(function()
				table.insert(order, "last")
			end)
			cleanup:clean()
			event:Fire()
			expect(connection.Connected).toBe(false)
		end)
		expect(order[1]).toBe("last")
		expect(order[2]).toBe("object")
		expect(order[3]).toBe("first")
		expect(part.Parent).toBeNil()
		expect(fired).toBe(0)
	end)

	it("releases each item once and releases late additions after destroy", function()
		local world = World.new({ project = "roblox" })
		local Cleanup = world:require("ReplicatedStorage.Shared.Cleanup")
		local calls = 0
		world:call(function()
			local cleanup = Cleanup.new()
			cleanup:add(function()
				calls += 1
			end)
			cleanup:clean()
			cleanup:clean()
			cleanup:destroy()
			expect(cleanup:isDestroyed()).toBe(true)
			cleanup:add(function()
				calls += 10
			end)
		end)
		expect(calls).toBe(11)
	end)

	it("cancels pending threads, survives cleanup from inside its own thread and finishes after an error", function()
		local world = World.new({ project = "roblox" })
		local Cleanup = world:require("ReplicatedStorage.Shared.Cleanup")
		local ran, released, selfCleaned = false, false, false
		local task = world.env.task
		world:call(function()
			local cleanup = Cleanup.new()
			cleanup:add(task.delay(5, function()
				ran = true
			end))
			cleanup:add(function()
				released = true
			end)
			cleanup:add(function()
				error("boom")
			end)
			expect(function()
				cleanup:clean()
			end).toThrow("boom")
			local own = Cleanup.new()
			own:add(task.spawn(function()
				own:clean()
				selfCleaned = true
			end))
		end)
		world:advance(6)
		expect(ran).toBe(false)
		expect(released).toBe(true)
		expect(selfCleaned).toBe(true)
	end)

	it("rejects nil and items it cannot release", function()
		local world = World.new({ project = "roblox" })
		local Cleanup = world:require("ReplicatedStorage.Shared.Cleanup")
		world:call(function()
			local cleanup = Cleanup.new()
			expect(function()
				cleanup:add(nil)
			end).toThrow("nil")
			cleanup:add(42)
			expect(function()
				cleanup:clean()
			end).toThrow("cannot release")
		end)
	end)
end)

describe("StateMachine", function()
	local world = World.new({ project = "roblox" })
	local StateMachine = world:require("ReplicatedStorage.Shared.StateMachine")

	it("runs exit before enter, resets elapsed and reports changes", function()
		local log = {}
		local machine = StateMachine.new({
			Idle = {
				exit = function(_, to)
					table.insert(log, "exit Idle to " .. to)
				end,
				update = function(_, _, elapsed)
					return if elapsed >= 1 then "Chase" else nil
				end,
			},
			Chase = {
				enter = function(_, from)
					table.insert(log, "enter Chase from " .. from)
				end,
			},
		}, "Idle")
		machine.onChanged = function(to, from)
			table.insert(log, from .. ">" .. to)
		end
		machine:update(0.5)
		expect(machine.state).toBe("Idle")
		machine:update(0.6)
		expect(machine.state).toBe("Chase")
		expect(machine.elapsed).toBe(0)
		expect(log[1]).toBe("exit Idle to Chase")
		expect(log[2]).toBe("enter Chase from Idle")
		expect(log[3]).toBe("Idle>Chase")
	end)

	it("queues a transition requested inside enter until the current one finishes", function()
		local log = {}
		local machine
		machine = StateMachine.new({
			A = {},
			B = {
				enter = function()
					table.insert(log, "enter B")
					machine:transition("C")
					table.insert(log, "after request")
				end,
				exit = function()
					table.insert(log, "exit B")
				end,
			},
			C = {
				enter = function()
					table.insert(log, "enter C")
				end,
			},
		}, "A")
		machine:transition("B")
		expect(machine.state).toBe("C")
		expect(table.concat(log, ",")).toBe("enter B,after request,exit B,enter C")
	end)

	it("rejects unknown states", function()
		expect(function()
			StateMachine.new({ A = {} }, "Missing")
		end).toThrow("unknown initial state")
		local machine = StateMachine.new({ A = {} }, "A")
		expect(function()
			machine:transition("Nope")
		end).toThrow("unknown state")
	end)
end)

describe("ServiceLoader", function()
	local function container(world, sources)
		local folder = world.instances.new("Folder")
		folder.Name = "Services"
		folder.Parent = world.game:GetService("ServerScriptService")
		for name, source in sources do
			local module = world.instances.new("ModuleScript")
			module.Name = name
			world:setSource(module, source, name)
			module.Parent = folder
		end
		return folder
	end

	it("inits by priority then name, and starts only after every init", function()
		local world = World.new({ project = "roblox" })
		local ServiceLoader = world:require("ReplicatedStorage.Shared.ServiceLoader")
		local log = "local Log = require(script.Parent.Log).entries "
		local folder = container(world, {
			Log = "return { Priority = -10, entries = {} }",
			Beta = log
				.. "return { Init = function() table.insert(Log, 'init Beta') end, Start = function() table.insert(Log, 'start Beta') end }",
			Alpha = log .. "return { Init = function() table.insert(Log, 'init Alpha') end }",
			Data = log
				.. "return { Priority = -1, Init = function(self, services) self.sawBeta = services.Beta ~= nil; table.insert(Log, 'init Data') end }",
		})
		local services = world:call(function()
			return ServiceLoader.start(folder)
		end)
		world:settle()
		expect(table.concat(services.Log.entries, ",")).toBe("init Data,init Alpha,init Beta,start Beta")
		expect(services.Data.sawBeta).toBe(true)
	end)

	it("names the module whose require or Init fails and never starts after a failed Init", function()
		local world = World.new({ project = "roblox" })
		local ServiceLoader = world:require("ReplicatedStorage.Shared.ServiceLoader")
		local broken = container(world, { Broken = "error('bad module')" })
		local ok, err = world:call(function()
			return pcall(ServiceLoader.start, broken)
		end)
		expect(ok).toBe(false)
		expect(err).toContain("Services.Broken failed to load")
		local failing = container(world, {
			A = "return { Init = function() error('no config') end }",
			B = "return { Start = function(self) self.started = true end }",
		})
		local ok2, err2 = world:call(function()
			return pcall(ServiceLoader.start, failing)
		end)
		world:settle()
		expect(ok2).toBe(false)
		expect(err2).toContain("A.Init failed")
		local B = world:call(function()
			return world:_requireModule(failing.B)
		end)
		expect(B.started).toBeNil()
	end)
end)
