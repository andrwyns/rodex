--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local NumberSequence, NumberRange, CFrame, Color3 =
	roblox.NumberSequence, roblox.NumberRange, roblox.CFrame, roblox.Color3

local function setup()
	local world = World.new({ project = "roblox", isClient = true })
	return world, world:require("ReplicatedStorage.Shared.VFXKit")
end

local function impact()
	return {
		name = "Impact",
		tier = "Basic",
		layers = {
			{
				kind = "Light",
				name = "Flash",
				role = "Light",
				at = 0,
				duration = 0.06,
				props = { Brightness = 4, Range = 12, Color = Color3.new(1, 0.9, 0.7) },
			},
			{
				kind = "Emitter",
				name = "Core",
				role = "Core",
				at = 0,
				mode = "Burst",
				count = 1,
				props = { Lifetime = NumberRange.new(0.1), LightEmission = 1 },
			},
			{
				kind = "Emitter",
				name = "Sparks",
				role = "Debris",
				at = 0.02,
				mode = "Burst",
				count = 12,
				props = { Lifetime = NumberRange.new(0.2, 0.35), Drag = 6 },
			},
			{
				kind = "Emitter",
				name = "Dust",
				role = "Contact",
				at = 0.05,
				mode = "Stream",
				duration = 0.15,
				props = { Rate = 60, Lifetime = NumberRange.new(0.3, 0.5) },
			},
			{
				kind = "Beam",
				name = "Streak",
				role = "Motion",
				at = 0,
				duration = 0.1,
				from = CFrame.new(0, 0, 2),
				to = CFrame.new(0, 0, -2),
				props = { Width0 = 0.5, Width1 = 0 },
			},
		},
	}
end

local function problems(VFXKit, recipe)
	local ok, list = VFXKit.validate(recipe)
	return ok, table.concat(list, " | ")
end

describe("VFXKit.validate", function()
	it("accepts a layered impact and measures its length and particle count", function()
		local _, VFXKit = setup()
		local recipe = impact()
		expect((problems(VFXKit, recipe))).toBe(true)
		expect(math.abs(VFXKit.duration(recipe) - 0.7) < 1e-9).toBe(true)
		expect(VFXKit.particleCount(recipe)).toBe(22)
	end)

	it("reports each kind of broken layer", function()
		local _, VFXKit = setup()
		local ok, message = problems(VFXKit, {
			name = "",
			tier = "Mega",
			layers = {
				{
					kind = "Emitter",
					name = "A",
					role = "Core",
					at = 0,
					mode = "Burst",
					count = 0,
					props = { Rate = 10, Lifetime = NumberRange.new(0.2), Transparency = NumberSequence.new(1) },
				},
				{
					kind = "Emitter",
					name = "A",
					role = "Glow",
					at = -1,
					mode = "Stream",
					props = { LightEmission = 2, Size = NumberSequence.new(0) },
				},
				{ kind = "Beam", name = "B", role = "Motion", at = 0, duration = 0, props = {} },
				{ kind = "Decal", name = "C", role = "Contact", at = 0, props = {} },
			},
		})
		expect(ok).toBe(false)
		for _, needle in
			{
				"non-empty string",
				"tier must be",
				"count >= 1",
				"leave Rate at 0",
				"Transparency is 1",
				"unique",
				"eight layer roles",
				"at must be",
				"duration > 0",
				"Rate > 0",
				"between 0 and 1",
				"Size is 0",
				"set Lifetime",
				"both from and to",
				"kind must be",
			}
		do
			expect(string.find(message, needle, 1, true) ~= nil).toBe(true)
		end
	end)

	it("enforces the tier length and the particle budget", function()
		local _, VFXKit = setup()
		local recipe = {
			name = "Smoke",
			tier = "Basic",
			layers = {
				{
					kind = "Emitter",
					name = "Tail",
					role = "Tail",
					at = 0.2,
					mode = "Stream",
					duration = 0.5,
					props = { Rate = 1000, Lifetime = NumberRange.new(1, 2) },
				},
			},
		}
		local _, message = problems(VFXKit, recipe)
		expect(string.find(message, "Basic tier allows", 1, true) ~= nil).toBe(true)
		expect(string.find(message, "budget is 400", 1, true) ~= nil).toBe(true)
		recipe.tier = "BigSkill"
		recipe.maxParticles = 600
		expect((problems(VFXKit, recipe))).toBe(true)
	end)
end)

describe("VFXKit.play", function()
	it("bursts, streams and flashes on schedule, then removes itself", function()
		local world, VFXKit = setup()
		local holder = world.instances.new("Folder", world.game:GetService("Workspace"))
		local handle = world:call(VFXKit.play, impact(), CFrame.new(0, 10, 0), holder)
		local root = handle.root
		local sparks = root.Sparks:FindFirstChildOfClass("ParticleEmitter")
		local dust = root.Dust:FindFirstChildOfClass("ParticleEmitter")
		local light = root.Flash:FindFirstChildOfClass("PointLight")
		expect(sparks.Rate).toBe(0)
		expect(sparks.Enabled).toBe(false)
		expect(root.Streak.Attachment0 ~= nil and root.Streak.Attachment1 ~= nil).toBe(true)
		world:advance(0.03)
		expect(light.Enabled).toBe(true)
		expect(world.instances.stateOf(sparks).emitted).toBe(12)
		world:advance(0.04)
		expect(dust.Enabled).toBe(true)
		world:advance(0.1)
		expect(light.Enabled).toBe(false)
		world:advance(0.1)
		expect(dust.Enabled).toBe(false)
		world:advance(0.6)
		expect(root.Parent).toBe(nil)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("skips lights for reduced flash and stops everything on cancel", function()
		local world, VFXKit = setup()
		local holder = world.instances.new("Folder", world.game:GetService("Workspace"))
		local handle = world:call(VFXKit.play, impact(), CFrame.new(), holder, { reducedFlash = true })
		expect(handle.root:FindFirstChild("Flash")).toBe(nil)
		local sparks = handle.root.Sparks:FindFirstChildOfClass("ParticleEmitter")
		world:call(handle.cancel, handle)
		world:advance(1)
		expect(handle.root.Parent).toBe(nil)
		expect(world.instances.stateOf(sparks).emitted).toBe(nil)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("scales bursts and streams by density and can drop lights for a lower quality tier", function()
		local world, VFXKit = setup()
		local holder = world.instances.new("Folder", world.game:GetService("Workspace"))
		local handle = world:call(VFXKit.play, impact(), CFrame.new(), holder, { density = 0.25, lights = false })
		local root = handle.root
		expect(root:FindFirstChild("Flash")).toBe(nil)
		local sparks = root.Sparks:FindFirstChildOfClass("ParticleEmitter")
		local core = root.Core:FindFirstChildOfClass("ParticleEmitter")
		local dust = root.Dust:FindFirstChildOfClass("ParticleEmitter")
		expect(dust.Rate).toBe(15)
		expect(sparks.Rate).toBe(0)
		world:advance(0.1)
		expect(world.instances.stateOf(sparks).emitted).toBe(3)
		expect(world.instances.stateOf(core).emitted).toBe(1)
		expect(pcall(VFXKit.play, impact(), CFrame.new(), holder, { density = 0 })).toBe(false)
		expect(pcall(VFXKit.play, impact(), CFrame.new(), holder, { density = 1.5 })).toBe(false)
	end)

	it("refuses an invalid recipe", function()
		local world, VFXKit = setup()
		local ok = pcall(function()
			world:call(
				VFXKit.play,
				{ name = "x", tier = "Basic", layers = {} },
				CFrame.new(),
				world.game:GetService("Workspace")
			)
		end)
		expect(ok).toBe(false)
	end)
end)
