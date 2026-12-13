--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local MODULE = "StarterPlayer.StarterPlayerScripts.Client.CameraShake"
local CAMERA_PRIORITY = roblox.Enum.RenderPriority.Camera.Value
local MAX_OFFSET = 1
local MAX_ANGLE = 0.05
local DECAY = 0.8
local POSITION_TOLERANCE = 1e-3
local ANGLE_TOLERANCE = 2e-4
local START = CFrame.new(3, 8, -4) * CFrame.Angles(0.2, 1.1, 0)
local OTHER_START = CFrame.new(-20, 4, 15) * CFrame.Angles(-0.1, -2.3, 0)
local STEP = CFrame.Angles(0, math.rad(0.7), 0) * CFrame.new(0.02, 0, -0.08)
local FRAME_TIMES = { 1 / 60, 1 / 30, 1 / 144, 1 / 45 }

local function boot()
	local world = Bench.server(nil, { isClient = true })
	local CameraShake = Bench.module(world, MODULE)
	world.workspace.CurrentCamera.CFrame = START
	return world, CameraShake
end

local function shaker(world, CameraShake, overrides)
	local options = {
		camera = world.workspace.CurrentCamera,
		maxOffset = MAX_OFFSET,
		maxAngle = MAX_ANGLE,
		decayPerSecond = DECAY,
		random = world.env.Random.new(11),
	}
	for key, value in overrides or {} do
		if value == false and key ~= "reducedMotion" then
			options[key] = nil
		else
			options[key] = value
		end
	end
	return world:call(function()
		return CameraShake.new(options)
	end)
end

local function start(world, shake)
	world:call(function()
		shake:start()
	end)
end

local function relativeCamera(world, camera)
	local model = { cframe = camera.CFrame }
	world.game:GetService("RunService"):BindToRenderStep("CameraScriptStandIn", CAMERA_PRIORITY, function()
		camera.CFrame = camera.CFrame * STEP
		model.cframe = model.cframe * STEP
	end)
	return model
end

local function absoluteCamera(world, camera)
	local model = { frame = 0, cframe = camera.CFrame }
	world.game:GetService("RunService"):BindToRenderStep("CameraScriptStandIn", CAMERA_PRIORITY, function()
		model.frame += 1
		local t = model.frame * 0.05
		model.cframe = CFrame.new(math.sin(t) * 12, 6 + math.sin(t * 0.7), math.cos(t) * 12)
			* CFrame.Angles(0, t, 0)
			* CFrame.Angles(-0.3, 0, 0)
		camera.CFrame = model.cframe
	end)
	return model
end

local function staticCamera(camera)
	return { cframe = camera.CFrame }
end

local rendered = setmetatable({}, { __mode = "k" })

local function frame(world, dt, eventsFirst)
	local run = world.game:GetService("RunService")
	local function renderSteps()
		local bound = world.instances.stateOf(run).renderSteps or {}
		for _, binding in world:renderSteps() do
			local current = bound[binding.name]
			if current and current.fn == binding.fn then
				local ok, err = pcall(binding.fn, dt)
				if not ok then
					table.insert(world:uncaughtErrors(), "render step " .. binding.name .. ": " .. tostring(err))
				end
			end
		end
	end
	local function frameEvents()
		world:signalOf(run, "PreRender"):Fire(dt)
		world:signalOf(run, "RenderStepped"):Fire(dt)
	end
	world:advance(dt)
	if eventsFirst then
		frameEvents()
		renderSteps()
	else
		renderSteps()
		frameEvents()
	end
	local shot = {}
	for _, item in world.workspace:GetDescendants() do
		if item:IsA("Camera") then
			shot[item] = item.CFrame
		end
	end
	rendered[world] = shot
	world:signalOf(run, "Stepped"):Fire(world.scheduler.now, dt)
	world:signalOf(run, "Heartbeat"):Fire(dt)
end

local function steps(world, frames, dt)
	for _ = 1, frames do
		frame(world, dt or 1 / 60, false)
	end
end

local function shown(world, camera)
	return rendered[world][camera]
end

local function rotationAngle(cframe)
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local sx, sy, sz = r21 - r12, r02 - r20, r10 - r01
	return math.atan2(math.sqrt(sx * sx + sy * sy + sz * sz) / 2, (r00 + r11 + r22 - 1) / 2)
end

local function offsetOf(base, actual)
	local offset = base:ToObjectSpace(actual)
	return offset.Position.Magnitude, rotationAngle(offset)
end

local function same(base, actual)
	local distance, angle = offsetOf(base, actual)
	return distance <= POSITION_TOLERANCE and angle <= ANGLE_TOLERANCE
end

local function finite(cframe)
	for _, value in { cframe:GetComponents() } do
		if value ~= value or math.abs(value) > 1e6 then
			return false
		end
	end
	return true
end

local function bindingNames(world)
	local names = {}
	for _, binding in world:renderSteps() do
		if binding.name ~= "CameraScriptStandIn" then
			names[binding.name] = binding.priority
		end
	end
	return names
end

local function count(set)
	local total = 0
	for _ in set do
		total += 1
	end
	return total
end

local function capTracker()
	local tracker = { excessDistance = -math.huge, excessAngle = -math.huge, peak = 0 }
	function tracker.check(trauma, base, actual)
		local strength = trauma * trauma
		local distance, angle = offsetOf(base, actual)
		if distance ~= distance or angle ~= angle then
			distance, angle = math.huge, math.huge
		end
		tracker.peak = math.max(tracker.peak, distance)
		tracker.excessDistance = math.max(tracker.excessDistance, distance - strength * MAX_OFFSET)
		tracker.excessAngle = math.max(tracker.excessAngle, angle - strength * MAX_ANGLE)
	end
	return tracker
end

local function shakeThenSettle(world, shake, camera, model, options)
	local caps = capTracker()
	local frames = 0
	local function run(n)
		for _ = 1, n do
			frames += 1
			local before = shake:getTrauma()
			frame(world, FRAME_TIMES[frames % #FRAME_TIMES + 1], options.eventsFirst)
			caps.check(before, model.cframe, shown(world, camera))
			if options.onFrame then
				options.onFrame(frames)
			end
		end
	end
	shake:addTrauma(1)
	run(40)
	shake:addTrauma(0.7)
	run(20)
	shake:addTrauma(0.4)
	local guard = 0
	while shake:getTrauma() > 0 and guard < 1200 do
		run(1)
		guard += 1
	end
	expect(shake:getTrauma()).toBe(0)
	local drifted = 0
	for _ = 1, 30 do
		run(1)
		if not same(model.cframe, shown(world, camera)) then
			drifted += 1
		end
	end
	return drifted, caps
end

describe("T15", function()
	it("[C1] trauma shakes the camera around the camera script's output", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		local model = absoluteCamera(world, camera)
		local shake = shaker(world, CameraShake)
		expect(shake:getTrauma()).toBe(0)
		start(world, shake)
		steps(world, 5)
		expect(same(model.cframe, shown(world, camera))).toBe(true)
		shake:addTrauma(1)
		expect(shake:getTrauma()).toBe(1)
		local maxDistance, maxAngle, distinct = 0, 0, {}
		for _ = 1, 180 do
			shake:addTrauma(1)
			steps(world, 1)
			local distance, angle = offsetOf(model.cframe, shown(world, camera))
			maxDistance = math.max(maxDistance, distance)
			maxAngle = math.max(maxAngle, angle)
			distinct[string.format("%.5f/%.6f", distance, angle)] = true
		end
		expect(maxDistance).toBeGreaterThanOrEqual(0.2 * MAX_OFFSET)
		expect(maxAngle).toBeGreaterThanOrEqual(0.2 * MAX_ANGLE)
		expect(count(distinct)).toBeGreaterThanOrEqual(30)
		steps(world, 1)
		expect(shake:getTrauma() < 1 and shake:getTrauma() > 0).toBe(true)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C2] offsets never exceed trauma squared times maxOffset and maxAngle", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		local model = absoluteCamera(world, camera)
		local shake = shaker(world, CameraShake)
		start(world, shake)
		local caps = capTracker()
		local function measured(frames, sustain)
			for _ = 1, frames do
				if sustain then
					shake:addTrauma(sustain)
				end
				local before = shake:getTrauma()
				steps(world, 1)
				caps.check(before, model.cframe, shown(world, camera))
			end
		end
		measured(240, 1)
		measured(120)
		shake:addTrauma(0.5)
		measured(120)
		expect(caps.excessDistance).toBeLessThanOrEqual(1e-4)
		expect(caps.excessAngle).toBeLessThanOrEqual(1e-5)
	end)

	it("[C3] trauma decays linearly at decayPerSecond whatever the frame rate", function()
		local function decayed(frameTimes)
			local world, CameraShake = boot()
			local shake = shaker(world, CameraShake)
			start(world, shake)
			shake:addTrauma(1)
			for _, dt in frameTimes do
				steps(world, 1, dt)
			end
			return shake:getTrauma(), world, shake
		end
		local function repeated(dt, frames)
			local list = {}
			for index = 1, frames do
				list[index] = dt
			end
			return list
		end
		for _, frameTimes in
			{ repeated(1 / 30, 15), repeated(1 / 60, 30), repeated(1 / 144, 72), { 0.1, 0.05, 0.2, 0.15 } }
		do
			local trauma = decayed(frameTimes)
			expect(math.abs(trauma - (1 - DECAY * 0.5))).toBeLessThan(1e-6)
		end
		local trauma, world, shake = decayed(repeated(1 / 60, 15))
		expect(math.abs(trauma - (1 - DECAY * 0.25))).toBeLessThan(1e-6)
		steps(world, 1, 0.75)
		expect(math.abs(shake:getTrauma() - (1 - DECAY))).toBeLessThan(1e-6)
		steps(world, 1, 10)
		expect(shake:getTrauma()).toBe(0)
		steps(world, 30)
		expect(shake:getTrauma()).toBe(0)
	end)

	it("[C4] reduced motion applies no offset, from the first frame it is on", function()
		local function scenario(useGuiService)
			local world, CameraShake = boot()
			local camera = world.workspace.CurrentCamera
			local gui = world.game:GetService("GuiService")
			gui.ReducedMotionEnabled = false
			local reduced = false
			local model = relativeCamera(world, camera)
			local shake = if useGuiService
				then shaker(world, CameraShake)
				else shaker(world, CameraShake, {
					reducedMotion = function()
						return reduced
					end,
				})
			start(world, shake)
			local shook = 0
			for _ = 1, 20 do
				shake:addTrauma(1)
				steps(world, 1)
				shook = math.max(shook, (offsetOf(model.cframe, shown(world, camera))))
			end
			expect(shook).toBeGreaterThan(0.05)
			if useGuiService then
				gui.ReducedMotionEnabled = true
			else
				reduced = true
			end
			local moved = 0
			for _ = 1, 40 do
				shake:addTrauma(1)
				steps(world, 1)
				if not same(model.cframe, shown(world, camera)) then
					moved += 1
				end
			end
			expect(moved).toBe(0)
		end
		scenario(false)
		scenario(true)

		local function fromStart(useGuiService)
			local world, CameraShake = boot()
			local camera = world.workspace.CurrentCamera
			world.game:GetService("GuiService").ReducedMotionEnabled = useGuiService
			local model = relativeCamera(world, camera)
			local shake = if useGuiService
				then shaker(world, CameraShake)
				else shaker(world, CameraShake, {
					reducedMotion = function()
						return true
					end,
				})
			start(world, shake)
			local moved = 0
			for _ = 1, 60 do
				shake:addTrauma(1)
				steps(world, 1)
				if not same(model.cframe, shown(world, camera)) then
					moved += 1
				end
			end
			expect(moved).toBe(0)
		end
		fromStart(false)
		fromStart(true)
	end)

	for _, case in
		{
			{ label = "static camera", kind = "static", eventsFirst = false },
			{ label = "relative camera script", kind = "relative", eventsFirst = false },
			{
				label = "relative camera script, frame events before render steps",
				kind = "relative",
				eventsFirst = true,
			},
		}
	do
		it("[C5] the shake leaves no drift once trauma is 0 (" .. case.label .. ")", function()
			local world, CameraShake = boot()
			local camera = world.workspace.CurrentCamera
			local model = if case.kind == "static" then staticCamera(camera) else relativeCamera(world, camera)
			local shake = shaker(world, CameraShake)
			start(world, shake)
			local drifted, caps = shakeThenSettle(world, shake, camera, model, { eventsFirst = case.eventsFirst })
			expect(caps.peak).toBeGreaterThan(0.1 * MAX_OFFSET)
			expect(drifted).toBe(0)
			expect(caps.excessDistance).toBeLessThanOrEqual(1e-3)
			expect(caps.excessAngle).toBeLessThanOrEqual(1e-4)
			expect(#world:uncaughtErrors()).toBe(0)
		end)
	end

	for _, kind in { "static", "relative" } do
		it("[C6] a camera change made by another script between frames is kept (" .. kind .. " camera)", function()
			local world, CameraShake = boot()
			local camera = world.workspace.CurrentCamera
			local model = if kind == "static" then staticCamera(camera) else relativeCamera(world, camera)
			local shake = shaker(world, CameraShake)
			start(world, shake)
			local target = CFrame.new(200, 50, -30) * CFrame.Angles(0, 0.4, 0)
			local drifted, caps = shakeThenSettle(world, shake, camera, model, {
				onFrame = function(index)
					if index == 15 or index == 47 then
						camera.CFrame = target
						model.cframe = target
						target = target * CFrame.new(0, 0, 25)
					end
				end,
			})
			expect(caps.peak).toBeGreaterThan(0.1 * MAX_OFFSET)
			expect(drifted).toBe(0)
			expect(caps.excessDistance).toBeLessThanOrEqual(1e-3)
			expect(caps.excessAngle).toBeLessThanOrEqual(1e-4)
		end)
	end

	it("[C7] addTrauma ignores invalid amounts and clamps trauma to 1 without errors", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		local model = absoluteCamera(world, camera)
		local shake = shaker(world, CameraShake)
		local function add(...)
			local args = table.pack(...)
			local ok = pcall(function()
				shake:addTrauma(table.unpack(args, 1, args.n))
			end)
			expect(ok).toBe(true)
			return shake:getTrauma()
		end
		local invalid = { 0 / 0, math.huge, -math.huge, -0.5, 0, "0.5", {}, true, Vector3.new(1, 0, 0) }
		for _, value in invalid do
			expect(add(value)).toBe(0)
		end
		expect(add(nil)).toBe(0)
		expect(add()).toBe(0)
		expect(math.abs(add(0.3) - 0.3)).toBeLessThan(1e-9)
		expect(math.abs(add(0.5) - 0.8)).toBeLessThan(1e-9)
		expect(add(5)).toBe(1)
		for _, value in invalid do
			expect(add(value)).toBe(1)
		end
		start(world, shake)
		local broken = 0
		for _ = 1, 60 do
			add(0 / 0)
			add(-math.huge)
			steps(world, 1)
			if not finite(shown(world, camera)) then
				broken += 1
			end
		end
		expect(broken).toBe(0)
		expect(shake:getTrauma() >= 0 and shake:getTrauma() < 1).toBe(true)
		steps(world, 180)
		expect(same(model.cframe, shown(world, camera))).toBe(true)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] each instance owns at most two render steps and stop or destroy removes them and the offset", function()
		local world, CameraShake = boot()
		local firstCamera = world.workspace.CurrentCamera
		local secondCamera = world.instances.new("Camera")
		secondCamera.CFrame = OTHER_START
		secondCamera.Parent = world.workspace
		local baselineConnections = world:liveConnections()
		local first = shaker(world, CameraShake, { camera = firstCamera })
		expect(count(bindingNames(world))).toBe(0)
		expect(same(START, firstCamera.CFrame)).toBe(true)
		start(world, first)
		local firstNames = bindingNames(world)
		local firstCount = count(firstNames)
		expect(firstCount >= 1 and firstCount <= 2).toBe(true)
		for _, priority in firstNames do
			expect(priority ~= CAMERA_PRIORITY).toBe(true)
		end
		start(world, first)
		expect(count(bindingNames(world))).toBe(firstCount)
		for _ = 1, 60 do
			first:addTrauma(1)
			steps(world, 1)
		end
		expect(count(bindingNames(world))).toBe(firstCount)

		local second = shaker(world, CameraShake, { camera = secondCamera, random = false })
		start(world, second)
		local secondNames = {}
		for name, priority in bindingNames(world) do
			if firstNames[name] == nil then
				secondNames[name] = priority
				expect(priority ~= CAMERA_PRIORITY).toBe(true)
			end
		end
		local secondCount = count(secondNames)
		expect(secondCount >= 1 and secondCount <= 2).toBe(true)
		expect(count(bindingNames(world))).toBe(firstCount + secondCount)

		local function shakeBoth(frames)
			local firstMoved, secondMoved = 0, 0
			for _ = 1, frames do
				pcall(function()
					first:addTrauma(1)
				end)
				second:addTrauma(1)
				steps(world, 1)
				firstMoved = math.max(firstMoved, (offsetOf(START, shown(world, firstCamera))))
				secondMoved = math.max(secondMoved, (offsetOf(OTHER_START, shown(world, secondCamera))))
			end
			return firstMoved, secondMoved
		end
		local firstMoved, secondMoved = shakeBoth(20)
		expect(firstMoved).toBeGreaterThan(0.05)
		expect(secondMoved).toBeGreaterThan(0.05)

		world:call(function()
			first:stop()
		end)
		expect(same(START, firstCamera.CFrame)).toBe(true)
		expect(count(bindingNames(world))).toBe(secondCount)
		firstMoved, secondMoved = shakeBoth(20)
		expect(firstMoved).toBeLessThanOrEqual(POSITION_TOLERANCE)
		expect(secondMoved).toBeGreaterThan(0.05)

		start(world, first)
		expect(count(bindingNames(world))).toBe(firstCount + secondCount)
		firstMoved = shakeBoth(20)
		expect(firstMoved).toBeGreaterThan(0.05)

		world:call(function()
			first:destroy()
		end)
		expect(same(START, firstCamera.CFrame)).toBe(true)
		expect(count(bindingNames(world))).toBe(secondCount)
		firstMoved, secondMoved = shakeBoth(20)
		expect(firstMoved).toBeLessThanOrEqual(POSITION_TOLERANCE)
		expect(secondMoved).toBeGreaterThan(0.05)

		world:call(function()
			second:destroy()
		end)
		expect(same(OTHER_START, secondCamera.CFrame)).toBe(true)
		expect(count(bindingNames(world))).toBe(0)
		expect(world:liveConnections()).toBeLessThanOrEqual(baselineConnections)

		for _, call in
			{
				function()
					first:stop()
				end,
				function()
					first:destroy()
				end,
				function()
					first:getTrauma()
				end,
				function()
					first:start()
				end,
				function()
					first:addTrauma(1)
				end,
			}
		do
			expect((pcall(call))).toBe(true)
		end
		expect(count(bindingNames(world))).toBe(0)
		firstMoved = shakeBoth(10)
		expect(firstMoved).toBeLessThanOrEqual(POSITION_TOLERANCE)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C8] stop and destroy remove the offset under a camera script", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		local model = relativeCamera(world, camera)
		local shake = shaker(world, CameraShake)
		start(world, shake)
		local function shakeFor(frames)
			for _ = 1, frames do
				shake:addTrauma(1)
				steps(world, 1)
			end
		end
		local function follows(frames)
			local moved = 0
			for _ = 1, frames do
				steps(world, 1)
				if not same(model.cframe, shown(world, camera)) then
					moved += 1
				end
			end
			return moved
		end
		shakeFor(20)
		world:call(function()
			shake:stop()
		end)
		expect(same(model.cframe, camera.CFrame)).toBe(true)
		expect(follows(20)).toBe(0)
		start(world, shake)
		shakeFor(20)
		world:call(function()
			shake:destroy()
		end)
		expect(same(model.cframe, camera.CFrame)).toBe(true)
		expect(follows(20)).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[P1] runs 600 frames of varying length without errors or growing work", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		absoluteCamera(world, camera)
		local shake = shaker(world, CameraShake, { random = false })
		start(world, shake)
		shake:addTrauma(0.5)
		steps(world, 1)
		local connections = world:liveConnections()
		local bindings = #world:renderSteps()
		local instances = world.instanceCount
		local broken = 0
		for index = 1, 600 do
			if index % 25 == 1 then
				shake:addTrauma(0.35)
			end
			steps(world, 1, 1 / 240 + ((index * 37) % 100) / 100 * (1 / 20 - 1 / 240))
			if not finite(shown(world, camera)) then
				broken += 1
			end
		end
		expect(broken).toBe(0)
		expect(world:liveConnections()).toBe(connections)
		expect(#world:renderSteps()).toBe(bindings)
		expect(world.instanceCount).toBe(instances)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C9] uses no deprecated globals or APIs at runtime", function()
		local world, CameraShake = boot()
		local camera = world.workspace.CurrentCamera
		relativeCamera(world, camera)
		local shake = shaker(world, CameraShake, { random = false })
		start(world, shake)
		for _ = 1, 60 do
			shake:addTrauma(0.5)
			steps(world, 1)
		end
		world:call(function()
			shake:stop()
			shake:destroy()
		end)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
