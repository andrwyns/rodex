--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector3 = roblox.Vector3

local function modules()
	local world = World.new({ project = "roblox" })
	return world, world:require("ReplicatedStorage.Shared.R6Rig"), world:require("ReplicatedStorage.Shared.R6Clip")
end

local function near(a, b)
	return (a - b).Magnitude < 1e-3
end

local function posed(R6Rig, part, angles, offset)
	local transform = R6Rig.transform(part, angles, offset)
	return R6Rig.partFrame(part, transform), transform
end

local function problems(R6Clip, spec)
	local ok, list = R6Clip.validate(spec)
	return ok, table.concat(list, " | ")
end

describe("R6Rig", function()
	it("turns each limb the way its field name says, on both sides", function()
		local _, R6Rig = modules()
		local cases = {
			{ "Right Arm", { forward = 90 }, Vector3.new(0, 0, -1) },
			{ "Left Arm", { forward = 90 }, Vector3.new(0, 0, -1) },
			{ "Right Arm", { out = 90 }, Vector3.new(1, 0, 0) },
			{ "Left Arm", { out = 90 }, Vector3.new(-1, 0, 0) },
			{ "Right Arm", { forward = 90, out = 30 }, Vector3.new(0.5, 0, -0.8660254) },
			{ "Right Leg", { forward = 45 }, Vector3.new(0, -0.7071068, -0.7071068) },
			{ "Left Leg", { out = 30 }, Vector3.new(-0.5, -0.8660254, 0) },
		}
		for _, case in cases do
			local frame = posed(R6Rig, case[1], case[2])
			expect(near(-frame.UpVector, case[3])).toBe(true)
		end
		expect(near(posed(R6Rig, "Right Arm", { twist = 90 }).LookVector, Vector3.new(1, 0, 0))).toBe(true)
		expect(near(posed(R6Rig, "Left Arm", { twist = 90 }).LookVector, Vector3.new(-1, 0, 0))).toBe(true)
	end)

	it("turns the torso and head toward the character's left for positive yaw and tilt", function()
		local _, R6Rig = modules()
		expect(near(posed(R6Rig, "Head", { yaw = 30 }).LookVector, Vector3.new(-0.5, 0, -0.8660254))).toBe(true)
		expect(near(posed(R6Rig, "Head", { forward = 30 }).LookVector, Vector3.new(0, -0.5, -0.8660254))).toBe(true)
		expect(near(posed(R6Rig, "Torso", { tilt = 30 }).UpVector, Vector3.new(-0.5, 0.8660254, 0))).toBe(true)
		expect(near(posed(R6Rig, "Torso", { forward = 30 }).UpVector, Vector3.new(0, 0.8660254, -0.5))).toBe(true)
		local frame = posed(R6Rig, "Torso", {}, Vector3.new(0, -0.4, 0))
		expect(near(frame.Position, Vector3.new(0, -0.4, 0))).toBe(true)
	end)

	it("keeps every limb in its socket and leaves rest as identity", function()
		local _, R6Rig = modules()
		for _, part in R6Rig.limbs do
			local joint = R6Rig.joints[part]
			local frame = posed(R6Rig, part, { forward = 73, out = -21, twist = 48 })
			expect(near((frame * joint.c1).Position, joint.c0.Position)).toBe(true)
			local _, rest = posed(R6Rig, part, {})
			expect(near(rest.Position, Vector3.zero) and near(rest.LookVector, Vector3.new(0, 0, -1))).toBe(true)
		end
	end)
end)

describe("R6Clip.validate", function()
	it("accepts a small clip and reports every class of mistake", function()
		local _, _, R6Clip = modules()
		local ok = problems(R6Clip, {
			name = "Jab",
			priority = "Action",
			looped = false,
			keys = {
				{ time = 0, poses = { ["Right Arm"] = { forward = 30 }, Torso = { yaw = 10 } } },
				{ time = 0.1, easing = "CubicV2", direction = "Out", poses = { ["Right Arm"] = { forward = 90 } } },
			},
		})
		expect(ok).toBe(true)
		local bad, message = problems(R6Clip, {
			name = "",
			priority = "High",
			looped = true,
			keys = {
				{ time = 0.1, easing = "Cubic", poses = { ["Right Arm"] = { forward = 0 } } },
				{
					time = 0.2,
					poses = {
						["Right Arm"] = { forward = 179, offset = Vector3.new(0.3, 0, 0) },
						HumanoidRootPart = {},
						["Left Arm"] = { yaw = 10 },
						Head = { twist = 5 },
					},
				},
				{ time = 0.2, poses = { ["Right Arm"] = { forward = 10 } } },
			},
		})
		expect(bad).toBe(false)
		for _, needle in
			{
				"non-empty string",
				"priority must be",
				"first key must be at time 0",
				"use CubicV2",
				"gap at the socket",
				"interpolate the short way",
				"HumanoidRootPart carries no joint",
				"tilt and yaw belong to Torso",
				"out and twist belong to limbs",
				"keyed on the first key",
				"increase strictly",
				"loop hitches",
			}
		do
			expect(string.find(message, needle, 1, true) ~= nil).toBe(true)
		end
	end)

	it("allows bounded limb offsets only when the clip declares them", function()
		local _, _, R6Clip = modules()
		local function spec(intended, size)
			return {
				name = "Stand",
				priority = "Action",
				looped = false,
				intendedOffsets = intended,
				keys = {
					{ time = 0, poses = { ["Right Arm"] = {} } },
					{ time = 0.2, poses = { ["Right Arm"] = { offset = Vector3.new(0, 0, -size) } } },
				},
			}
		end
		expect((problems(R6Clip, spec(true, 0.6)))).toBe(true)
		expect((problems(R6Clip, spec(false, 0.6)))).toBe(false)
		expect((problems(R6Clip, spec(true, 1.4)))).toBe(true)
		expect((problems(R6Clip, spec(true, 1.6)))).toBe(false)
	end)

	it("allows tucked limb offsets that keep the socket covered and rejects ones that open a gap", function()
		local _, R6Rig, R6Clip = modules()
		local function gap(part, angles, offset)
			return R6Rig.socketGap(part, R6Rig.transform(part, angles, offset))
		end
		for _, part in R6Rig.parts do
			if part ~= "Torso" then
				expect(gap(part, { forward = 70, twist = 40 }) < 1e-4).toBe(true)
			end
		end
		expect(gap("Right Leg", {}, Vector3.new(0, 0.5, 0)) < 1e-4).toBe(true)
		expect(math.abs(gap("Right Leg", {}, Vector3.new(0, -0.5, 0)) - 0.5) < 1e-4).toBe(true)
		expect(gap("Left Arm", {}, Vector3.new(0.4, 0, 0)) < 1e-4).toBe(true)
		expect(math.abs(gap("Left Arm", {}, Vector3.new(-0.4, 0, 0)) - 0.4) < 1e-4).toBe(true)
		local function clip(offset)
			return {
				name = "Crouch",
				priority = "Action",
				looped = false,
				keys = {
					{ time = 0, poses = { ["Right Leg"] = {}, ["Left Arm"] = {} } },
					{
						time = 0.3,
						poses = {
							["Right Leg"] = { forward = 10, offset = offset },
							["Left Arm"] = { forward = 80, out = -40, offset = Vector3.new(0.4, 0, 0) },
						},
					},
				},
			}
		end
		local function slid(part, angles, slide)
			local transform = R6Rig.transform(part, angles, nil, slide)
			return R6Rig.socketGap(part, transform), R6Rig.partFrame(part, transform)
		end
		for _, angles in { {}, { forward = 70, out = 20, twist = 35 }, { forward = -40, out = -15 } } do
			for _, part in R6Rig.limbs do
				expect(slid(part, angles, 0.8) < 1e-4).toBe(true)
			end
			expect(slid("Right Arm", angles, -0.4) < 1e-4).toBe(true)
			expect(math.abs(slid("Right Leg", angles, -0.3) - 0.3) < 1e-4).toBe(true)
			expect(slid("Head", { forward = angles.forward }, 0.3) < 1e-4).toBe(true)
		end
		local _, raised = slid("Left Leg", {}, 0.5)
		local _, rest = slid("Left Leg", {}, 0)
		expect(near(raised.Position - rest.Position, Vector3.new(0, 0.5, 0))).toBe(true)
		local _, kneeUp = slid("Right Leg", { forward = 90 }, 0.5)
		local _, kneeRest = slid("Right Leg", { forward = 90 }, 0)
		expect(near(kneeUp.Position - kneeRest.Position, Vector3.new(0, 0, 0.5))).toBe(true)
		local _, tucked = problems(R6Clip, clip(Vector3.new(0, 0.6, 0)))
		expect(tucked).toBe("")
		local ok, gapped = problems(R6Clip, clip(Vector3.new(0, -0.6, 0)))
		expect(ok).toBe(false)
		expect(string.find(gapped, "Right Leg: offset opens a 0.5", 1, true) ~= nil).toBe(true)
		local bent = clip(nil)
		bent.keys[2].poses["Right Leg"] = { forward = 75, slide = 0.9 }
		expect(select(2, problems(R6Clip, bent))).toBe("")
		bent.keys[2].poses["Right Leg"] = { forward = 75, slide = -0.4 }
		expect(string.find(select(2, problems(R6Clip, bent)), "gap at the socket", 1, true) ~= nil).toBe(true)
		bent.keys[2].poses["Right Leg"] = { forward = 75, slide = 3 }
		expect(string.find(select(2, problems(R6Clip, bent)), "slide must be", 1, true) ~= nil).toBe(true)
		bent.keys[2].poses.Torso = { slide = 0.2 }
		bent.keys[1].poses.Torso = {}
		expect(string.find(select(2, problems(R6Clip, bent)), "slide belongs to the head and limbs", 1, true) ~= nil).toBe(
			true
		)
	end)
end)

describe("R6Clip reference poses", function()
	local V = Vector3.new
	local poses = {
		SwordCrouch = {
			Torso = { offset = V(0, -0.75, 0), forward = 10, yaw = 14 },
			Head = { yaw = -16, forward = 8 },
			["Right Leg"] = { forward = 8, out = 6, slide = 0.85 },
			["Left Leg"] = { forward = 40, out = 8, slide = 0.95 },
			["Right Arm"] = { forward = 22, out = 10, twist = -25, slide = 0.15 },
			["Left Arm"] = { forward = 14, out = 24 },
		},
		KneeGuard = {
			Torso = { offset = V(0, -0.3, 0), forward = 12, yaw = -22, tilt = 5 },
			Head = { yaw = 24, forward = -4 },
			["Left Leg"] = { forward = -6, out = 8, slide = 0.51 },
			["Right Leg"] = { forward = 80, out = -8, slide = 0.7 },
			["Right Arm"] = { forward = 80, out = -40, twist = 20, slide = 0.45 },
			["Left Arm"] = { forward = 45, out = 18, twist = -10, slide = 0.2 },
		},
		Sit = {
			Torso = { offset = V(0, -1, 0), forward = -4 },
			Head = { yaw = 10, forward = 4 },
			["Right Leg"] = { forward = 90, slide = 0.6 },
			["Left Leg"] = { forward = 78, out = 6, slide = 0.5 },
			["Right Arm"] = { forward = 35, out = -6, slide = 0.2 },
			["Left Arm"] = { forward = 30, out = 4, slide = 0.2 },
		},
	}

	it("validates tucked reference poses blended from rest", function()
		local _, R6Rig, R6Clip = modules()
		for name, pose in poses do
			local rest = {}
			for _, part in R6Rig.parts do
				rest[part] = {}
			end
			local _, list = problems(R6Clip, {
				name = name,
				priority = "Action",
				looped = false,
				keys = { { time = 0, poses = rest }, { time = 0.4, poses = pose } },
			})
			expect(list).toBe("")
		end
	end)

	it("reports a blend that opens a gap between two covered keys", function()
		local _, R6Rig, R6Clip = modules()
		local start = {}
		local finish = { forward = 120, slide = 1.5 }
		expect(R6Rig.socketGap("Right Arm", R6Clip.transform("Right Arm", start)) < 1e-4).toBe(true)
		expect(R6Rig.socketGap("Right Arm", R6Clip.transform("Right Arm", finish)) < 1e-4).toBe(true)
		local ok, list = problems(R6Clip, {
			name = "Swing",
			priority = "Action",
			looped = false,
			keys = {
				{ time = 0, poses = { ["Right Arm"] = start } },
				{ time = 0.3, poses = { ["Right Arm"] = finish } },
			},
		})
		expect(ok).toBe(false)
		expect(string.find(list, "gap between keys", 1, true) ~= nil).toBe(true)
	end)
end)

describe("R6Clip.build", function()
	it("writes poses only for keyed parts, with easing, markers and priority", function()
		local _, _, R6Clip = modules()
		local sequence = R6Clip.build({
			name = "Jab",
			priority = "Action2",
			looped = false,
			keys = {
				{ time = 0, poses = { ["Right Arm"] = { forward = 30, easing = "CubicV2", direction = "Out" } } },
				{ time = 0.1, markers = { Hit = "jab" }, poses = { ["Right Arm"] = { forward = 90 } } },
			},
		})
		expect(sequence.Priority).toBe(roblox.Enum.AnimationPriority.Action2)
		local keyframes = sequence:GetChildren()
		expect(#keyframes).toBe(2)
		local first = keyframes[1].Time < keyframes[2].Time and keyframes[1] or keyframes[2]
		local second = if first == keyframes[1] then keyframes[2] else keyframes[1]
		local torso = first.HumanoidRootPart.Torso
		expect(first.HumanoidRootPart.Weight).toBe(0)
		expect(torso.Weight).toBe(0)
		expect(torso:FindFirstChild("Head")).toBe(nil)
		expect(torso["Right Arm"].EasingStyle).toBe(roblox.Enum.PoseEasingStyle.CubicV2)
		expect(torso["Right Arm"].EasingDirection).toBe(roblox.Enum.PoseEasingDirection.Out)
		expect(torso["Right Arm"].CFrame.Position.Magnitude < 1e-6).toBe(true)
		local marker = second:FindFirstChildOfClass("KeyframeMarker")
		expect(marker.Name).toBe("Hit")
		expect(marker.Value).toBe("jab")
	end)

	it("builds a stepped blocking copy that holds every key pose and leaves the spec untouched", function()
		local _, _, R6Clip = modules()
		local spec = {
			name = "Wave",
			priority = "Action",
			looped = false,
			keys = {
				{
					time = 0,
					poses = { ["Right Arm"] = { out = 20, easing = "CubicV2", direction = "InOut" }, Head = {} },
				},
				{ time = 0.3, easing = "Linear", poses = { ["Right Arm"] = { out = 150 }, Head = { yaw = 10 } } },
				{ time = 0.6, poses = { ["Right Arm"] = { out = 20 }, Head = {} } },
			},
		}
		local blocking = R6Clip.stepped(spec)
		local _, list = problems(R6Clip, blocking)
		expect(list).toBe("")
		expect(blocking.name).toBe("WaveBlocking")
		expect(spec.keys[1].poses["Right Arm"].easing).toBe("CubicV2")
		expect(spec.keys[2].easing).toBe("Linear")
		local count = 0
		for _, pose in R6Clip.build(blocking):GetDescendants() do
			if pose:IsA("Pose") and pose.Weight == 1 then
				count += 1
				expect(pose.EasingStyle).toBe(roblox.Enum.PoseEasingStyle.Constant)
				expect(pose.EasingDirection).toBe(roblox.Enum.PoseEasingDirection.Out)
			end
		end
		expect(count).toBe(6)
	end)

	it("refuses an invalid spec", function()
		local _, _, R6Clip = modules()
		local ok = pcall(R6Clip.build, { name = "x", priority = "Action", looped = false, keys = {} })
		expect(ok).toBe(false)
	end)

	it("lists limb offsets and strips them unless the clip intends them", function()
		local _, _, R6Clip = modules()
		local function stand(intended)
			return R6Clip.build({
				name = "Stand",
				priority = "Action",
				looped = false,
				intendedOffsets = intended,
				keys = {
					{ time = 0, poses = { ["Right Arm"] = { offset = Vector3.new(0, 0, -0.8) } } },
					{ time = 0.5, poses = { ["Right Arm"] = {} } },
				},
			})
		end
		local function moved(sequence)
			local count = 0
			for _, pose in sequence:GetDescendants() do
				if pose:IsA("Pose") and pose.Name == "Right Arm" and pose.CFrame.Position.Magnitude > 0.01 then
					count += 1
				end
			end
			return count
		end
		local kept = stand(true)
		expect(R6Clip.auditSockets(kept, true)).toBe(1)
		expect(moved(kept)).toBe(1)
		local legacy = stand(true)
		legacy:SetAttribute("IntendedOffsets", nil)
		expect(R6Clip.auditSockets(legacy, true)).toBe(1)
		expect(moved(legacy)).toBe(0)
	end)
end)
