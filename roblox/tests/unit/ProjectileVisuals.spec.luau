--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local BULLET = { speed = 100, maxDistance = 300, step = 1 / 60 }

local function box(world, name, position, size)
	local part = world.instances.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CFrame = CFrame.new(position)
	part.Parent = world.workspace
	return part
end

local function wallAt(world, x)
	return box(world, "Wall", Vector3.new(x + 0.5, 10, 0), Vector3.new(1, 40, 40))
end

local function setup(spawnAt)
	local world = World.new({ project = "roblox", isClient = true })
	world.spawnPosition = spawnAt or Vector3.new(0, -50, 30)
	local Visuals = world:require("StarterPlayer.StarterPlayerScripts.Client.ProjectileVisuals")
	local Projectile = world:require("ReplicatedStorage.Shared.Projectile")
	local QualityGovernor = world:require("ReplicatedStorage.Shared.QualityGovernor")
	local shooter = world.players.add({ Name = "Shooter", character = true })
	return world, Visuals, Projectile, QualityGovernor, shooter
end

local function shot(world, shooter, options)
	options = options or {}
	return {
		shooter = shooter,
		config = options.config or BULLET,
		origin = options.origin or Vector3.new(0, 10, 0),
		direction = options.direction or Vector3.new(1, 0, 0),
		startTime = options.startTime or world:now(),
		isLocal = options.isLocal,
	}
end

local function near(a, b, tolerance)
	return (a - b).Magnitude <= (tolerance or 1e-3)
end

local function frontOf(part)
	return part.CFrame.Position + part.CFrame.LookVector * (part.Size.Z / 2)
end

local function renderConnections(world)
	return world:liveConnections(function(signal)
		return signal._name == "RunService.PreRender"
	end)
end

describe("ProjectileVisuals", function()
	it("draws the same arc and impact as the server simulation at a different frame rate", function()
		local world, Visuals, Projectile, _, shooter = setup(Vector3.new(0, 10, 0))
		wallAt(world, 60)
		local config = { speed = 100, maxDistance = 300, step = 1 / 60, gravity = Vector3.new(0, -20, 0) }
		local impacts = {}
		local visuals = Visuals.new({
			onImpact = function(part, position, normal, confirmed)
				table.insert(impacts, { part = part, position = position, normal = normal, confirmed = confirmed })
			end,
		})
		visuals:start()
		local startTime = world:now()
		local params = world.env.RaycastParams.new()
		params.ExcludeInstances = { shooter.Character, visuals.container }
		local server = world:call(function()
			return Projectile.new({
				config = config,
				origin = Vector3.new(0, 10, 0),
				direction = Vector3.new(1, 0, 0),
				params = params,
				onHit = function()
					return "stop"
				end,
			})
		end)
		local visual = visuals:spawn(shot(world, shooter, { config = config, startTime = startTime, isLocal = true }))
		expect(visual ~= nil).toBe(true)
		local part = visual.part
		expect(part.Parent).toBe(visuals.container)
		expect(part.Anchored).toBe(true)
		expect(part.CanCollide).toBe(false)
		expect(part.CanQuery).toBe(false)
		local frames = 0
		while visual.projectile.alive and frames < 60 do
			world:step(1, 0.035)
			frames += 1
			if visual.projectile.alive then
				local expected = world:call(function()
					return server:at(world:now() - startTime)
				end)
				expect(near(visual.projectile.position, expected, 1e-4)).toBe(true)
				expect(near(frontOf(part), expected, 1e-3)).toBe(true)
			end
		end
		world:call(function()
			server:advanceTo(world:now() - startTime)
		end)
		expect(server.ended).toBe("hit")
		expect(visual.projectile.ended).toBe("hit")
		expect(near(visual.projectile.position, server.position, 0.01)).toBe(true)
		expect(server.position.X).toBeCloseTo(60, 3)
		expect(visuals:stats().live).toBe(0)
		expect(visuals:stats().tracers.active).toBe(0)
		expect(part.Parent ~= visuals.container).toBe(true)
		expect(#impacts).toBe(1)
		expect(impacts[1].confirmed).toBe(false)
		expect(near(impacts[1].part.Position, server.position, 0.01)).toBe(true)
		expect(impacts[1].part.Parent).toBe(visuals.container)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("fast-forwards late replicated shots by the fire time and shows only recent impacts", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 50)
		local visuals = Visuals.new({ impactLifetime = 0.3 })
		local now = world:now()
		local midFlight = visuals:spawn(shot(world, shooter, {
			direction = Vector3.new(0, 0, -1),
			startTime = now - 0.25,
		}))
		expect(midFlight ~= nil).toBe(true)
		expect(midFlight.projectile.time).toBeCloseTo(0.25, 4)
		expect(near(midFlight.projectile.position, Vector3.new(0, 10, -25))).toBe(true)
		expect(near(frontOf(midFlight.part), Vector3.new(0, 10, -25))).toBe(true)
		local landed = visuals:spawn(shot(world, shooter, { startTime = now - 0.6 }))
		expect(landed).toBeNil()
		local stale = visuals:spawn(shot(world, shooter, { startTime = now - 2, origin = Vector3.new(0, 12, 0) }))
		expect(stale).toBeNil()
		expect(visuals:stats().pending).toBe(1)
		expect(visuals:stats().tracers.active).toBe(1)
		world:step(1)
		visuals:update()
		expect(midFlight.projectile.time).toBeCloseTo(0.25 + 1 / 60, 3)
		local children = visuals.container:GetChildren()
		local impact
		for _, child in children do
			if child ~= midFlight.part then
				impact = child
			end
		end
		expect(#children).toBe(2)
		expect(near(impact.Position, Vector3.new(50, 10, 0), 1e-3)).toBe(true)
		expect(visuals:stats().impacts).toBe(1)
	end)

	it("reuses pooled parts over many shots, moves them in one bulk call per frame and leaks nothing", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 20)
		local visuals = Visuals.new({ maxVisuals = 8, maxImpacts = 4, impactLifetime = 0.1, prewarm = 2 })
		local before = world.instanceCount
		visuals:start()
		local baseline = world.perf.bulkMoves
		local used = {}
		local distinct = 0
		local framesWithTracers = 0
		for _ = 1, 300 do
			local visual = visuals:spawn(shot(world, shooter, { config = { speed = 200, maxDistance = 300 } }))
			expect(visual ~= nil).toBe(true)
			if not used[visual.part] then
				used[visual.part] = true
				distinct += 1
			end
			world:step(1)
			if visuals:stats().live > 0 then
				framesWithTracers += 1
			end
		end
		expect(renderConnections(world)).toBe(1)
		expect(world.perf.bulkMoves - baseline).toBe(framesWithTracers)
		expect(distinct <= 8).toBe(true)
		expect(visuals:stats().culled).toBe(0)
		world:step(60)
		local stats = visuals:stats()
		expect(stats.live).toBe(0)
		expect(stats.impacts).toBe(0)
		expect(stats.pending).toBe(0)
		expect(stats.tracers.active).toBe(0)
		expect(stats.impactPool.active).toBe(0)
		expect(stats.tracers.idle <= 8).toBe(true)
		expect(stats.impactPool.idle <= 4).toBe(true)
		expect(#visuals.container:GetChildren()).toBe(0)
		expect(world.instanceCount - before <= 8 + 4).toBe(true)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("caps live tracers and impacts per frame, carrying confirmed impacts to the next frame", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 10)
		local visuals = Visuals.new({ maxVisuals = 4, maxImpacts = 16, impactsPerFrame = 3 })
		local accepted = 0
		for index = 1, 6 do
			if
				visuals:spawn(shot(world, shooter, {
					direction = Vector3.new(0, 0, -1),
					origin = Vector3.new(index, 10, 0),
				}))
			then
				accepted += 1
			end
		end
		expect(accepted).toBe(4)
		expect(visuals:spawn(shot(world, shooter, { direction = Vector3.new(0, 0, -1), isLocal = true }))).toBeNil()
		expect(visuals:stats().culled).toBe(3)
		visuals = Visuals.new({ maxVisuals = 4, maxImpacts = 16, impactsPerFrame = 3 })
		local now = world:now()
		for index = 1, 10 do
			visuals:spawn(shot(world, shooter, { origin = Vector3.new(0, index, 0), startTime = now - 0.15 }))
		end
		expect(visuals:stats().pending).toBe(10)
		visuals:update()
		expect(visuals:stats().impacts).toBe(3)
		expect(visuals:stats().droppedImpacts).toBe(7)
		expect(visuals:stats().pending).toBe(0)
		local confirmed = 0
		visuals = Visuals.new({
			maxImpacts = 16,
			impactsPerFrame = 3,
			onImpact = function(_, _, _, isConfirmed)
				if isConfirmed then
					confirmed += 1
				end
			end,
		})
		for index = 1, 5 do
			visuals:confirm(shooter, now + index, Vector3.new(index, 0, 0))
		end
		visuals:update()
		expect(confirmed).toBe(3)
		visuals:update()
		expect(confirmed).toBe(5)
		expect(visuals:stats().droppedImpacts).toBe(0)
	end)

	it("never shows a predicted impact twice or strands its part when onImpact throws", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 10)
		local calls = 0
		local visuals = Visuals.new({
			maxImpacts = 8,
			impactLifetime = 0.2,
			onImpact = function()
				calls += 1
				if calls == 1 then
					error("effect failed")
				end
			end,
		})
		local now = world:now()
		for index = 1, 2 do
			visuals:spawn(shot(world, shooter, { origin = Vector3.new(0, index, 0), startTime = now - 0.15 }))
		end
		expect(visuals:stats().pending).toBe(2)
		expect(pcall(function()
			visuals:update()
		end)).toBe(false)
		visuals:update()
		expect(calls <= 2).toBe(true)
		world:step(30)
		visuals:update()
		local stats = visuals:stats()
		expect(stats.impacts).toBe(0)
		expect(stats.impactPool.active).toBe(0)
		expect(#visuals.container:GetChildren()).toBe(0)
	end)

	it("scales replicated density and impact budget with the quality tier, keeping local shots", function()
		local world, Visuals, _, QualityGovernor, shooter = setup()
		local governor = world:call(function()
			return QualityGovernor.new({ tiers = 3, targetFrameTime = 1 / 60 })
		end)
		expect(function()
			Visuals.new({ governor = governor })
		end).toThrow("density")
		local visuals =
			Visuals.new({ maxVisuals = 8, impactsPerFrame = 4, governor = governor, density = { 0.25, 0.5, 1 } })
		governor:setTier(1)
		expect(visuals:density()).toBe(0.25)
		local function fire(isLocal, count)
			local accepted = 0
			for index = 1, count do
				local options =
					{ direction = Vector3.new(0, 0, -1), origin = Vector3.new(index, 10, 0), isLocal = isLocal }
				if visuals:spawn(shot(world, shooter, options)) then
					accepted += 1
				end
			end
			return accepted
		end
		expect(fire(false, 5)).toBe(2)
		expect(fire(true, 3)).toBe(3)
		expect(visuals:stats().live).toBe(5)
		governor:setTier(3)
		expect(fire(false, 5)).toBe(3)
		expect(visuals:stats().live).toBe(8)
		local wall =
			Visuals.new({ maxImpacts = 16, impactsPerFrame = 4, governor = governor, density = { 0.25, 0.5, 1 } })
		governor:setTier(1)
		for index = 1, 4 do
			wall:confirm(shooter, index, Vector3.new(index, 0, 0))
		end
		wall:update()
		expect(wall:stats().impacts).toBe(1)
		governor:setTier(3)
		wall:update()
		expect(wall:stats().impacts).toBe(4)
	end)

	it("ends a tracer at the server-confirmed point and replaces cosmetic predicted impacts", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 80)
		local seen = {}
		local visuals = Visuals.new({
			onImpact = function(part, position, _, confirmed)
				table.insert(seen, { part = part, position = position, confirmed = confirmed })
			end,
		})
		visuals:start()
		local startTime = world:now()
		local visual = visuals:spawn(shot(world, shooter, { startTime = startTime }))
		world:step(10)
		expect(visual.projectile.position.X > 12).toBe(true)
		expect(visuals:confirm(shooter, startTime, Vector3.new(12, 10, 0), Vector3.new(-1, 0, 0))).toBe(true)
		expect(visuals:stats().live).toBe(0)
		expect(visuals:stats().tracers.active).toBe(0)
		expect(visual.part.Parent ~= visuals.container).toBe(true)
		world:step(1)
		expect(#seen).toBe(1)
		expect(seen[1].confirmed).toBe(true)
		expect(near(seen[1].part.Position, Vector3.new(12, 10, 0))).toBe(true)
		world:step(120)
		expect(#seen).toBe(1)
		expect(visuals:stats().impacts).toBe(0)

		local wall = box(world, "Near", Vector3.new(10.5, 10, 0), Vector3.new(1, 40, 40))
		local fired = world:now()
		local predicted = visuals:spawn(shot(world, shooter, { startTime = fired, isLocal = true }))
		world:step(8)
		expect(predicted.projectile.ended).toBe("hit")
		expect(#seen).toBe(2)
		expect(seen[2].confirmed).toBe(false)
		local cosmetic = seen[2].part
		expect(cosmetic.Parent).toBe(visuals.container)
		expect(visuals:confirm(shooter, fired + 0.1, Vector3.new(9, 10, 0))).toBe(true)
		expect(cosmetic.Parent ~= visuals.container).toBe(true)
		world:step(1)
		expect(#seen).toBe(3)
		expect(seen[3].confirmed).toBe(true)
		expect(visuals:stats().impacts).toBe(1)
		expect(near(seen[3].part.Position, Vector3.new(9, 10, 0))).toBe(true)
		wall:Destroy()

		world:step(60)
		local pierced = visuals:spawn(shot(world, shooter, { startTime = world:now() }))
		world:step(5)
		local other = world.players.add({ Name = "Other", character = true })
		expect(visuals:confirm(other, pierced.startTime, Vector3.new(4, 10, 0))).toBe(false)
		expect(visuals:confirm(shooter, pierced.startTime + 1, Vector3.new(4, 10, 0))).toBe(false)
		expect(visuals:confirm(shooter, pierced.startTime, Vector3.new(4, 10, 0), nil, false)).toBe(true)
		expect(pierced.projectile.alive).toBe(true)
		expect(visuals:stats().live).toBe(1)
		world:step(1)
		expect(pierced.part.Parent).toBe(visuals.container)
		expect(visuals:stats().impacts).toBe(3)
	end)

	it("releases every part, the container and the frame connection on destroy", function()
		local world, Visuals, _, _, shooter = setup()
		wallAt(world, 5)
		local connectionsBefore = renderConnections(world)
		local visuals = Visuals.new({ prewarm = 3 })
		visuals:start()
		visuals:start()
		expect(renderConnections(world)).toBe(connectionsBefore + 1)
		local flying = visuals:spawn(shot(world, shooter, { direction = Vector3.new(0, 0, -1) }))
		visuals:spawn(shot(world, shooter))
		world:step(5)
		expect(visuals:stats().impacts).toBe(1)
		local parts = { flying.part }
		for _, child in visuals.container:GetChildren() do
			table.insert(parts, child)
		end
		local container = visuals.container
		visuals:destroy()
		visuals:destroy()
		expect(renderConnections(world)).toBe(connectionsBefore)
		expect(world.instances.isDestroyed(container)).toBe(true)
		for _, part in parts do
			expect(world.instances.isDestroyed(part)).toBe(true)
		end
		expect(flying.projectile.alive).toBe(false)
		expect(visuals:spawn(shot(world, shooter))).toBeNil()
		expect(visuals:confirm(shooter, 0, Vector3.zero)).toBe(false)
		visuals:update()
		world:step(10)
		expect(visuals:stats().live).toBe(0)
		expect(visuals:stats().tracers.active).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
