--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local function setup()
	local world = World.new({ project = "roblox", isClient = true })
	local ObjectPool = world:require("ReplicatedStorage.Shared.ObjectPool")
	local template = world.instances.new("Part")
	template.Name = "Bolt"
	return world, ObjectPool, template
end

local function deferDestroying(world, item)
	local signal = world:signalOf(item, "Destroying")
	local pending = {}
	signal.Fire = function(self)
		for _, connection in self._connections do
			table.insert(pending, connection._handler)
		end
	end
	return function()
		for _, handler in pending do
			handler()
		end
		table.clear(pending)
	end
end

describe("ObjectPool", function()
	it("prewarms up to the cap and reuses released instances", function()
		local world, ObjectPool, template = setup()
		local created = 0
		world:call(function()
			local pool = ObjectPool.new({
				create = function()
					created += 1
					return template:Clone()
				end,
				capacity = 3,
				prewarm = 5,
			})
			expect(created).toBe(3)
			expect(pool:stats().idle).toBe(3)
			local first = pool:acquire()
			local second = pool:acquire()
			local third = pool:acquire()
			expect(first ~= nil and second ~= nil and third ~= nil).toBe(true)
			expect(first ~= second and second ~= third and first ~= third).toBe(true)
			expect(pool:acquire()).toBeNil()
			expect(pool:stats().active).toBe(3)
			expect(pool:release(second)).toBe(true)
			expect(pool:acquire()).toBe(second)
			expect(created).toBe(3)
		end)
	end)

	it("creates lazily from a template and parks idle items in a hidden container", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 2 })
			expect(pool:stats().idle).toBe(0)
			local item = pool:acquire()
			expect(item.Name).toBe("Bolt")
			expect(item ~= template).toBe(true)
			item.Parent = world.workspace
			pool:release(item)
			expect(item.Parent ~= world.workspace).toBe(true)
			expect(item.Parent ~= nil).toBe(true)
			expect(item.Parent:IsDescendantOf(world.workspace)).toBe(false)
			expect(item:IsDescendantOf(world.game)).toBe(false)
		end)
	end)

	it("parks at a far CFrame inside the given container without reparenting", function()
		local world, ObjectPool, template = setup()
		local folder = world.instances.new("Folder")
		folder.Parent = world.workspace
		local far = CFrame.new(0, -10000, 0)
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 2, container = folder, parkAt = far })
			local item = pool:acquire()
			item.Parent = folder
			item.CFrame = CFrame.new(5, 5, 5)
			local parented = 0
			item:GetPropertyChangedSignal("Parent"):Connect(function()
				parented += 1
			end)
			pool:release(item)
			expect((item.Position - Vector3.new(0, -10000, 0)).Magnitude < 1e-6).toBe(true)
			expect(item.Parent).toBe(folder)
			expect(parented).toBe(0)
			pool:destroy()
			expect(folder.Parent).toBe(world.workspace)
		end)
	end)

	it("runs the reset hook on release and ignores a double release", function()
		local world, ObjectPool, template = setup()
		local resets = 0
		world:call(function()
			local pool = ObjectPool.new({
				template = template,
				capacity = 2,
				reset = function(item)
					resets += 1
					item.Transparency = 0
				end,
			})
			local item = pool:acquire()
			item.Transparency = 0.5
			expect(pool:release(item)).toBe(true)
			expect(pool:release(item)).toBe(false)
			expect(resets).toBe(1)
			expect(item.Transparency).toBe(0)
			expect(pool:stats().idle).toBe(1)
			local a = pool:acquire()
			local b = pool:acquire()
			expect(a ~= b).toBe(true)
			expect(b ~= nil).toBe(true)
		end)
	end)

	it("rejects foreign instances and drops items destroyed while in use", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 1 })
			expect(function()
				pool:release(template)
			end).toThrow()
			local item = pool:acquire()
			expect(pool:acquire()).toBeNil()
			item:Destroy()
			expect(pool:release(item)).toBe(false)
			expect(pool:owns(item)).toBe(false)
			local replacement = pool:acquire()
			expect(replacement ~= nil and replacement ~= item).toBe(true)
		end)
	end)

	it("frees the slot of an item destroyed while in use without a release", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 1 })
			local item = pool:acquire()
			item:Destroy()
			expect(pool:owns(item)).toBe(false)
			expect(pool:stats().active).toBe(0)
			local replacement = pool:acquire()
			expect(replacement ~= nil and replacement ~= item).toBe(true)
			expect(pool:release(replacement)).toBe(true)
			replacement:Destroy()
			expect(pool:stats().idle).toBe(0)
			expect(pool:stats().active).toBe(0)
		end)
	end)

	it("stays consistent when Destroying handlers run late", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 1 })
			local item = pool:acquire()
			local flush = deferDestroying(world, item)
			item:Destroy()
			expect(pool:release(item)).toBe(false)
			local replacement = pool:acquire()
			expect(replacement ~= nil and replacement ~= item).toBe(true)
			flush()
			expect(pool:stats().active).toBe(1)
			pool:release(replacement)
			local flushIdle = deferDestroying(world, replacement)
			replacement:Destroy()
			local fresh = pool:acquire()
			expect(fresh ~= nil and fresh ~= replacement).toBe(true)
			flushIdle()
			expect(pool:stats().idle).toBe(0)
			expect(pool:stats().active).toBe(1)
		end)
	end)

	it("ignores a stale release from an earlier lease once the item is handed out again", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 2 })
			local item, firstLease = pool:acquire()
			expect(pool:release(item, firstLease)).toBe(true)
			local again, secondLease = pool:acquire()
			expect(again).toBe(item)
			expect(secondLease ~= firstLease).toBe(true)
			expect(pool:release(item, firstLease)).toBe(false)
			expect(pool:stats().idle).toBe(0)
			local other = pool:acquire()
			expect(other ~= item).toBe(true)
			expect(pool:release(item, secondLease)).toBe(true)
			expect(pool:release(item, secondLease)).toBe(false)
		end)
	end)

	it("skips idle items destroyed by someone else", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 1, prewarm = 1 })
			local item = pool:acquire()
			pool:release(item)
			item:Destroy()
			local fresh = pool:acquire()
			expect(fresh ~= nil and fresh ~= item).toBe(true)
			expect(fresh.Parent).toBeNil()
		end)
	end)

	it("destroys an item whose reset fails instead of pooling it", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({
				template = template,
				capacity = 1,
				reset = function()
					error("reset failed")
				end,
			})
			local item = pool:acquire()
			expect(function()
				pool:release(item)
			end).toThrow("reset failed")
			expect(pool:owns(item)).toBe(false)
			expect(pool:stats().idle).toBe(0)
			expect(pool:acquire() ~= nil).toBe(true)
		end)
	end)

	it("destroys idle items on teardown and items released afterwards", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			local pool = ObjectPool.new({ template = template, capacity = 2 })
			local idle = pool:acquire()
			local active = pool:acquire()
			pool:release(idle)
			pool:destroy()
			pool:destroy()
			expect(pool:acquire()).toBeNil()
			expect(function()
				idle.Parent = world.workspace
			end).toThrow()
			expect(pool:release(active)).toBe(false)
			expect(function()
				active.Parent = world.workspace
			end).toThrow()
		end)
	end)

	it("validates its options", function()
		local world, ObjectPool, template = setup()
		world:call(function()
			expect(function()
				ObjectPool.new({ template = template, capacity = 0 })
			end).toThrow()
			expect(function()
				ObjectPool.new({ capacity = 2 })
			end).toThrow()
			expect(function()
				ObjectPool.new({
					template = template,
					create = function()
						return template:Clone()
					end,
					capacity = 2,
				})
			end).toThrow()
		end)
	end)
end)
