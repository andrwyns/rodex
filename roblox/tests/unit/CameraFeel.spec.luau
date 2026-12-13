--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local BASE = CFrame.new(10, 5, 20) * CFrame.Angles(0, 0.4, 0)

local function rig(options)
	local world = World.new({ project = "roblox", isClient = true })
	local CameraFeel = world:require("ReplicatedStorage.Shared.CameraFeel")
	local camera = world.workspace.CurrentCamera
	camera.CFrame = BASE
	camera.FieldOfView = 70
	local gui = world.game:GetService("GuiService")
	gui.ReducedMotionEnabled = false
	local config = options or {}
	config.random = config.random or world.env.Random.new(7)
	local feel = CameraFeel.new(config)
	return world, feel, camera, gui, CameraFeel
end

local function offsetOf(camera)
	local relative = BASE:ToObjectSpace(camera.CFrame)
	local rx, ry, rz = relative:ToEulerAnglesXYZ()
	local position = relative.Position
	return math.max(math.abs(position.X), math.abs(position.Y), math.abs(position.Z)),
		math.max(math.abs(rx), math.abs(ry), math.abs(rz))
end

describe("CameraFeel", function()
	it("binds restore before and apply after the camera priority and unbinds on destroy", function()
		local world, feel, _, _, CameraFeel = rig()
		local steps = world:renderSteps()
		expect(#steps).toBe(2)
		expect(steps[1].priority).toBe(roblox.Enum.RenderPriority.Camera.Value - 1)
		expect(steps[2].priority).toBe(roblox.Enum.RenderPriority.Camera.Value + 1)
		local other = CameraFeel.new({ name = "Other" })
		expect(#world:renderSteps()).toBe(4)
		feel:destroy()
		feel:destroy()
		local remaining = world:renderSteps()
		expect(#remaining).toBe(2)
		expect(remaining[1].name:find("^Other") ~= nil).toBe(true)
		other:destroy()
		expect(#world:renderSteps()).toBe(0)
		expect(function()
			local server = World.new({ project = "roblox" })
			server:require("ReplicatedStorage.Shared.CameraFeel").new()
		end).toThrow("runs on the client")
	end)

	it("decays trauma linearly and independent of frame rate", function()
		local world, feel = rig()
		feel:addTrauma(0.6)
		feel:addTrauma(0.6)
		expect(feel:trauma()).toBe(1)
		world:step(12, 1 / 60)
		expect(feel:trauma()).toBeCloseTo(0.7, 4)
		local slow, slowFeel = rig()
		slowFeel:addTrauma(1)
		slow:step(6, 1 / 30)
		expect(slowFeel:trauma()).toBeCloseTo(feel:trauma(), 4)
		local hitch, hitchFeel = rig()
		hitchFeel:addTrauma(1)
		hitch:step(1, 2)
		expect(hitchFeel:trauma()).toBeCloseTo(0.85, 4)
		expect(function()
			feel:addTrauma(0 / 0)
		end).toThrow("trauma")
	end)

	it("returns the camera exactly to its base after the shake ends without drift", function()
		local world, feel, camera = rig()
		local run = world.game:GetService("RunService")
		local turn = CFrame.Angles(0, 0.01, 0)
		run:BindToRenderStep("FakeCameraScript", roblox.Enum.RenderPriority.Camera.Value, function()
			camera.CFrame = camera.CFrame * turn
		end)
		feel:addTrauma(1)
		feel:kickFov(6)
		local moved = false
		local expected = BASE
		for _ = 1, 90 do
			world:step(1, 1 / 60)
			expected = expected * turn
			if camera.CFrame ~= expected then
				moved = true
			end
		end
		expect(moved).toBe(true)
		expect(feel:trauma()).toBe(0)
		expect(feel:fovOffset()).toBe(0)
		world:step(1, 1 / 60)
		expected = expected * turn
		expect(camera.CFrame == expected).toBe(true)
		expect(camera.FieldOfView).toBe(70)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("caps positional and rotational amplitude separately and scales by trauma squared", function()
		local world, feel, camera = rig({ maxOffset = 0.3, maxAngle = 2 })
		local peakOffset, peakAngle = 0, 0
		for _ = 1, 300 do
			feel:addTrauma(1)
			world:step(1, 1 / 60)
			local offset, angle = offsetOf(camera)
			peakOffset, peakAngle = math.max(peakOffset, offset), math.max(peakAngle, angle)
		end
		expect(peakOffset).toBeLessThanOrEqual(0.3 + 1e-6)
		expect(peakAngle).toBeLessThanOrEqual(math.rad(2) + 1e-6)
		expect(peakOffset).toBeGreaterThan(0.15)
		expect(peakAngle).toBeGreaterThan(math.rad(1))

		local halfWorld, half, halfCamera = rig({ maxOffset = 0.3, maxAngle = 2, decay = 1e-6 })
		half:addTrauma(0.5)
		local halfOffset, halfAngle = 0, 0
		for _ = 1, 300 do
			halfWorld:step(1, 1 / 60)
			local offset, angle = offsetOf(halfCamera)
			halfOffset, halfAngle = math.max(halfOffset, offset), math.max(halfAngle, angle)
		end
		expect(halfOffset).toBeLessThanOrEqual(0.3 * 0.25 + 1e-6)
		expect(halfAngle).toBeLessThanOrEqual(math.rad(2) * 0.25 + 1e-6)
		expect(halfAngle).toBeGreaterThan(math.rad(2) * 0.1)
	end)

	it("kicks the field of view within its cap and springs back without overshoot", function()
		local world, feel, camera = rig({ maxFovKick = 8 })
		feel:kickFov(100)
		expect(feel:fovOffset()).toBe(8)
		world:step(1, 1 / 60)
		expect(camera.FieldOfView > 70 and camera.FieldOfView <= 78).toBe(true)
		local lowest = math.huge
		for _ = 1, 60 do
			world:step(1, 1 / 60)
			lowest = math.min(lowest, camera.FieldOfView)
		end
		expect(lowest).toBeGreaterThanOrEqual(70)
		expect(feel:fovOffset()).toBe(0)
		expect(camera.FieldOfView).toBe(70)
		camera.FieldOfView = 118
		feel:kickFov(8)
		world:step(1, 1 / 60)
		expect(camera.FieldOfView).toBe(120)
		world:step(120, 1 / 60)
		expect(camera.FieldOfView).toBe(118)
	end)

	it("honors reduced motion and zero intensity, including changes mid-shake", function()
		local world, feel, camera, gui = rig()
		gui.ReducedMotionEnabled = true
		feel:addTrauma(1)
		feel:kickFov(5)
		world:step(5, 1 / 60)
		expect(feel:trauma()).toBe(0)
		expect(camera.CFrame == BASE).toBe(true)
		expect(camera.FieldOfView).toBe(70)
		gui.ReducedMotionEnabled = false
		feel:addTrauma(1)
		feel:kickFov(5)
		world:step(3, 1 / 60)
		expect(camera.CFrame ~= BASE).toBe(true)
		gui.ReducedMotionEnabled = true
		world:step(1, 1 / 60)
		expect(camera.CFrame == BASE).toBe(true)
		expect(camera.FieldOfView).toBe(70)
		gui.ReducedMotionEnabled = false
		world:step(3, 1 / 60)
		expect(camera.CFrame == BASE).toBe(true)
		feel:addTrauma(1)
		world:step(1, 1 / 60)
		expect(camera.CFrame ~= BASE).toBe(true)
		feel:setIntensity(0)
		world:step(1, 1 / 60)
		expect(camera.CFrame == BASE).toBe(true)
		feel:addTrauma(1)
		expect(feel:trauma()).toBe(0)
		expect(function()
			feel:setIntensity(2)
		end).toThrow("intensity")
	end)

	it("scales shake with the player's intensity setting", function()
		local world, feel, camera = rig({ decay = 1e-6, intensity = 0.5 })
		local fullWorld, full, fullCamera = rig({ decay = 1e-6 })
		feel:addTrauma(1)
		full:addTrauma(1)
		for _ = 1, 30 do
			world:step(1, 1 / 60)
			fullWorld:step(1, 1 / 60)
			local _, angle = offsetOf(camera)
			local _, fullAngle = offsetOf(fullCamera)
			expect(fullAngle).toBeGreaterThan(0)
			expect(angle).toBeCloseTo(fullAngle * 0.5, 5)
		end
	end)

	it("runs a capped hit-stop through the time-scale hook, also under reduced motion", function()
		local scales = {}
		local world, feel, _, gui = rig({
			maxHitStop = 0.12,
			onTimeScale = function(scale)
				table.insert(scales, scale)
			end,
		})
		gui.ReducedMotionEnabled = true
		feel:hitStop(0.05, 0.1)
		expect(feel:timeScale()).toBe(0.1)
		world:step(2, 0.02)
		expect(feel:timeScale()).toBe(0.1)
		world:step(1, 0.02)
		expect(feel:timeScale()).toBe(1)
		expect(table.concat(scales, ",")).toBe("0.1,1")
		feel:hitStop(0.1)
		world:step(3, 0.02)
		feel:hitStop(0.1, 0.5)
		expect(feel:timeScale()).toBe(0)
		world:step(2, 0.02)
		expect(feel:timeScale()).toBe(0)
		world:step(2, 0.02)
		expect(feel:timeScale()).toBe(1)
		feel:hitStop(5)
		world:step(5, 0.02)
		expect(feel:timeScale()).toBe(0)
		world:step(2, 0.02)
		expect(feel:timeScale()).toBe(1)
		feel:hitStop(0, 0)
		feel:hitStop(0.1, 1)
		expect(feel:timeScale()).toBe(1)
		feel:hitStop(0.1, 0.2)
		feel:destroy()
		expect(feel:timeScale()).toBe(1)
		expect(table.concat(scales, ",")).toBe("0.1,1,0,1,0,1,0.2,1")
	end)

	it("starts a fresh hit-stop chain once the previous stop has ended, even before the next frame", function()
		local now = 0
		local scales = {}
		local world, feel = rig({
			maxHitStop = 0.12,
			clock = function()
				return now
			end,
			onTimeScale = function(scale)
				table.insert(scales, scale)
			end,
		})
		feel:hitStop(0.05, 0)
		world:step(1, 0.02)
		now = 0.06
		feel:hitStop(0.1, 0.5)
		expect(feel:timeScale()).toBe(0.5)
		now = 0.13
		world:step(1, 0.02)
		expect(feel:timeScale()).toBe(0.5)
		now = 0.16
		world:step(1, 0.02)
		expect(feel:timeScale()).toBe(1)
		expect(table.concat(scales, ",")).toBe("0,0.5,1")
	end)

	it("keeps a stiff or heavily damped FOV spring finite and settles it without overshoot", function()
		local cases = {
			{ fovFrequency = 80, fovDamping = 4 },
			{ fovFrequency = 40, fovDamping = 12 },
			{ fovFrequency = 600, fovDamping = 1 },
		}
		for _, case in cases do
			local world, feel, camera = rig(case)
			feel:kickFov(8)
			local lowest, highest = math.huge, -math.huge
			for _ = 1, 600 do
				world:step(1, 1 / 60)
				local fov = camera.FieldOfView
				expect(fov == fov).toBe(true)
				lowest, highest = math.min(lowest, fov), math.max(highest, fov)
			end
			expect(lowest).toBeGreaterThanOrEqual(70)
			expect(highest).toBeLessThanOrEqual(78)
			expect(feel:fovOffset()).toBe(0)
			expect(camera.FieldOfView).toBe(70)
		end
	end)

	it("scales animation tracks from their own speed and restores them", function()
		local world, _, _, _, CameraFeel = rig()
		local function track(speed)
			return {
				Speed = speed,
				AdjustSpeed = function(self, value)
					self.Speed = value
				end,
			}
		end
		local a, b = track(1), track(2)
		local tracks = { a, b }
		local scaler = CameraFeel.trackScaler(function()
			return tracks
		end)
		local feel = CameraFeel.new({ onTimeScale = scaler })
		feel:hitStop(0.05, 0.1)
		expect(a.Speed).toBeCloseTo(0.1, 6)
		expect(b.Speed).toBeCloseTo(0.2, 6)
		feel:hitStop(0.05, 0.05)
		expect(a.Speed).toBeCloseTo(0.05, 6)
		expect(b.Speed).toBeCloseTo(0.1, 6)
		world:step(5, 0.02)
		expect(a.Speed).toBe(1)
		expect(b.Speed).toBe(2)
		expect(feel:timeScale()).toBe(1)
	end)

	it("restores the camera on destroy and leaves a camera another script moved", function()
		local world, feel, camera = rig()
		feel:addTrauma(1)
		feel:kickFov(4)
		world:step(2, 1 / 60)
		expect(camera.CFrame ~= BASE).toBe(true)
		feel:destroy()
		expect(camera.CFrame == BASE).toBe(true)
		expect(camera.FieldOfView).toBe(70)
		feel:addTrauma(1)
		world:step(5, 1 / 60)
		expect(camera.CFrame == BASE).toBe(true)

		local otherWorld, other, otherCamera = rig()
		other:addTrauma(1)
		other:kickFov(4)
		otherWorld:step(1, 1 / 60)
		local cut = CFrame.new(0, 50, 0)
		otherCamera.CFrame = cut
		otherCamera.FieldOfView = 40
		other:destroy()
		expect(otherCamera.CFrame == cut).toBe(true)
		expect(otherCamera.FieldOfView).toBe(40)
		expect(#otherWorld:uncaughtErrors()).toBe(0)
	end)
end)

describe("HitFeedback", function()
	local function load()
		local world = World.new({ project = "roblox", isClient = true })
		return world:require("ReplicatedStorage.Shared.HitFeedback")
	end

	it("points a damage indicator clockwise from screen-up toward the source", function()
		local HitFeedback = load()
		local view = CFrame.new()
		expect(HitFeedback.indicatorAngle(view, Vector3.new(0, 0, -10))).toBeCloseTo(0, 4)
		expect(HitFeedback.indicatorAngle(view, Vector3.new(10, 0, 0))).toBeCloseTo(90, 4)
		expect(HitFeedback.indicatorAngle(view, Vector3.new(-10, 0, 0))).toBeCloseTo(-90, 4)
		expect(math.abs(HitFeedback.indicatorAngle(view, Vector3.new(0, 0, 10)))).toBeCloseTo(180, 4)
		expect(HitFeedback.indicatorAngle(view, Vector3.new(10, 40, -10))).toBeCloseTo(45, 4)
		local turned = CFrame.Angles(0, math.rad(90), 0)
		expect(HitFeedback.indicatorAngle(turned, Vector3.new(-10, 0, 0))).toBeCloseTo(0, 4)
		local pitched = CFrame.new(0, 10, 0) * CFrame.Angles(math.rad(-60), 0, 0)
		expect(HitFeedback.indicatorAngle(pitched, Vector3.new(5, 0, 0))).toBeCloseTo(90, 4)
		local topDown = CFrame.fromMatrix(Vector3.new(0, 50, 0), Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)
		expect(topDown.LookVector:FuzzyEq(-Vector3.yAxis, 1e-6)).toBe(true)
		expect(HitFeedback.indicatorAngle(topDown, Vector3.new(0, 0, -10))).toBeCloseTo(0, 3)
		expect(HitFeedback.indicatorAngle(topDown, Vector3.new(10, 0, 0))).toBeCloseTo(90, 3)
		expect(HitFeedback.indicatorAngle(view, Vector3.new(0, 30, 0))).toBeNil()
		local upward = CFrame.Angles(math.rad(90), 0, 0)
		local nearlyUpward = CFrame.Angles(math.rad(89.9), 0, 0)
		expect(HitFeedback.indicatorAngle(nearlyUpward, Vector3.new(0, 0, -10))).toBeCloseTo(0, 3)
		expect(HitFeedback.indicatorAngle(upward, Vector3.new(0, 0, -10))).toBeCloseTo(0, 3)
		expect(HitFeedback.indicatorAngle(upward, Vector3.new(10, 0, 0))).toBeCloseTo(90, 3)
	end)

	it("pops then fades a hit marker, without the pop under reduced motion", function()
		local HitFeedback = load()
		local scale, transparency = HitFeedback.marker(0, 1)
		expect(scale).toBeCloseTo(1.5, 6)
		expect(transparency).toBe(0)
		scale = HitFeedback.marker(0.2, 1)
		expect(scale).toBeCloseTo(1.125, 6)
		scale, transparency = HitFeedback.marker(0.75, 1)
		expect(scale).toBe(1)
		expect(transparency).toBeCloseTo(0.5, 6)
		scale, transparency = HitFeedback.marker(0, 1, true)
		expect(scale).toBe(1)
		expect(transparency).toBe(0)
		for _, case in { { 1, 1 }, { -0.1, 1 }, { 0 / 0, 1 }, { 0.1, 0 } } do
			scale, transparency = HitFeedback.marker(case[1], case[2])
			expect(scale).toBe(1)
			expect(transparency).toBe(1)
		end
	end)

	it("maps confirmed damage to bounded trauma", function()
		local HitFeedback = load()
		expect(HitFeedback.trauma(25, 100)).toBeCloseTo(0.5, 6)
		expect(HitFeedback.trauma(80, 100)).toBe(1)
		expect(HitFeedback.trauma(10, 100, 4)).toBeCloseTo(0.4, 6)
		expect(HitFeedback.trauma(0 / 0, 100)).toBe(0)
		expect(HitFeedback.trauma(-5, 100)).toBe(0)
		expect(HitFeedback.trauma(10, 0)).toBe(0)
		expect(HitFeedback.trauma(10, math.huge)).toBe(0)
		expect(function()
			HitFeedback.trauma(10, 100, 0)
		end).toThrow("gain")
	end)
end)
