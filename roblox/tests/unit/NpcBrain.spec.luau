--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local FORWARD = Vector3.new(0, 0, -1)

local function load()
	local world = World.new({ project = "roblox" })
	local NpcBrain = world:require("ServerScriptService.Server.NpcBrain")
	local NpcCrowd = world:require("ServerScriptService.Server.NpcCrowd")
	return world, NpcBrain, NpcCrowd
end

local function brainWith(config, home)
	local _, NpcBrain, NpcCrowd = load()
	return NpcBrain.new(config or {}, home or Vector3.zero, { phase = 0 }), NpcBrain, NpcCrowd
end

local function body(position, look, health)
	return { position = position, look = look or FORWARD, health = health or 100, maxHealth = 100 }
end

local function seen(id, position)
	return { id = id, position = position }
end

describe("NpcBrain", function()
	describe("perception", function()
		it("detects targets inside sight range and the view cone only", function()
			local brain = brainWith({ sightRange = 40, fieldOfView = 120 })
			local ahead = brain:tick(0, body(Vector3.zero), { seen("ahead", Vector3.new(0, 0, -20)) })
			expect(ahead.state).toBe("Chase")
			expect(ahead.target).toBe("ahead")
			expect(ahead.reason).toBe("acquired")

			local behind = brainWith({ sightRange = 40, fieldOfView = 120 })
			local decision = behind:tick(0, body(Vector3.zero), { seen("behind", Vector3.new(0, 0, 10)) })
			expect(decision.state).toBe("Patrol")
			expect(decision.target).toBeNil()
			expect(behind:remembers("behind")).toBe(false)

			local far = brainWith({ sightRange = 40, fieldOfView = 120 })
			expect(far:tick(0, body(Vector3.zero), { seen("far", Vector3.new(0, 0, -41)) }).target).toBeNil()
		end)

		it("asks line of sight only for candidates already in range and view", function()
			local asked = {}
			local brain = brainWith({
				sightRange = 40,
				lineOfSight = function(_, _, id)
					table.insert(asked, id)
					return id ~= "walled"
				end,
			})
			local decision = brain:tick(0, body(Vector3.zero), {
				seen("walled", Vector3.new(0, 0, -10)),
				seen("behind", Vector3.new(0, 0, 10)),
				seen("far", Vector3.new(0, 0, -80)),
			})
			expect(decision.target).toBeNil()
			expect(#asked).toBe(1)
			expect(asked[1]).toBe("walled")
		end)

		it("keeps an engaged target outside the view cone until it passes the lose range", function()
			local brain = brainWith({ sightRange = 40, loseRange = 60 })
			brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			local behind = brain:tick(0.2, body(Vector3.zero), { seen("a", Vector3.new(0, 0, 50)) })
			expect(behind.state).toBe("Chase")
			local gone = brain:tick(0.4, body(Vector3.zero), { seen("a", Vector3.new(0, 0, 70)) })
			expect(gone.state).toBe("Search")
			expect(gone.moveTo).toBe(Vector3.new(0, 0, 50))
		end)

		it("searches the last seen position and forgets it when memory expires", function()
			local blocked = false
			local brain = brainWith({
				memory = 3,
				searchTime = 100,
				lineOfSight = function()
					return not blocked
				end,
			})
			brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			blocked = true
			local search = brain:tick(1, body(Vector3.zero), { seen("a", Vector3.new(30, 0, -20)) })
			expect(search.state).toBe("Search")
			expect(search.moveTo).toBe(Vector3.new(0, 0, -20))
			local still = brain:tick(2.9, body(Vector3.new(0, 0, -10)), { seen("a", Vector3.new(30, 0, -20)) })
			expect(still.state).toBe("Search")
			local forgot = brain:tick(3.2, body(Vector3.new(0, 0, -18)), { seen("a", Vector3.new(30, 0, -20)) })
			expect(forgot.state).toBe("Patrol")
			expect(forgot.target).toBeNil()
			expect(brain:remembers("a")).toBe(false)
		end)

		it("gives up a search after searchTime even while memory is fresh", function()
			local brain = brainWith({
				memory = 100,
				searchTime = 2,
				lineOfSight = function()
					return false
				end,
			})
			brain:hear("a", Vector3.new(0, 0, -10), 0)
			expect(brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -10)) }).state).toBe("Search")
			expect(brain:tick(1, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -10)) }).state).toBe("Search")
			local done = brain:tick(2.2, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -10)) })
			expect(done.state).toBe("Patrol")
			expect(done.reason).toBe("search timeout")
		end)

		it("investigates noises inside hearing range and ignores distant ones", function()
			local brain = brainWith({ hearingRange = 30 })
			expect(brain:hear("loud", Vector3.new(50, 0, 0), 0)).toBe(false)
			expect(brain:hear("loud", Vector3.new(50, 0, 0), 0, 2)).toBe(true)
			local decision = brain:tick(0, body(Vector3.zero), { seen("loud", Vector3.new(50, 0, 0)) })
			expect(decision.state).toBe("Search")
			expect(decision.moveTo).toBe(Vector3.new(50, 0, 0))
		end)

		it("reports fresh sightings once and shares them as alerts that do not spread", function()
			local scout, NpcBrain, NpcCrowd = brainWith({ sightRange = 40 })
			local target = Vector3.new(0, 0, -20)
			scout:tick(0, body(Vector3.zero), { seen("p", target) })
			local first = scout:takeSightings()
			expect(#first).toBe(1)
			expect(first[1].id).toBe("p")
			scout:tick(0.2, body(Vector3.zero), { seen("p", target) })
			expect(#scout:takeSightings()).toBe(0)
			scout:tick(0.4, body(Vector3.zero), { seen("p", Vector3.new(0, 0, -70)) })
			scout:tick(0.6, body(Vector3.zero), { seen("p", target) })
			expect(#scout:takeSightings()).toBe(1)

			local ally = NpcBrain.new({ alertThreat = 0.7 }, Vector3.new(10, 0, 0), { phase = 0 })
			local distant = NpcBrain.new({}, Vector3.new(200, 0, 0), { phase = 0 })
			local grid = NpcCrowd.grid(16)
			grid:insert("scout", Vector3.zero)
			grid:insert("ally", Vector3.new(10, 0, 0))
			grid:insert("distant", Vector3.new(200, 0, 0))
			local brains = { scout = scout, ally = ally, distant = distant }
			expect(NpcCrowd.broadcast(grid, brains, "scout", Vector3.zero, 30, first, 1)).toBe(1)
			expect(ally:threat("p")).toBeCloseTo(0.7, 5)
			expect(distant:remembers("p")).toBe(false)
			expect(NpcCrowd.broadcast(grid, brains, "scout", Vector3.zero, 30, first, 1)).toBe(0)
			local decision = ally:tick(1, body(Vector3.new(10, 0, 0), Vector3.new(0, 0, 1)), { seen("p", target) })
			expect(decision.state).toBe("Search")
			expect(decision.moveTo).toBe(target)
			expect(#ally:takeSightings()).toBe(0)
			expect(ally:alert("p", target, 0.5)).toBe(false)
			expect(ally:alert("q", target, 2, 0 / 0)).toBe(false)
			expect(function()
				grid:nearIds(Vector3.zero, math.huge)
			end).toThrow("radius must be a finite")
			expect(function()
				grid:near(Vector3.zero, 0 / 0)
			end).toThrow("radius must be a finite")
		end)

		it("keeps at most one pending sighting per remembered target when nobody takes them", function()
			local brain = brainWith({ sightRange = 40 })
			local now = 0
			for index = 1, 100 do
				local id = "p" .. index
				brain:tick(now, body(Vector3.zero), { seen(id, Vector3.new(0, 0, -20)) })
				brain:tick(now + 0.2, body(Vector3.zero), { seen(id, Vector3.new(0, 0, -70)) })
				brain:tick(now + 0.4, body(Vector3.zero), { seen(id, Vector3.new(0, 0, -25)) })
				now += 0.6
			end
			local pending = brain:takeSightings()
			expect(#pending).toBe(1)
			expect(pending[1].id).toBe("p100")
			expect(pending[1].position).toBe(Vector3.new(0, 0, -25))
		end)

		it("forgets targets that are no longer candidates", function()
			local brain = brainWith({})
			brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			local decision = brain:tick(0.2, body(Vector3.zero), {})
			expect(decision.target).toBeNil()
			expect(decision.reason).toBe("forgotten")
			expect(brain:threat("a")).toBe(0)
		end)
	end)

	describe("target selection", function()
		it("keeps the current target until a rival clearly outscores it", function()
			local brain = brainWith({ switchRatio = 1.3 })
			brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			local close = brain:tick(0.2, body(Vector3.zero), {
				seen("a", Vector3.new(0, 0, -20)),
				seen("b", Vector3.new(0, 0, -16)),
			})
			expect(close.target).toBe("a")
			brain:addThreat("b", 2)
			local switched = brain:tick(0.4, body(Vector3.zero), {
				seen("a", Vector3.new(0, 0, -20)),
				seen("b", Vector3.new(0, 0, -16)),
			})
			expect(switched.target).toBe("b")
			expect(switched.reason).toBe("switched")
		end)

		it("prefers the closer of two equal threats", function()
			local brain = brainWith({})
			local decision = brain:tick(0, body(Vector3.zero), {
				seen("far", Vector3.new(0, 0, -35)),
				seen("near", Vector3.new(0, 0, -8)),
			})
			expect(decision.target).toBe("near")
		end)

		it("decays threat by half each half-life while the target is unseen", function()
			local visible = true
			local brain = brainWith({
				threatHalfLife = 2,
				memory = 100,
				searchTime = 100,
				lineOfSight = function()
					return visible
				end,
			})
			brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			brain:addThreat("a", 3)
			expect(brain:threat("a")).toBe(4)
			visible = false
			brain:tick(2, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			expect(brain:threat("a")).toBeCloseTo(2, 3)
			brain:tick(4, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -20)) })
			expect(brain:threat("a")).toBeCloseTo(1, 3)
		end)

		it("ignores non-finite or negative threat", function()
			local brain = brainWith({})
			for _, amount in { -1, 0, 0 / 0, math.huge } do
				brain:addThreat("a", amount)
			end
			expect(brain:threat("a")).toBe(0)
		end)
	end)

	describe("behavior", function()
		it("attacks in range only when the cooldown has elapsed", function()
			local brain = brainWith({ attackRange = 5, attackCooldown = 1 })
			local target = { seen("a", Vector3.new(0, 0, -3)) }
			local first = brain:tick(0, body(Vector3.zero), target)
			expect(first.state).toBe("Attack")
			expect(first.attack).toBe(true)
			expect(first.moveTo).toBeNil()
			expect(brain:tick(0.2, body(Vector3.zero), target).attack).toBe(false)
			expect(brain:tick(0.8, body(Vector3.zero), target).attack).toBe(false)
			expect(brain:tick(1.0, body(Vector3.zero), target).attack).toBe(true)
		end)

		it("chases toward the target outside attack range", function()
			local brain = brainWith({ attackRange = 5 })
			local decision = brain:tick(0, body(Vector3.zero), { seen("a", Vector3.new(0, 0, -12)) })
			expect(decision.state).toBe("Chase")
			expect(decision.attack).toBe(false)
			expect(decision.moveTo).toBe(Vector3.new(0, 0, -8.25))
		end)

		it("returns home past the leash, drops aggro and ignores targets until it arrives", function()
			local home = Vector3.zero
			local brain = brainWith({ leashRange = 50, homeRadius = 4 }, home)
			brain:tick(0, body(Vector3.new(0, 0, -40)), { seen("a", Vector3.new(0, 0, -55)) })
			local leashed = brain:tick(0.2, body(Vector3.new(0, 0, -52)), { seen("a", Vector3.new(0, 0, -60)) })
			expect(leashed.state).toBe("Return")
			expect(leashed.moveTo).toBe(home)
			expect(leashed.target).toBeNil()
			expect(leashed.reason).toBe("leash")
			local returning = brain:tick(0.4, body(Vector3.new(0, 0, -30)), { seen("a", Vector3.new(0, 0, -40)) })
			expect(returning.state).toBe("Return")
			expect(returning.target).toBeNil()
			local back = brain:tick(0.6, body(Vector3.new(0, 0, -2)), { seen("a", Vector3.new(0, 0, -20)) })
			expect(back.state).toBe("Chase")
		end)

		it("flees away from the target at low health", function()
			local brain = brainWith({ fleeHealth = 0.25, fleeDistance = 20 })
			local decision = brain:tick(0, body(Vector3.zero, FORWARD, 20), { seen("a", Vector3.new(0, 0, -10)) })
			expect(decision.state).toBe("Flee")
			expect(decision.moveTo).toBe(Vector3.new(0, 0, 20))
		end)

		it("walks its patrol route in order when idle", function()
			local points = { Vector3.new(10, 0, 0), Vector3.new(10, 0, 10) }
			local brain = brainWith({ patrol = points, arriveRadius = 2 })
			expect(brain:tick(0, body(Vector3.zero), {}).moveTo).toBe(points[1])
			expect(brain:tick(0.2, body(Vector3.new(9, 0, 0)), {}).moveTo).toBe(points[2])
			expect(brain:tick(0.4, body(Vector3.new(10, 0, 9)), {}).moveTo).toBe(points[1])
		end)
	end)

	describe("crowd", function()
		it("lets only the slot holders engage one target and circles the rest", function()
			local _, NpcBrain, NpcCrowd = load()
			local slots = NpcCrowd.slots(2)
			local config = { slots = slots, attackRange = 5, waitRadius = 12, engageRange = 15 }
			local brains, decisions = {}, {}
			for index = 1, 3 do
				brains[index] = NpcBrain.new(config, Vector3.zero, { phase = 0 })
			end
			local function tickAll(now, targets)
				for index, brain in brains do
					decisions[index] = brain:tick(now, body(Vector3.new((index - 2) * 3, 0, 0)), targets)
				end
			end
			local player = { seen("p", Vector3.new(0, 0, -4)) }
			tickAll(0, player)
			local attacking, waiting = 0, 0
			for _, decision in decisions do
				if decision.state == "Attack" then
					attacking += 1
				elseif decision.state == "Wait" then
					waiting += 1
					expect((decision.moveTo - Vector3.new(0, 0, -4)).Magnitude).toBeCloseTo(12, 3)
				end
			end
			expect(attacking).toBe(2)
			expect(waiting).toBe(1)
			expect(slots:count("p", 0)).toBe(2)
			brains[1]:release()
			brains[1] = NpcBrain.new({ attackRange = 5 }, Vector3.zero, { phase = 0 })
			tickAll(0.2, player)
			expect(decisions[3].state).toBe("Attack")
		end)

		it("offsets chase goals away from crowded neighbors", function()
			local brain = brainWith({ separationRadius = 4, separationOffset = 3 })
			local me = body(Vector3.zero)
			me.neighbors = { Vector3.new(1, 0, 0) }
			local decision = brain:tick(0, me, { seen("a", Vector3.new(0, 0, -20)) })
			expect(decision.moveTo.X).toBeLessThan(0)
			expect(decision.moveTo.Z).toBe(-16.25)
		end)
	end)

	describe("scheduling", function()
		it("ticks at the configured rate", function()
			local _, NpcBrain = load()
			local brain = NpcBrain.new({ tickRate = 5 }, Vector3.zero, { phase = 0 })
			local count = 0
			for frame = 0, 59 do
				if brain:due(frame / 60) then
					count += 1
				end
			end
			expect(count).toBe(5)
		end)

		it("spreads many NPCs across frames with per-NPC jitter", function()
			local _, NpcBrain = load()
			local brains = {}
			for index = 1, 60 do
				brains[index] = NpcBrain.new({ tickRate = 5 }, Vector3.zero)
			end
			local busiest, total = 0, 0
			for frame = 0, 120 do
				local now = frame / 60
				local due = 0
				for _, brain in brains do
					if brain:due(now) then
						due += 1
					end
				end
				busiest = math.max(busiest, due)
				total += due
			end
			expect(total).toBe(600)
			expect(busiest).toBeLessThanOrEqual(15)
		end)

		it("does not burst to catch up after a long stall", function()
			local _, NpcBrain = load()
			local brain = NpcBrain.new({ tickRate = 5 }, Vector3.zero, { phase = 0 })
			expect(brain:due(0)).toBe(true)
			expect(brain:due(3)).toBe(true)
			expect(brain:due(3 + 1 / 60)).toBe(false)
			expect(brain:due(3.2)).toBe(true)
		end)
	end)

	describe("binding", function()
		local function arena(bindOptions)
			local world = World.new({ project = "roblox" })
			local NpcService = world:require("ServerScriptService.Server.NpcService")
			local NpcBrain = world:require("ServerScriptService.Server.NpcBrain")
			local CombatHitbox = world:require("ServerScriptService.Server.CombatHitbox")
			local new = world.instances.new
			local function rig(name, position, parent)
				local model = new("Model")
				model.Name = name
				local root = new("Part")
				root.Name = "HumanoidRootPart"
				root.Size = Vector3.new(2, 2, 1)
				root.CFrame = CFrame.new(position)
				root.Parent = model
				new("Humanoid").Parent = model
				model.PrimaryPart = root
				model.Parent = parent
				return model
			end
			local template = rig("Guard", Vector3.zero, nil)
			local folder = new("Folder")
			folder.Parent = world.workspace
			local player = rig("Player", Vector3.new(0, 3, -30), world.workspace)
			local service, npc, hitbox = world:call(function()
				local service = NpcService.new({ template = template, parent = folder })
				local hitbox = CombatHitbox.new({
					moves = {
						Attack = {
							damage = 10,
							cooldown = 0.5,
							size = Vector3.new(4, 5, 4),
							offset = CFrame.new(0, 0, -3),
						},
					},
					clock = function()
						return world:now()
					end,
				})
				return service, service:spawn(CFrame.new(0, 3, 0)), hitbox
			end)
			local brain = NpcBrain.new({ attackRange = 4, attackCooldown = 1 }, Vector3.new(0, 3, 0), { phase = 0 })
			local options = {
				combat = hitbox,
				clock = function()
					return world:now()
				end,
				targets = function()
					local humanoid = player:FindFirstChildOfClass("Humanoid")
					if humanoid.Health <= 0 then
						return {}
					end
					return { { id = player, position = player.HumanoidRootPart.Position } }
				end,
			}
			for key, value in bindOptions or {} do
				options[key] = value
			end
			local binding = NpcBrain.bind(brain, npc, options)
			local function run(seconds)
				for _ = 1, math.floor(seconds * 60) do
					world:call(function()
						binding:step()
					end)
					world:step(1)
				end
			end
			return world, service, npc, player, binding, run
		end

		it("chases with NpcService paths and damages through CombatHitbox on the server", function()
			local world, _, npc, player, binding, run = arena()
			run(6)
			local humanoid = player:FindFirstChildOfClass("Humanoid")
			expect(binding.brain:state()).toBe("Attack")
			expect(humanoid.Health).toBeLessThan(100)
			expect((npc.Root.Position - player.HumanoidRootPart.Position).Magnitude).toBeLessThanOrEqual(4)
			expect(npc.Root.CFrame.LookVector:Dot(Vector3.new(0, 0, -1))).toBeGreaterThan(0.99)
			expect(world.pathfinding.computeCount).toBeLessThanOrEqual(4)
			local before = humanoid.Health
			run(0.95)
			expect(before - humanoid.Health).toBeLessThanOrEqual(10)
			expect(#world:uncaughtErrors()).toBe(0)
		end)

		it("moves straight at a visible target inside directRange without path requests", function()
			local world, _, _, player, binding, run = arena({ directRange = 40 })
			run(4)
			expect(binding.brain:state()).toBe("Attack")
			expect(player:FindFirstChildOfClass("Humanoid").Health).toBeLessThan(100)
			expect(world.pathfinding.computeCount).toBe(0)
		end)

		it("hands fresh sightings to the alert option once per acquisition", function()
			local calls = {}
			local world, _, npc, player, _, run = arena({
				alert = function(source, sightings, now)
					table.insert(calls, { source = source, sightings = sightings, now = now })
				end,
			})
			run(2)
			expect(#calls).toBe(1)
			expect(calls[1].source).toBe(npc)
			expect(calls[1].sightings[1].id).toBe(player)
			expect(calls[1].now).toBeLessThanOrEqual(world:now())
		end)

		it("stops deciding once the NPC dies", function()
			local world, _, npc, _, binding, run = arena()
			run(0.5)
			world:call(function()
				npc:takeDamage(1000)
			end)
			run(0.5)
			expect(binding:step(world:now() + 10)).toBeNil()
			expect(binding._destroyed).toBe(true)
			expect(#world:uncaughtErrors()).toBe(0)
		end)
	end)
end)
