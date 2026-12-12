--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local CFrame = roblox.CFrame

local function setup()
	local world = World.new({ project = "roblox", isClient = true })
	return world, world:require("ReplicatedStorage.Shared.VFXSpec")
end

local function portal()
	return {
		class = "Part",
		name = "Portal",
		props = {
			Anchored = true,
			Transparency = 1,
			Size = { v3 = { 1, 1, 1 } },
			CFrame = { cf = { 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 } },
		},
		children = {
			{ class = "Attachment", name = "A", props = { CFrame = { cf = { 0, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 } } } },
			{ class = "Attachment", name = "B", props = { CFrame = { cf = { 0, -2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 } } } },
			{
				class = "ParticleEmitter",
				name = "Rim",
				props = {
					Texture = "asset:portal/rim",
					Rate = 30,
					LightEmission = 1,
					Lifetime = { nr = { 0.5, 0.75 } },
					Size = { ns = { { 0, 0, 0 }, { 1, 4, 0.5 } } },
					Color = { cs = { { 0, 255, 45, 85 }, { 1, 255, 179, 71 } } },
					Orientation = { e = "ParticleOrientation.VelocityPerpendicular" },
				},
			},
			{
				class = "Beam",
				name = "Column",
				props = { Attachment0 = { ref = { 1 } }, Attachment1 = { ref = { 2 } }, Width0 = 2 },
			},
		},
	}
end

describe("VFXSpec.build", function()
	it("decodes values, maps asset slots, places parts and links references", function()
		local world, VFXSpec = setup()
		local holder = world.instances.new("Folder", world.game:GetService("Workspace"))
		local root = VFXSpec.build(portal(), holder, {
			at = CFrame.new(10, 5, 0),
			assets = { ["portal/rim"] = "rbxassetid://1" },
		})
		local rim = root:FindFirstChild("Rim")
		local beam = root:FindFirstChild("Column")
		expect(root.Parent).toBe(holder)
		expect(root.CFrame.Position.X).toBe(10)
		expect(rim.Texture).toBe("rbxassetid://1")
		expect(rim.Rate).toBe(30)
		expect(rim.Lifetime.Max).toBe(0.75)
		expect(#rim.Size.Keypoints).toBe(2)
		expect(rim.Size.Keypoints[2].Envelope).toBe(0.5)
		expect(rim.Orientation.Name).toBe("VelocityPerpendicular")
		expect(beam.Attachment0).toBe(root:FindFirstChild("A"))
		expect(beam.Attachment1).toBe(root:FindFirstChild("B"))
	end)

	it("leaves an unmapped asset slot empty and can build dormant", function()
		local _, VFXSpec = setup()
		local root = VFXSpec.build(portal(), nil, { enabled = false })
		local rim = root:FindFirstChild("Rim")
		expect(rim.Texture).toBe("")
		expect(rim.Enabled).toBe(false)
		expect(root:FindFirstChild("Column").Enabled).toBe(false)
	end)
end)

describe("VFXSpec.capture", function()
	it("round-trips a built spec and drops default values", function()
		local _, VFXSpec = setup()
		local spec = portal()
		spec.children[3].props.Texture = "rbxassetid://1"
		local again = VFXSpec.capture(VFXSpec.build(spec, nil, { at = CFrame.new(3, 0, 0) }))
		local rim = again.children[3]
		expect(rim.props.Rate).toBe(30)
		expect(rim.props.Enabled).toBe(nil)
		expect(rim.props.Size.ns[2][3]).toBe(0.5)
		expect(rim.props.Color.cs[1][3]).toBe(45)
		expect(again.children[4].props.Attachment1.ref[1]).toBe(2)
		expect(again.props.CFrame.cf[1]).toBe(0)
		expect(VFXSpec.assets(again)[1]).toBe("rbxassetid://1")
	end)
end)

describe("VFXSpec.emit", function()
	it("emits the given count, the EmitCount attribute or a tenth of Rate", function()
		local world, VFXSpec = setup()
		local root = VFXSpec.build(portal())
		local rim = root:FindFirstChild("Rim")
		VFXSpec.emit(root)
		expect(world.instances.stateOf(rim).emitted).toBe(3)
		rim:SetAttribute("EmitCount", 5)
		VFXSpec.emit(root)
		expect(world.instances.stateOf(rim).emitted).toBe(8)
		VFXSpec.emit(root, 1)
		expect(world.instances.stateOf(rim).emitted).toBe(9)
	end)
end)
