--!strict

export type PartName = "HumanoidRootPart" | "Torso" | "Head" | "Right Arm" | "Left Arm" | "Right Leg" | "Left Leg"
export type JointName = "RootJoint" | "Neck" | "Right Shoulder" | "Left Shoulder" | "Right Hip" | "Left Hip"

export type Joint = {
	name: JointName,
	part0: PartName,
	part1: PartName,
	c0: CFrame,
	c1: CFrame,
	freeEnd: number,
	side: number,
}

export type Angles = {
	forward: number?,
	out: number?,
	tilt: number?,
	yaw: number?,
	twist: number?,
}

local function frame(x: number, y: number, z: number, r: { number }): CFrame
	return CFrame.new(x, y, z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9])
end

local TURN_RIGHT = { 0, 0, 1, 0, 1, 0, -1, 0, 0 }
local TURN_LEFT = { 0, 0, -1, 0, 1, 0, 1, 0, 0 }
local UPRIGHT = { -1, 0, 0, 0, 0, 1, 0, 1, 0 }

local joints: { [string]: Joint } = {
	Torso = {
		name = "RootJoint",
		part0 = "HumanoidRootPart",
		part1 = "Torso",
		c0 = frame(0, 0, 0, UPRIGHT),
		c1 = frame(0, 0, 0, UPRIGHT),
		freeEnd = 1,
		side = 0,
	},
	Head = {
		name = "Neck",
		part0 = "Torso",
		part1 = "Head",
		c0 = frame(0, 1, 0, UPRIGHT),
		c1 = frame(0, -0.5, 0, UPRIGHT),
		freeEnd = 1,
		side = 0,
	},
	["Right Arm"] = {
		name = "Right Shoulder",
		part0 = "Torso",
		part1 = "Right Arm",
		c0 = frame(1, 0.5, 0, TURN_RIGHT),
		c1 = frame(-0.5, 0.5, 0, TURN_RIGHT),
		freeEnd = -1,
		side = 1,
	},
	["Left Arm"] = {
		name = "Left Shoulder",
		part0 = "Torso",
		part1 = "Left Arm",
		c0 = frame(-1, 0.5, 0, TURN_LEFT),
		c1 = frame(0.5, 0.5, 0, TURN_LEFT),
		freeEnd = -1,
		side = -1,
	},
	["Right Leg"] = {
		name = "Right Hip",
		part0 = "Torso",
		part1 = "Right Leg",
		c0 = frame(1, -1, 0, TURN_RIGHT),
		c1 = frame(0.5, 1, 0, TURN_RIGHT),
		freeEnd = -1,
		side = 1,
	},
	["Left Leg"] = {
		name = "Left Hip",
		part0 = "Torso",
		part1 = "Left Leg",
		c0 = frame(-1, -1, 0, TURN_LEFT),
		c1 = frame(-0.5, 1, 0, TURN_LEFT),
		freeEnd = -1,
		side = -1,
	},
}

local R6Rig = {}

R6Rig.joints = joints
local parts: { PartName } = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local limbs: { PartName } = { "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
R6Rig.parts = parts
R6Rig.limbs = limbs
R6Rig.parentPose = {
	Torso = "HumanoidRootPart",
	Head = "Torso",
	["Right Arm"] = "Torso",
	["Left Arm"] = "Torso",
	["Right Leg"] = "Torso",
	["Left Leg"] = "Torso",
} :: { [PartName]: PartName }
R6Rig.partSize = {
	HumanoidRootPart = Vector3.new(2, 2, 1),
	Torso = Vector3.new(2, 2, 1),
	Head = Vector3.new(2, 1, 1),
	["Right Arm"] = Vector3.new(1, 2, 1),
	["Left Arm"] = Vector3.new(1, 2, 1),
	["Right Leg"] = Vector3.new(1, 2, 1),
	["Left Leg"] = Vector3.new(1, 2, 1),
} :: { [PartName]: Vector3 }
R6Rig.standingHeight = 3

function R6Rig.rotation(part: PartName, angles: Angles): CFrame
	local joint = joints[part]
	assert(joint, "not an animated R6 part: " .. tostring(part))
	local flip = -joint.freeEnd
	local lateral = if joint.side ~= 0 then (angles.out or 0) * joint.side else -(angles.tilt or 0)
	local spin = if joint.side ~= 0 then -(angles.twist or 0) * joint.side else angles.yaw or 0
	return CFrame.Angles(math.rad(flip * (angles.forward or 0)), 0, 0)
		* CFrame.Angles(0, 0, math.rad(flip * lateral))
		* CFrame.Angles(0, math.rad(spin), 0)
end

function R6Rig.transform(part: PartName, angles: Angles, offset: Vector3?, slide: number?): CFrame
	local joint = joints[part]
	assert(joint, "not an animated R6 part: " .. tostring(part))
	local turn = R6Rig.rotation(part, angles) * joint.c0.Rotation
	local towardSocket = (turn * joint.c1.Rotation:Inverse()).UpVector * -joint.freeEnd
	local pivot = joint.c0.Position + (offset or Vector3.zero) + towardSocket * (slide or 0)
	return joint.c0:Inverse() * CFrame.new(pivot) * turn
end

function R6Rig.partFrame(part: PartName, transform: CFrame, parentFrame: CFrame?): CFrame
	local joint = joints[part]
	assert(joint, "not an animated R6 part: " .. tostring(part))
	return (parentFrame or CFrame.identity) * joint.c0 * transform * joint.c1:Inverse()
end

function R6Rig.socketGap(part: PartName, transform: CFrame): number
	local joint = joints[part]
	assert(joint, "not an animated R6 part: " .. tostring(part))
	local socket = R6Rig.partFrame(part, transform):PointToObjectSpace(joint.c0.Position)
	local half = R6Rig.partSize[part] / 2
	return Vector3.new(
		math.max(math.abs(socket.X) - half.X, 0),
		math.max(math.abs(socket.Y) - half.Y, 0),
		math.max(math.abs(socket.Z) - half.Z, 0)
	).Magnitude
end

function R6Rig.fromRig(model: Model): { [string]: Motor6D }
	local found: { [string]: Motor6D } = {}
	for _, motor in model:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Part1 then
			local part = motor.Part1.Name
			local joint = joints[part]
			if joint and motor.Name == joint.name then
				found[part] = motor
			end
		end
	end
	for _, part in R6Rig.parts do
		assert(found[part], "rig is missing the R6 joint for " .. part)
	end
	return found
end

return R6Rig
