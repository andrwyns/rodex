--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local PUNCH = { damage = 10, cooldown = 0.5, size = Vector3.new(4, 5, 4), offset = CFrame.new(0, 0, -3) }

local function dummy(world, name, position, extraParts)
	local new = world.instances.new
	local model = new("Model")
	model.Name = name
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.CFrame = CFrame.new(position)
	root.Parent = model
	for index = 1, extraParts or 0 do
		local limb = new("Part")
		limb.Name = "Limb" .. index
		limb.Size = Vector3.new(1, 2, 1)
		limb.CFrame = CFrame.new(position + Vector3.new(0, -1, 0))
		limb.Parent = model
	end
	new("Humanoid").Parent = model
	model.PrimaryPart = root
	model.Parent = world.workspace
	return model
end

local function setup(options)
	local world = World.new({ project = "roblox" })
	local CombatHitbox = world:require("ServerScriptService.Server.CombatHitbox")
	local PositionHistory = world:require("ReplicatedStorage.Shared.PositionHistory")
	local clock = { now = 100 }
	local hitbox = world:call(function()
		local opts = {
			moves = { Punch = PUNCH },
			clock = function()
				return clock.now
			end,
		}
		for key, value in options or {} do
			opts[key] = value
		end
		return CombatHitbox.new(opts)
	end)
	local attacker = dummy(world, "Attacker", Vector3.new(0, 3, 0))
	return world, hitbox, attacker, clock, CombatHitbox, PositionHistory
end

local function health(model)
	return model:FindFirstChildOfClass("Humanoid").Health
end

describe("CombatHitbox", function()
	it("hits living models in front once each, never the attacker or targets behind", function()
		local world, hitbox, attacker = setup()
		local front = dummy(world, "Front", Vector3.new(0, 3, -3), 3)
		local behind = dummy(world, "Behind", Vector3.new(0, 3, 4))
		local dead = dummy(world, "Dead", Vector3.new(1, 3, -3))
		dead:FindFirstChildOfClass("Humanoid").Health = 0
		local ok, hits = world:call(function()
			return hitbox:tryAttack(attacker, "Punch")
		end)
		expect(ok).toBe(true)
		expect(#hits).toBe(1)
		expect(hits[1]).toBe(front)
		expect(health(front)).toBe(90)
		expect(health(behind)).toBe(100)
		expect(health(attacker)).toBe(100)
	end)

	it("hits a character through parts inside nested models such as armour", function()
		local world, hitbox, attacker = setup()
		local target = dummy(world, "Armoured", Vector3.new(0, 3, -30))
		local armour = world.instances.new("Model")
		armour.Name = "Armour"
		local plate = world.instances.new("Part")
		plate.Size = Vector3.new(2, 2, 1)
		plate.CFrame = CFrame.new(0, 3, -3)
		plate.Parent = armour
		armour.Parent = target
		local prop = world.instances.new("Model")
		local crate = world.instances.new("Part")
		crate.Size = Vector3.new(1, 1, 1)
		crate.CFrame = CFrame.new(1, 3, -3)
		crate.Parent = prop
		prop.Parent = world.workspace
		local ok, hits = world:call(function()
			return hitbox:tryAttack(attacker, "Punch")
		end)
		expect(ok).toBe(true)
		expect(#hits).toBe(1)
		expect(hits[1]).toBe(target)
		expect(health(target)).toBe(90)
	end)

	it("applies per-attacker cooldowns and rejects unknown moves and dead attackers", function()
		local world, hitbox, attacker, clock = setup()
		local other = dummy(world, "Other", Vector3.new(20, 3, 0))
		local results = world:call(function()
			local list = {}
			list[1] = { hitbox:tryAttack(attacker, "Punch") }
			list[2] = { hitbox:tryAttack(attacker, "Punch") }
			list[3] = { hitbox:tryAttack(other, "Punch") }
			list[4] = { hitbox:tryAttack(attacker, "Kick") }
			clock.now += 0.5
			list[5] = { hitbox:tryAttack(attacker, "Punch") }
			other:FindFirstChildOfClass("Humanoid").Health = 0
			clock.now += 1
			list[6] = { hitbox:tryAttack(other, "Punch") }
			return list
		end)
		expect(results[1][1]).toBe(true)
		expect(results[2][2]).toBe("cooldown")
		expect(results[3][1]).toBe(true)
		expect(results[4][2]).toBe("unknown move")
		expect(results[5][1]).toBe(true)
		expect(results[6][2]).toBe("not alive")
	end)

	it("uses a player's character and respects canDamage", function()
		local world, hitbox = setup({
			canDamage = function(_, target)
				return target.Name ~= "Ally"
			end,
		})
		world.spawnPosition = Vector3.new(50, 3, 0)
		local player = world.players.add({ character = true })
		local ally = dummy(world, "Ally", Vector3.new(50, 3, -3))
		local ok, hits = world:call(function()
			return hitbox:tryAttack(player, "Punch")
		end)
		expect(ok).toBe(true)
		expect(#hits).toBe(0)
		expect(health(ally)).toBe(100)
		hitbox:forget(player)
	end)

	it("samples an open swing repeatedly without hitting a model twice", function()
		local world, hitbox, attacker = setup()
		local first = dummy(world, "First", Vector3.new(0, 3, -3))
		local swing = world:call(function()
			return hitbox:begin(attacker, "Punch")
		end)
		local a = world:call(function()
			return hitbox:sample(swing)
		end)
		local late = dummy(world, "Late", Vector3.new(1, 3, -4))
		local b = world:call(function()
			return hitbox:sample(swing)
		end)
		expect(#a).toBe(1)
		expect(#b).toBe(1)
		expect(b[1]).toBe(late)
		expect(health(first)).toBe(90)
	end)
end)

describe("PositionHistory", function()
	it("interpolates within retention and refuses times it no longer holds", function()
		local _, _, _, _, _, PositionHistory = setup()
		local history = PositionHistory.new({ retention = 1 })
		history:push("t", 10, CFrame.new(0, 0, 0))
		history:push("t", 10.1, CFrame.new(10, 0, 0))
		history:push("t", 10.05, CFrame.new(99, 0, 0))
		expect(history:at("t", 10.05).Position.X).toBeCloseTo(5, 4)
		expect(history:at("t", 10.2)).toBeNil()
		history:push("t", 11.5, CFrame.new(20, 0, 0))
		expect(history:at("t", 10.05)).toBeNil()
		expect(history:at("t", 10.6).Position.X).toBeCloseTo(10 + 10 * 0.5 / 1.4, 3)
		expect(history:newest("t")).toBe(11.5)
		history:forget("t")
		expect(history:at("t", 11.5)).toBeNil()
		expect(function()
			PositionHistory.new({ retention = 5 })
		end).toThrow("retention")
	end)
end)

describe("CombatHitbox lag compensation", function()
	local function claimSetup()
		local world, _, attacker, clock, CombatHitbox, PositionHistory = setup()
		local history = PositionHistory.new({ retention = 1 })
		local compensated = world:call(function()
			return CombatHitbox.new({
				moves = { Punch = PUNCH },
				clock = function()
					return clock.now
				end,
				history = history,
				maxRewind = 0.25,
			})
		end)
		local target = dummy(world, "Runner", Vector3.new(0, 3, -12))
		history:push(attacker, 99.8, CFrame.new(0, 3, 0))
		history:push(attacker, 100, CFrame.new(0, 3, 0))
		history:push(target, 99.8, CFrame.new(0, 3, -3))
		history:push(target, 100, CFrame.new(0, 3, -12))
		return world, compensated, attacker, target, clock
	end

	it("accepts a hit where the target was at the client's view time", function()
		local world, hitbox, attacker, target = claimSetup()
		local ok, reason = world:call(function()
			return hitbox:tryClaim(attacker, "Punch", target, 99.85)
		end)
		expect(reason).toBeNil()
		expect(ok).toBe(true)
		expect(health(target)).toBe(90)
	end)

	it("rejects stale, future, out-of-range, obstructed and malformed claims", function()
		local world, hitbox, attacker, target, clock = claimSetup()
		local function claim(time)
			clock.now = 100
			hitbox:forget(attacker)
			return select(
				2,
				world:call(function()
					return hitbox:tryClaim(attacker, "Punch", target, time)
				end)
			)
		end
		expect(claim(99.7)).toBe("time out of range")
		expect(claim(100.5)).toBe("time out of range")
		expect(claim(0 / 0)).toBe("invalid time")
		expect(claim(100)).toBe("out of range")
		local wall = world.instances.new("Part")
		wall.Size = Vector3.new(6, 6, 0.5)
		wall.CFrame = CFrame.new(0, 3, -1.5)
		wall.Parent = world.workspace
		expect(claim(99.8)).toBe("obstructed")
		expect(health(target)).toBe(100)
	end)
end)
