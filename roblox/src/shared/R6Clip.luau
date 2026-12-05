--!strict
local R6Rig = require(script.Parent.R6Rig)

export type PartName = R6Rig.PartName
export type Easing = "Linear" | "Constant" | "CubicV2" | "Elastic" | "Bounce"
export type Direction = "In" | "Out" | "InOut"
export type Priority = "Core" | "Idle" | "Movement" | "Action" | "Action2" | "Action3" | "Action4"

export type PartPose = {
	forward: number?,
	out: number?,
	tilt: number?,
	yaw: number?,
	twist: number?,
	offset: Vector3?,
	slide: number?,
	easing: Easing?,
	direction: Direction?,
}

export type Key = {
	time: number,
	name: string?,
	easing: Easing?,
	direction: Direction?,
	markers: { [string]: string }?,
	poses: { [PartName]: PartPose },
}

export type Spec = {
	name: string,
	priority: Priority,
	looped: boolean,
	intendedOffsets: boolean?,
	keys: { Key },
}

local PRIORITIES =
	{ Core = true, Idle = true, Movement = true, Action = true, Action2 = true, Action3 = true, Action4 = true }
local EASINGS = { Linear = true, Constant = true, CubicV2 = true, Elastic = true, Bounce = true }
local DIRECTIONS = { In = true, Out = true, InOut = true }
local ANGLE_FIELDS = { "forward", "out", "tilt", "yaw", "twist" }
local LIMITS: { [string]: number } = { forward = 200, out = 200, tilt = 90, yaw = 180, twist = 180 }
local MAX_SEGMENT_TURN = 170
local MAX_ROOT_OFFSET = 4
local MAX_LIMB_OFFSET = 1.5
local MAX_SLIDE = 1.5
local SOCKET_TOLERANCE = 0.05
local BLEND_TOLERANCE = 0.1

local R6Clip = {}

local function easingProblem(easing: any): string
	if easing == "Cubic" then
		return "use CubicV2: legacy Cubic swaps In and Out"
	end
	return "unknown easing " .. tostring(easing)
end

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function turnBetween(a: CFrame, b: CFrame): number
	local _, _, _, r00, _, _, _, r11, _, _, _, r22 = (a:Inverse() * b):GetComponents()
	return math.deg(math.acos(math.clamp((r00 + r11 + r22 - 1) / 2, -1, 1)))
end

function R6Clip.transform(part: PartName, pose: PartPose): CFrame
	return R6Rig.transform(part, pose, pose.offset, pose.slide)
end

function R6Clip.validate(spec: Spec): (boolean, { string })
	local problems: { string } = {}
	local function report(message: string)
		table.insert(problems, message)
	end
	if type(spec.name) ~= "string" or spec.name == "" then
		report("name must be a non-empty string")
	end
	if not PRIORITIES[spec.priority] then
		report("priority must be one of Core, Idle, Movement, Action, Action2, Action3, Action4")
	end
	if #spec.keys < 2 then
		report("a clip needs at least two keys")
		return false, problems
	end
	if spec.keys[1].time ~= 0 then
		report("the first key must be at time 0")
	end
	local last: { [string]: CFrame } = {}
	local lastTime: { [string]: number } = {}
	for index, key in spec.keys do
		local where = "key " .. index
		if not finite(key.time) or key.time < 0 then
			report(where .. ": time must be a finite number of seconds >= 0")
		elseif index > 1 and key.time <= spec.keys[index - 1].time then
			report(where .. ": times must increase strictly")
		end
		if key.easing and not EASINGS[key.easing] then
			report(where .. ": " .. easingProblem(key.easing))
		end
		if key.direction and not DIRECTIONS[key.direction] then
			report(where .. ": unknown direction " .. tostring(key.direction))
		end
		local markers: { [string]: string } = key.markers or {}
		for marker, value in markers do
			if marker == "" or type(value) ~= "string" then
				report(where .. ": marker names must be non-empty and values strings")
			end
		end
		for part, pose in key.poses do
			local label = where .. " " .. tostring(part)
			if not R6Rig.joints[part] then
				report(label .. ": not an animated R6 part (HumanoidRootPart carries no joint; pose Torso instead)")
				continue
			end
			for _, field in ANGLE_FIELDS do
				local value = (pose :: any)[field]
				if
					value ~= nil and (type(value) ~= "number" or not finite(value) or math.abs(value) > LIMITS[field])
				then
					report(label .. ": " .. field .. " must be a finite number of degrees within ±" .. LIMITS[field])
				end
			end
			if R6Rig.joints[part].side ~= 0 and (pose.tilt or pose.yaw) then
				report(label .. ": limbs use forward, out and twist; tilt and yaw belong to Torso and Head")
			elseif R6Rig.joints[part].side == 0 and (pose.out or pose.twist) then
				report(label .. ": Torso and Head use forward, tilt and yaw; out and twist belong to limbs")
			end
			if pose.easing and not EASINGS[pose.easing] then
				report(label .. ": " .. easingProblem(pose.easing))
			end
			if pose.direction and not DIRECTIONS[pose.direction] then
				report(label .. ": unknown direction " .. tostring(pose.direction))
			end
			if
				pose.slide ~= nil
				and (type(pose.slide) ~= "number" or not finite(pose.slide) or math.abs(pose.slide) > MAX_SLIDE)
			then
				report(label .. ": slide must be a finite number of studs within ±" .. MAX_SLIDE)
			elseif pose.slide and part == "Torso" then
				report(label .. ": the torso moves with offset; slide belongs to the head and limbs")
			elseif pose.offset or pose.slide then
				local size = if part == "Torso"
					then (pose.offset :: Vector3).Magnitude
					else R6Clip.transform(part, pose).Position.Magnitude
				if part == "Torso" then
					if not finite(size) or size > MAX_ROOT_OFFSET then
						report(label .. ": torso offset must stay within " .. MAX_ROOT_OFFSET .. " studs")
					end
				elseif not finite(size) or size > MAX_LIMB_OFFSET then
					report(label .. ": limb offsets stay within " .. MAX_LIMB_OFFSET .. " studs")
				elseif not spec.intendedOffsets then
					local gap = R6Rig.socketGap(part, R6Clip.transform(part, pose))
					if gap > SOCKET_TOLERANCE then
						report(
							label
								.. string.format(
									": offset opens a %.2f-stud gap at the socket; move the part along its own axis with slide so it still covers the joint, or set intendedOffsets",
									gap
								)
						)
					end
				end
			end
			local transform = R6Clip.transform(part, pose)
			local previous = last[part]
			if previous then
				local turn = turnBetween(previous, transform)
				if turn > MAX_SEGMENT_TURN then
					report(
						string.format(
							"%s: turns %.0f° from the key at %.3fs; keys interpolate the short way, so add a breakdown key",
							label,
							turn,
							lastTime[part]
						)
					)
				end
			end
			if previous and part ~= "Torso" and not spec.intendedOffsets then
				local widest = 0
				for _, alpha in { 0.25, 0.5, 0.75 } do
					widest = math.max(widest, R6Rig.socketGap(part, previous:Lerp(transform, alpha)))
				end
				if widest > BLEND_TOLERANCE then
					report(
						string.format(
							"%s: the blend from the key at %.3fs opens a %.2f-stud gap between keys; add a breakdown key or change slide less",
							label,
							lastTime[part],
							widest
						)
					)
				end
			end
			if index > 1 and previous == nil then
				report(label .. ": a part keyed later must also be keyed on the first key, or it snaps at the start")
			end
			last[part] = transform
			lastTime[part] = key.time
		end
	end
	if spec.looped then
		local first, final = spec.keys[1].poses, spec.keys[#spec.keys].poses
		for _, part in R6Rig.parts do
			local a, b = first[part], final[part]
			if (a == nil) ~= (b == nil) then
				report("looped: " .. part .. " must be posed on both the first and last key")
			elseif a and b then
				local ta, tb = R6Clip.transform(part, a), R6Clip.transform(part, b)
				if turnBetween(ta, tb) > 0.5 or (ta.Position - tb.Position).Magnitude > 0.01 then
					report("looped: " .. part .. " ends in a different pose than it starts, so the loop hitches")
				end
			end
		end
	end
	return #problems == 0, problems
end

local function newPose(name: string, parent: Instance, transform: CFrame, weight: number): Pose
	local pose = Instance.new("Pose")
	pose.Name = name
	pose.CFrame = transform
	pose.Weight = weight
	pose.Parent = parent
	return pose
end

function R6Clip.build(spec: Spec): KeyframeSequence
	local ok, problems = R6Clip.validate(spec)
	assert(ok, "invalid R6 clip spec:\n" .. table.concat(problems, "\n"))
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = spec.name
	sequence.Loop = spec.looped
	sequence.Priority = (Enum.AnimationPriority :: any)[spec.priority]
	if spec.intendedOffsets then
		sequence:SetAttribute("IntendedOffsets", true)
	end
	for index, key in spec.keys do
		local keyframe = Instance.new("Keyframe")
		keyframe.Name = key.name or ("Key" .. index)
		keyframe.Time = key.time
		local root = newPose("HumanoidRootPart", keyframe, CFrame.identity, 0)
		local poses: { [string]: PartPose } = key.poses
		local torsoPose = poses.Torso
		local torso = newPose(
			"Torso",
			root,
			if torsoPose then R6Clip.transform("Torso", torsoPose) else CFrame.identity,
			if torsoPose then 1 else 0
		)
		for _, part in R6Rig.parts do
			local pose = poses[part]
			if not pose then
				continue
			end
			local instance = if part == "Torso" then torso else newPose(part, torso, R6Clip.transform(part, pose), 1)
			instance.EasingStyle = (Enum.PoseEasingStyle :: any)[pose.easing or key.easing or "Linear"]
			instance.EasingDirection = (Enum.PoseEasingDirection :: any)[pose.direction or key.direction or "In"]
		end
		local markers: { [string]: string } = key.markers or {}
		for marker, value in markers do
			local instance = Instance.new("KeyframeMarker")
			instance.Name = marker
			instance.Value = value
			instance.Parent = keyframe
		end
		keyframe.Parent = sequence
	end
	return sequence
end

function R6Clip.stepped(spec: Spec): Spec
	local keys: { Key } = {}
	for _, key in spec.keys do
		local poses: { [PartName]: PartPose } = {}
		for part, pose in key.poses do
			local held = table.clone(pose)
			held.easing = "Constant"
			held.direction = "Out"
			poses[part] = held
		end
		local held = table.clone(key)
		held.easing = "Constant"
		held.direction = "Out"
		held.poses = poses
		table.insert(keys, held)
	end
	local copy = table.clone(spec)
	copy.name = spec.name .. "Blocking"
	copy.keys = keys
	return copy
end

function R6Clip.onMarkers(track: AnimationTrack, handlers: { [string]: (value: string) -> () }): { RBXScriptConnection }
	local connections: { RBXScriptConnection } = {}
	for marker, handler in handlers do
		local connection: RBXScriptConnection = track:GetMarkerReachedSignal(marker):Connect(handler)
		table.insert(connections, connection)
	end
	return connections
end

function R6Clip.auditSockets(sequence: KeyframeSequence, fix: boolean): number
	local intended = sequence:GetAttribute("IntendedOffsets") == true
	local found = 0
	for _, pose in sequence:GetDescendants() do
		if not pose:IsA("Pose") or pose.Name == "Torso" or not R6Rig.joints[pose.Name] then
			continue
		end
		local gap = R6Rig.socketGap(pose.Name :: PartName, pose.CFrame)
		if gap > SOCKET_TOLERANCE then
			found += 1
			warn(pose:GetFullName(), "opens a gap of", gap, "studs at its socket")
			if fix and not intended then
				pose.CFrame = pose.CFrame.Rotation
			end
		end
	end
	return found
end

return R6Clip
