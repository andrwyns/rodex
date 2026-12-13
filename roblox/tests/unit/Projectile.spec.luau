--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local function box(world, name, position, size, parent)
	local part = world.instances.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Parent = parent or world.workspace
	return part
end

local function dummy(world, name, position, limbs)
	local model = world.instances.new("Model")
	model.Name = name
	local root = box(world, "HumanoidRootPart", position, Vector3.new(2, 2, 1), model)
	for index = 1, limbs or 0 do
		box(world, "Limb" .. index, position + Vector3.new(0, 0, -index * 0.6), Vector3.new(1, 2, 0.2), model)
	end
	world.instances.new("Humanoid").Parent = model
	model.PrimaryPart = root
	model.Parent = world.workspace
	return model
end

local function health(model)
	return model:FindFirstChildOfClass("Humanoid").Health
end

local function core()
	local world = World.new({ project = "roblox" })
	local Projectile = world:require("ReplicatedStorage.Shared.Projectile")
	local function make(config, onHit, origin, direction)
		return world:call(function()
			return Projectile.new({
				config = config,
				origin = origin or Vector3.new(0, 10, 0),
				direction = direction or Vector3.new(1, 0, 0),
				onHit = onHit,
			})
		end)
	end
	local function advance(projectile, elapsed)
		return world:call(function()
			return projectile:advanceTo(elapsed)
		end)
	end
	return world, Projectile, make, advance
end

describe("Projectile", function()
	it("follows the closed-form arc under gravity at any frame rate", function()
		local _, _, make, advance = core()
		local config = { speed = 50, maxDistance = 1000, gravity = Vector3.new(0, -20, 0) }
		local stepped = make(config)
		for frame = 1, 30 do
			advance(stepped, frame / 60)
		end
		local jumped = make(config)
		advance(jumped, 0.5)
		expect(stepped.position.X).toBeCloseTo(25, 4)
		expect(stepped.position.Y).toBeCloseTo(7.5, 4)
		expect(jumped.position.Y).toBeCloseTo(7.5, 4)
		expect(jumped:at(1).Y).toBeCloseTo(0, 4)
		expect(stepped.alive).toBe(true)
	end)

	it("lands on the floor along the arc", function()
		local world, _, make, advance = core()
		box(world, "Floor", Vector3.new(0, -0.5, 0), Vector3.new(400, 1, 400))
		local shell = make({ speed = 50, maxDistance = 1000, gravity = Vector3.new(0, -20, 0), step = 0.05 })
		advance(shell, 5)
		expect(shell.ended).toBe("hit")
		expect(shell.position.Y).toBeCloseTo(0, 3)
		expect(shell.position.X).toBeGreaterThan(48)
		expect(shell.position.X).toBeLessThan(52)
		expect(shell.time).toBeGreaterThan(0.95)
		expect(shell.time).toBeLessThan(1.05)
	end)

	it("raycasts the whole step, so thin walls stop fast projectiles", function()
		local world, _, make, advance = core()
		box(world, "Wall", Vector3.new(15.1, 10, 0), Vector3.new(0.2, 10, 10))
		local hits = {}
		local bullet = make({ speed = 100, maxDistance = 200, step = 0.1 }, function(result)
			table.insert(hits, result.Instance.Name)
			return "stop"
		end)
		expect(advance(bullet, 1)).toBe(false)
		expect(#hits).toBe(1)
		expect(bullet.ended).toBe("hit")
		expect(bullet.position.X).toBeCloseTo(15, 4)
		expect(bullet.distance).toBeCloseTo(15, 4)
		expect(bullet.time).toBeCloseTo(0.15, 4)
	end)

	it("ends at maxDistance and never hits beyond it", function()
		local world, _, make, advance = core()
		box(world, "Far", Vector3.new(47, 10, 0), Vector3.new(2, 4, 4))
		local hits = 0
		local bullet = make({ speed = 100, maxDistance = 45, step = 0.1 }, function()
			hits += 1
			return "stop"
		end)
		advance(bullet, 2)
		expect(hits).toBe(0)
		expect(bullet.ended).toBe("distance")
		expect(bullet.distance).toBeCloseTo(45, 4)
		expect(bullet.position.X).toBeCloseTo(45, 4)
	end)

	it("pierces up to its limit, never re-hits a pierced part, and passes ignored parts for free", function()
		local world, _, make, advance = core()
		for index = 1, 4 do
			box(world, "Target" .. index, Vector3.new(index * 10, 10, 0), Vector3.new(1, 4, 4))
		end
		box(world, "Glass", Vector3.new(5, 10, 0), Vector3.new(0.5, 4, 4))
		local hits = {}
		local bullet = make({ speed = 100, maxDistance = 200, pierce = 2, step = 0.25 }, function(result)
			table.insert(hits, result.Instance.Name)
			return if result.Instance.Name == "Glass" then "pass" else nil
		end)
		advance(bullet, 1)
		expect(table.concat(hits, ",")).toBe("Glass,Target1,Target2,Target3")
		expect(bullet.hits).toBe(3)
		expect(bullet.ended).toBe("hit")
		expect(bullet.position.X).toBeCloseTo(29.5, 4)
	end)

	it("stops at once when onHit stops the projectile", function()
		local world, _, make, advance = core()
		for index = 1, 3 do
			box(world, "Target" .. index, Vector3.new(index * 2, 10, 0), Vector3.new(1, 4, 4))
		end
		local hits = {}
		local bullet = make({ speed = 100, maxDistance = 200, pierce = 5, step = 0.25 }, function(result, projectile)
			table.insert(hits, result.Instance.Name)
			projectile:stop()
			return nil
		end)
		expect(advance(bullet, 1)).toBe(false)
		expect(table.concat(hits, ",")).toBe("Target1")
		expect(bullet.ended).toBe("stopped")
		expect(bullet.position.X).toBeCloseTo(1.5, 4)
	end)

	it("expires at its lifetime", function()
		local _, _, make, advance = core()
		local bullet = make({ speed = 10, maxDistance = 100, lifetime = 0.3 })
		expect(advance(bullet, 0.2)).toBe(true)
		expect(advance(bullet, 5)).toBe(false)
		expect(bullet.ended).toBe("lifetime")
		expect(bullet.time).toBeCloseTo(0.3, 6)
		expect(bullet.position.X).toBeCloseTo(3, 4)
	end)

	it("fast-forwards a late cosmetic copy to the same impact", function()
		local world, _, make, advance = core()
		box(world, "Wall", Vector3.new(40, 10, 0), Vector3.new(1, 10, 10))
		local config = { speed = 120, maxDistance = 300 }
		local live = make(config)
		for frame = 1, 30 do
			advance(live, frame / 60)
		end
		local late = make(config)
		advance(late, 0.5)
		expect(live.ended).toBe("hit")
		expect(late.ended).toBe("hit")
		expect(late.position.X).toBeCloseTo(live.position.X, 6)
		expect(late.time).toBeCloseTo(live.time, 6)
	end)

	it("rejects invalid configurations and directions", function()
		local _, Projectile, make = core()
		expect(function()
			Projectile.validate({ speed = 0, maxDistance = 10 })
		end).toThrow("speed")
		expect(function()
			Projectile.validate({ speed = 0 / 0, maxDistance = 10 })
		end).toThrow("speed")
		expect(function()
			Projectile.validate({ speed = 10, maxDistance = 10, pierce = 1.5 })
		end).toThrow("pierce")
		expect(function()
			Projectile.validate({ speed = 1e6, maxDistance = 10, step = 1 })
		end).toThrow("limit")
		expect(function()
			make({ speed = 10, maxDistance = 10 }, nil, nil, Vector3.new(0, 0 / 0, 0))
		end).toThrow("direction")
	end)
end)

local RIFLE = { damage = 25, cooldown = 0.25, projectile = { speed = 300, maxDistance = 120, step = 1 / 60 } }
local LANCE = { damage = 10, cooldown = 0, projectile = { speed = 300, maxDistance = 120, pierce = 2 } }

local function service(options)
	local world = World.new({ project = "roblox" })
	local ProjectileService = world:require("ServerScriptService.Server.ProjectileService")
	local clock = { now = 500 }
	local ammo = { count = 3, calls = 0 }
	local replicate = world:makeRemote("UnreliableRemoteEvent", "ProjectileFired")
	local svc = world:call(function()
		local opts = {
			weapons = { Rifle = RIFLE, Lance = LANCE },
			clock = function()
				return clock.now
			end,
			takeAmmo = function()
				ammo.calls += 1
				if ammo.count <= 0 then
					return false
				end
				ammo.count -= 1
				return true
			end,
			replicate = replicate,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return ProjectileService.new(opts)
	end)
	world.spawnPosition = Vector3.new(0, 3, 0)
	local player = world.players.add({ character = true })
	local function fire(weapon, origin, direction, fireTime)
		return world:call(function()
			return svc:fire(player, weapon, origin, direction, fireTime)
		end)
	end
	return world, svc, player, clock, ammo, fire, replicate
end

local FORWARD = Vector3.new(0, 0, -1)
local MUZZLE = Vector3.new(0, 3.5, -1)

local function partCount(world)
	local count = 0
	for _, item in world.workspace:GetDescendants() do
		if item:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

describe("ProjectileService", function()
	it("simulates accepted shots without parts and damages the first target once", function()
		local world, svc, _, clock, ammo, fire = service()
		local front = dummy(world, "Front", Vector3.new(0, 3.5, -30), 3)
		local behind = dummy(world, "Behind", Vector3.new(0, 3.5, -40))
		local before = partCount(world)
		local shot, reason = fire("Rifle", MUZZLE, FORWARD)
		expect(reason).toBeNil()
		expect(shot.startTime).toBe(500)
		expect(#svc.active).toBe(1)
		expect(partCount(world)).toBe(before)
		clock.now += 0.05
		world:call(function()
			svc:update()
		end)
		expect(health(front)).toBe(100)
		clock.now += 0.1
		world:call(function()
			svc:update()
		end)
		expect(health(front)).toBe(75)
		expect(health(behind)).toBe(100)
		expect(#svc.active).toBe(0)
		expect(ammo.count).toBe(2)
	end)

	it("pierces each model once, passes allies and stops at walls", function()
		local allies = {}
		local world, _, _, _, _, fire = service({
			canDamage = function(_, target)
				return allies[target] == nil
			end,
		})
		local first = dummy(world, "First", Vector3.new(0, 3.5, -10), 3)
		local ally = dummy(world, "Ally", Vector3.new(0, 3.5, -20))
		allies[ally] = true
		local second = dummy(world, "Second", Vector3.new(0, 3.5, -30), 2)
		box(world, "Wall", Vector3.new(0, 3.5, -40), Vector3.new(10, 10, 1))
		local third = dummy(world, "Third", Vector3.new(0, 3.5, -50))
		local shot = fire("Lance", MUZZLE, FORWARD, 499)
		expect(shot).never.toBeNil()
		expect(health(first)).toBe(90)
		expect(health(ally)).toBe(100)
		expect(health(second)).toBe(90)
		expect(health(third)).toBe(100)
		expect(shot.projectile.ended).toBe("hit")
		expect(shot.projectile.position.Z).toBeCloseTo(-39.5, 3)
	end)

	it("rejects spoofed origins, bad directions, cooldown spam and empty ammo without spending ammo", function()
		local world, _, _, clock, ammo, fire = service()
		local function reason(...)
			return select(2, fire(...))
		end
		expect(reason("Sniper", MUZZLE, FORWARD)).toBe("unknown weapon")
		expect(reason("Rifle", MUZZLE, Vector3.new(0, 0, -2))).toBe("direction not unit")
		expect(reason("Rifle", MUZZLE, Vector3.new(0, 0 / 0, 0))).toBe("invalid vector")
		expect(reason("Rifle", Vector3.new(0, 3.5, -20), FORWARD)).toBe("origin too far")
		expect(reason("Rifle", MUZZLE, FORWARD, 0 / 0)).toBe("invalid time")
		box(world, "Pillar", Vector3.new(3, 3, 0), Vector3.new(1, 10, 10))
		expect(reason("Rifle", Vector3.new(3.8, 3, 0), FORWARD)).toBe("origin obstructed")
		expect(ammo.calls).toBe(0)
		expect(reason("Rifle", MUZZLE, FORWARD)).toBeNil()
		expect(reason("Rifle", MUZZLE, FORWARD)).toBe("cooldown")
		clock.now += 0.25
		expect(reason("Rifle", MUZZLE, FORWARD)).toBeNil()
		clock.now += 0.25
		expect(reason("Rifle", MUZZLE, FORWARD)).toBeNil()
		clock.now += 0.25
		expect(reason("Rifle", MUZZLE, FORWARD)).toBe("no ammo")
		expect(ammo.calls).toBe(4)
	end)

	it("bounds client fire times by maxRewind and fast-forwards from the server clock", function()
		local _, _, _, clock, _, fire = service({ maxRewind = 0.1 })
		local old = fire("Rifle", MUZZLE, FORWARD, 400)
		expect(old.startTime).toBeCloseTo(499.9, 6)
		expect(old.projectile.position.Z).toBeCloseTo(-31, 3)
		clock.now += 1
		local future = fire("Rifle", MUZZLE, FORWARD, 9999)
		expect(future.startTime).toBe(501)
		expect(future.projectile.time).toBe(0)
	end)

	it("steps shots on Heartbeat and releases everything on destroy", function()
		local world, svc, player, clock, _, fire = service()
		local target = dummy(world, "Target", Vector3.new(0, 3.5, -60))
		world:call(function()
			svc:start()
		end)
		fire("Rifle", MUZZLE, FORWARD)
		clock.now += 0.25
		world:step(1)
		expect(health(target)).toBe(75)
		fire("Rifle", MUZZLE, FORWARD)
		expect(#svc.active).toBe(1)
		local shot = svc.active[1]
		world:call(function()
			svc:destroy()
		end)
		expect(#svc.active).toBe(0)
		expect(shot.projectile.ended).toBe("stopped")
		expect(world:signalOf(world.game:GetService("RunService"), "Heartbeat"):connectionCount()).toBe(0)
		expect(world:signalOf(world.game:GetService("Players"), "PlayerRemoving"):connectionCount()).toBe(0)
		expect(svc._lastUsed[player]).toBeNil()
	end)

	it("isolates a throwing canDamage or onHit to its own shot", function()
		local errors = {}
		local world, svc, _, clock, _, fire = service({
			canDamage = function(_, target)
				if target.Name == "Bad" then
					error("canDamage broke")
				end
				return true
			end,
			onHit = function(_, target)
				if target.Name == "Cursed" then
					error("onHit broke")
				end
			end,
			onError = function(err, shot)
				table.insert(errors, { tostring(err), shot })
			end,
		})
		local bad = dummy(world, "Bad", Vector3.new(0, 3.5, -60))
		local cursed = dummy(world, "Cursed", Vector3.new(60, 3.5, 0))
		local good = dummy(world, "Good", Vector3.new(-60, 3.5, 0))
		local first = fire("Lance", MUZZLE, FORWARD)
		local second = fire("Lance", Vector3.new(1, 3.5, 0), Vector3.new(1, 0, 0))
		local third = fire("Lance", Vector3.new(-1, 3.5, 0), Vector3.new(-1, 0, 0))
		expect(#svc.active).toBe(3)
		clock.now += 0.5
		world:call(function()
			svc:update()
		end)
		expect(health(bad)).toBe(100)
		expect(health(cursed)).toBe(90)
		expect(health(good)).toBe(90)
		expect(#errors).toBe(2)
		expect(errors[1][1]:find("canDamage broke") ~= nil).toBe(true)
		expect(errors[1][2]).toBe(first)
		expect(errors[2][1]:find("onHit broke") ~= nil).toBe(true)
		expect(errors[2][2]).toBe(second)
		expect(first.projectile.alive).toBe(false)
		expect(second.projectile.alive).toBe(false)
		expect(third.projectile.ended).toBe("distance")
		expect(#svc.active).toBe(0)
	end)

	it("damages a character hit through a part in a nested model", function()
		local world, svc, _, clock, _, fire = service()
		local target = dummy(world, "Knight", Vector3.new(0, 3.5, -30))
		local armor = world.instances.new("Model")
		armor.Name = "Armor"
		box(world, "Plate", Vector3.new(0, 3.5, -29), Vector3.new(2, 2, 0.2), armor)
		armor.Parent = target
		local shed = world.instances.new("Model")
		shed.Name = "Shed"
		local wall = world.instances.new("Model")
		wall.Name = "Wall"
		box(world, "Board", Vector3.new(60, 3.5, 0), Vector3.new(1, 10, 10), wall)
		wall.Parent = shed
		shed.Parent = world.workspace
		local shot = fire("Lance", MUZZLE, FORWARD)
		local miss = fire("Lance", Vector3.new(1, 3.5, 0), Vector3.new(1, 0, 0))
		clock.now += 0.5
		world:call(function()
			svc:update()
		end)
		expect(health(target)).toBe(90)
		expect(shot.projectile.ended).toBe("distance")
		expect(miss.projectile.ended).toBe("hit")
		expect(miss.projectile.position.X).toBeCloseTo(59.5, 3)
	end)

	it("accepts fire requests through RemoteGuard and replicates the parameters", function()
		local world, svc, player, clock, _, _, replicate = service()
		local target = dummy(world, "Target", Vector3.new(0, 3.5, -20))
		local request = world:makeRemote("RemoteEvent", "Fire")
		local RemoteGuard = world:require("ServerScriptService.Server.RemoteGuard")
		local violations = {}
		world:call(function()
			local guard = RemoteGuard.new({
				onViolation = function(_, _, why)
					table.insert(violations, why)
				end,
			})
			svc:listen(guard, request)
			request:_clientFire(player, "Rifle", MUZZLE, FORWARD * 3)
			request:_clientFire(player, "Rifle", MUZZLE, FORWARD, 500)
			clock.now += 0.1
			svc:update()
		end)
		expect(#violations).toBe(1)
		expect(health(target)).toBe(75)
		local sent = 0
		for _, message in world.network do
			if message.remote == replicate and message.direction == "toAllClients" then
				sent += 1
				expect(message.args[1]).toBe(player)
				expect(message.args[2]).toBe("Rifle")
				expect(message.args[5]).toBe(500)
			end
		end
		expect(sent).toBe(1)
	end)
end)

describe("Projectile harness filters", function()
	it("honors ExcludeInstances over IncludeInstances in Raycast", function()
		local world = World.new({ project = "roblox" })
		local folder = world.instances.new("Folder")
		folder.Parent = world.workspace
		local near = box(world, "Near", Vector3.new(5, 0, 0), Vector3.new(1, 1, 1), folder)
		box(world, "Far", Vector3.new(10, 0, 0), Vector3.new(1, 1, 1), folder)
		box(world, "Outside", Vector3.new(3, 0, 0), Vector3.new(1, 1, 1))
		local name = world:call(function()
			local params = world.env.RaycastParams.new()
			params.IncludeInstances = { folder }
			params.ExcludeInstances = { near }
			local result = world.workspace:Raycast(Vector3.zero, Vector3.new(20, 0, 0), params)
			return result and result.Instance.Name
		end)
		expect(name).toBe("Far")
	end)
end)
