--!strict
local HitFeedback = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function HitFeedback.indicatorAngle(view: CFrame, source: Vector3): number?
	local forward = flat(view.LookVector)
	if forward.Magnitude < 1e-4 then
		forward = flat(if view.LookVector.Y > 0 then -view.UpVector else view.UpVector)
	end
	local offset = flat(source - view.Position)
	if offset.Magnitude < 1e-4 then
		return nil
	end
	forward = forward.Unit
	local right = forward:Cross(Vector3.yAxis)
	return math.deg(math.atan2(offset:Dot(right), offset:Dot(forward)))
end

function HitFeedback.marker(age: number, duration: number, reducedMotion: boolean?): (number, number)
	if not (duration > 0) or not (age >= 0) or age >= duration then
		return 1, 1
	end
	local t = age / duration
	local pop = math.max(0, 1 - t / 0.4)
	local scale = if reducedMotion then 1 else 1 + 0.5 * pop * pop
	local transparency = if t <= 0.5 then 0 else (t - 0.5) / 0.5
	return scale, transparency
end

function HitFeedback.trauma(damage: number, maxHealth: number, gain: number?): number
	local factor = gain or 2
	assert(factor == factor and factor > 0 and factor < math.huge, "gain must be a positive finite number")
	if not (damage > 0) or not (maxHealth > 0) or maxHealth == math.huge then
		return 0
	end
	return math.clamp(damage / maxHealth * factor, 0, 1)
end

return HitFeedback
