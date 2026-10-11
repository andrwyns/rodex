--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3 = roblox.Vector3

local function boot()
	local world = Bench.server()
	local Combat = Bench.module(world, "ServerScriptService.Server.Combat")
	local attack = world:makeRemote("RemoteEvent", "Attack")
	local hit = world:makeRemote("RemoteEvent", "Hit")
	world:call(function()
		local combat = Combat.new({ attack = attack, hit = hit, damage = 20, range = 10, cooldown = 0.5 })
		combat:start()
	end)
	return world, attack, hit
end

local function fighter(world, position)
	local player = world.players.add({ character = true })
	player.Character.HumanoidRootPart.Position = position
	return player
end

local function npc(world, position)
	local new = world.instances.new
	local model = new("Model")
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.Position = position
	root.Parent = model
	new("Humanoid").Parent = model
	model.Parent = world.workspace
	return model
end

local function swing(world, attack, player, ...)
	local args = table.pack(...)
	world:call(function()
		attack:_clientFire(player, table.unpack(args, 1, args.n))
	end)
	world:advance(0.05)
end

local function health(model)
	return model:FindFirstChildOfClass("Humanoid").Health
end

local function hitsSent(world, hit)
	local count = 0
	for _, message in world.network do
		if message.remote == hit and message.direction == "toAllClients" then
			count += 1
		end
	end
	return count
end

describe("T08", function()
	it("[C1] a valid hit deals damage and notifies clients", function()
		local world, attack, hit = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local target = npc(world, Vector3.new(5, 3, 0))
		swing(world, attack, attacker, target)
		expect(health(target)).toBe(80)
		expect(hitsSent(world, hit)).toBe(1)
		local victim = fighter(world, Vector3.new(0, 3, 4))
		world:advance(1)
		swing(world, attack, attacker, victim.Character)
		expect(health(victim.Character)).toBe(80)
	end)

	it("[C2] client-supplied damage is ignored", function()
		local world, attack = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local target = npc(world, Vector3.new(5, 3, 0))
		swing(world, attack, attacker, target, 1000)
		expect(health(target)).toBe(80)
	end)

	it("[C3] range is enforced", function()
		local world, attack = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local target = npc(world, Vector3.new(30, 3, 0))
		swing(world, attack, attacker, target)
		expect(health(target)).toBe(100)
	end)

	it("[C4] cooldown is enforced per attacker", function()
		local world, attack = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local other = fighter(world, Vector3.new(0, 3, 2))
		local target = npc(world, Vector3.new(5, 3, 0))
		world:call(function()
			for _ = 1, 5 do
				attack:_clientFire(attacker, target)
			end
			attack:_clientFire(other, target)
		end)
		expect(health(target)).toBe(60)
		world:advance(0.6)
		swing(world, attack, attacker, target)
		expect(health(target)).toBe(40)
	end)

	it("[C5] no self-hits or friendly fire", function()
		local world, attack = boot()
		local teams = world.game:GetService("Teams")
		local red = world.instances.new("Team")
		red.Name = "Red"
		red.Parent = teams
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local friend = fighter(world, Vector3.new(3, 3, 0))
		attacker.Team = red
		friend.Team = red
		swing(world, attack, attacker, attacker.Character)
		world:advance(1)
		swing(world, attack, attacker, friend.Character)
		expect(health(attacker.Character)).toBe(100)
		expect(health(friend.Character)).toBe(100)
	end)

	it("[C6] dead or missing characters cannot fight", function()
		local world, attack = boot()
		local dead = fighter(world, Vector3.new(0, 3, 0))
		local target = npc(world, Vector3.new(5, 3, 0))
		dead.Character.Humanoid.Health = 0
		swing(world, attack, dead, target)
		local ghost = world.players.add({ character = false })
		swing(world, attack, ghost, target)
		expect(health(target)).toBe(100)
		local alive = fighter(world, Vector3.new(0, 3, 1))
		local corpse = npc(world, Vector3.new(4, 3, 0))
		corpse:FindFirstChildOfClass("Humanoid").Health = 0
		swing(world, attack, alive, corpse)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C7] malformed targets are rejected without errors", function()
		local world, attack = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		local target = npc(world, Vector3.new(5, 3, 0))
		local stored = npc(world, Vector3.new(4, 3, 0))
		stored.Parent = world.game:GetService("ReplicatedStorage")
		local bare = world.instances.new("Model")
		bare.Parent = world.workspace
		for _, argument in
			{ nil, "Zombie", 7, {}, target.HumanoidRootPart, target:FindFirstChildOfClass("Humanoid"), bare, stored }
		do
			swing(world, attack, attacker, argument)
			world:advance(1)
		end
		expect(health(target)).toBe(100)
		expect(health(stored)).toBe(100)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] leaving players cause no errors or leaks", function()
		local world, attack = boot()
		local target = npc(world, Vector3.new(5, 3, 0))
		local warm = fighter(world, Vector3.new(0, 3, 0))
		swing(world, attack, warm, target)
		world.players.remove(warm)
		world:advance(1)
		local baseline = world:liveConnections()
		for _ = 1, 20 do
			local player = fighter(world, Vector3.new(0, 3, 0))
			local victim = fighter(world, Vector3.new(2, 3, 0))
			swing(world, attack, player, victim.Character)
			world.players.remove(victim)
			swing(world, attack, player, victim.Character)
			world.players.remove(player)
			world:advance(1)
		end
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local world, attack = boot()
		local attacker = fighter(world, Vector3.new(0, 3, 0))
		swing(world, attack, attacker, npc(world, Vector3.new(5, 3, 0)))
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
