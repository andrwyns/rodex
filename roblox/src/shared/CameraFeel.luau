--!strict
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

export type Options = {
	camera: Camera?,
	name: string?,
	clock: (() -> number)?,
	random: Random?,
	reducedMotion: (() -> boolean)?,
	intensity: number?,
	maxOffset: number?,
	maxAngle: number?,
	frequency: number?,
	decay: number?,
	maxFovKick: number?,
	fovFrequency: number?,
	fovDamping: number?,
	maxHitStop: number?,
	maxStep: number?,
	onTimeScale: ((scale: number) -> ())?,
}

type Written = {
	camera: Camera,
	cframe: CFrame,
	base: CFrame,
	fov: number,
	baseFov: number,
}

type Fields = {
	_camera: Camera?,
	_restoreName: string,
	_applyName: string,
	_clock: () -> number,
	_reducedMotion: () -> boolean,
	_seeds: { number },
	_intensity: number,
	_maxOffset: number,
	_maxAngle: number,
	_frequency: number,
	_decay: number,
	_maxFovKick: number,
	_fovFrequency: number,
	_fovDamping: number,
	_maxHitStop: number,
	_maxStep: number,
	_onTimeScale: ((scale: number) -> ())?,
	_trauma: number,
	_fov: number,
	_fovVelocity: number,
	_phase: number,
	_last: number,
	_timeScale: number,
	_stopStart: number,
	_stopUntil: number,
	_written: Written?,
	_destroyed: boolean,
}

local CameraFeel = {}
CameraFeel.__index = CameraFeel

export type CameraFeel = typeof(setmetatable({} :: Fields, CameraFeel))

local SPRING_STEP = 1 / 240
local REST = 1e-3
local bindings = 0

local function positive(value: number, name: string): number
	assert(value == value and value > 0 and value < math.huge, name .. " must be a positive finite number")
	return value
end

local function unit(value: number, name: string): number
	assert(value == value and value >= 0 and value <= 1, name .. " must be between 0 and 1")
	return value
end

local function setTimeScale(self: CameraFeel, scale: number)
	if scale == self._timeScale then
		return
	end
	self._timeScale = scale
	local callback = self._onTimeScale
	if callback ~= nil then
		callback(scale)
	end
end

local function settle(self: CameraFeel)
	self._trauma = 0
	self._fov = 0
	self._fovVelocity = 0
end

local function stepSpring(self: CameraFeel, dt: number)
	if self._fov == 0 and self._fovVelocity == 0 then
		return
	end
	local omega = self._fovFrequency
	local damping = 2 * self._fovDamping * omega
	local stiffness = omega * omega
	local remaining = dt
	while remaining > 0 do
		local h = math.min(remaining, SPRING_STEP)
		self._fovVelocity = (self._fovVelocity - stiffness * self._fov * h) / (1 + (damping + stiffness * h) * h)
		self._fov += self._fovVelocity * h
		remaining -= h
	end
	if math.abs(self._fov) < REST and math.abs(self._fovVelocity) < REST then
		self._fov = 0
		self._fovVelocity = 0
	end
end

local function channel(self: CameraFeel, index: number): number
	return math.clamp(math.noise(self._seeds[index], self._phase), -1, 1)
end

local function restore(self: CameraFeel)
	local written = self._written
	if written == nil then
		return
	end
	self._written = nil
	local camera = written.camera
	if camera.CFrame == written.cframe then
		camera.CFrame = written.base
	end
	if camera.FieldOfView == written.fov then
		camera.FieldOfView = written.baseFov
	end
end

local function apply(self: CameraFeel)
	local now = self._clock()
	local dt = math.clamp(now - self._last, 0, self._maxStep)
	self._last = now
	if self._timeScale < 1 and now >= self._stopUntil then
		setTimeScale(self, 1)
	end
	if self._reducedMotion() or self._intensity <= 0 then
		settle(self)
		return
	end
	self._trauma = math.max(0, self._trauma - self._decay * dt)
	stepSpring(self, dt)
	self._phase = (self._phase + dt * self._frequency) % 256
	if self._trauma <= 0 and self._fov == 0 then
		return
	end
	local camera = self._camera or Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local base = camera.CFrame
	local baseFov = camera.FieldOfView
	local shake = self._trauma * self._trauma * self._intensity
	local target = base
	if shake > 0 then
		local offset = Vector3.new(channel(self, 1), channel(self, 2), channel(self, 3)) * (self._maxOffset * shake)
		local angle = self._maxAngle * shake
		target = base
			* CFrame.new(offset)
			* CFrame.Angles(channel(self, 4) * angle, channel(self, 5) * angle, channel(self, 6) * angle)
	end
	camera.CFrame = target
	camera.FieldOfView = math.clamp(baseFov + self._fov * self._intensity, 1, 120)
	self._written = {
		camera = camera,
		cframe = camera.CFrame,
		base = base,
		fov = camera.FieldOfView,
		baseFov = baseFov,
	}
end

function CameraFeel.new(options: Options?): CameraFeel
	local config: Options = options or {}
	assert(RunService:IsClient(), "CameraFeel runs on the client")
	local random = config.random or Random.new()
	local seeds = table.create(6, 0)
	for index = 1, 6 do
		seeds[index] = random:NextNumber(0, 255) + 0.5
	end
	local clock = config.clock or os.clock
	bindings += 1
	local name = (config.name or "RodexCameraFeel") .. tostring(bindings)
	local self = setmetatable({
		_camera = config.camera,
		_restoreName = name .. "Restore",
		_applyName = name .. "Apply",
		_clock = clock,
		_reducedMotion = config.reducedMotion or function()
			return GuiService.ReducedMotionEnabled
		end,
		_seeds = seeds,
		_intensity = unit(config.intensity or 1, "intensity"),
		_maxOffset = positive(config.maxOffset or 0.25, "maxOffset"),
		_maxAngle = math.rad(positive(config.maxAngle or 2, "maxAngle")),
		_frequency = positive(config.frequency or 12, "frequency"),
		_decay = positive(config.decay or 1.5, "decay"),
		_maxFovKick = positive(config.maxFovKick or 8, "maxFovKick"),
		_fovFrequency = positive(config.fovFrequency or 20, "fovFrequency"),
		_fovDamping = positive(config.fovDamping or 1, "fovDamping"),
		_maxHitStop = positive(config.maxHitStop or 0.12, "maxHitStop"),
		_maxStep = positive(config.maxStep or 0.1, "maxStep"),
		_onTimeScale = config.onTimeScale,
		_trauma = 0,
		_fov = 0,
		_fovVelocity = 0,
		_phase = 0,
		_last = clock(),
		_timeScale = 1,
		_stopStart = 0,
		_stopUntil = 0,
		_written = nil :: Written?,
		_destroyed = false,
	}, CameraFeel)
	RunService:BindToRenderStep(self._restoreName, Enum.RenderPriority.Camera.Value - 1, function()
		restore(self)
	end)
	RunService:BindToRenderStep(self._applyName, Enum.RenderPriority.Camera.Value + 1, function()
		apply(self)
	end)
	return self
end

function CameraFeel.addTrauma(self: CameraFeel, amount: number)
	assert(amount == amount and amount >= 0 and amount < math.huge, "trauma must be a non-negative finite number")
	if self._destroyed or self._intensity <= 0 or self._reducedMotion() then
		return
	end
	self._trauma = math.min(1, self._trauma + amount)
end

function CameraFeel.kickFov(self: CameraFeel, degrees: number)
	assert(degrees == degrees and math.abs(degrees) < math.huge, "kick must be a finite number")
	if self._destroyed or self._intensity <= 0 or self._reducedMotion() then
		return
	end
	self._fov = math.clamp(self._fov + degrees, -self._maxFovKick, self._maxFovKick)
end

function CameraFeel.hitStop(self: CameraFeel, duration: number, scale: number?)
	assert(duration == duration and duration >= 0 and duration < math.huge, "duration must be a non-negative number")
	local speed = unit(scale or 0, "scale")
	if self._destroyed or duration <= 0 or speed >= 1 then
		return
	end
	local now = self._clock()
	local fresh = self._timeScale >= 1 or now >= self._stopUntil
	if fresh then
		self._stopStart = now
		self._stopUntil = now
	end
	self._stopUntil = math.min(math.max(self._stopUntil, now + duration), self._stopStart + self._maxHitStop)
	setTimeScale(self, if fresh then speed else math.min(self._timeScale, speed))
end

function CameraFeel.setIntensity(self: CameraFeel, intensity: number)
	self._intensity = unit(intensity, "intensity")
	if intensity <= 0 then
		settle(self)
	end
end

function CameraFeel.trauma(self: CameraFeel): number
	return self._trauma
end

function CameraFeel.fovOffset(self: CameraFeel): number
	return self._fov
end

function CameraFeel.timeScale(self: CameraFeel): number
	return self._timeScale
end

function CameraFeel.destroy(self: CameraFeel)
	if self._destroyed then
		return
	end
	self._destroyed = true
	RunService:UnbindFromRenderStep(self._restoreName)
	RunService:UnbindFromRenderStep(self._applyName)
	restore(self)
	settle(self)
	setTimeScale(self, 1)
end

function CameraFeel.trackScaler(getTracks: () -> { AnimationTrack }): (scale: number) -> ()
	local saved: { [AnimationTrack]: number } = {}
	return function(scale: number)
		if scale >= 1 then
			for track, speed in saved do
				track:AdjustSpeed(speed)
			end
			table.clear(saved)
			return
		end
		for _, track in getTracks() do
			local speed = saved[track]
			if speed == nil then
				speed = track.Speed
				saved[track] = speed
			end
			track:AdjustSpeed(speed * scale)
		end
	end
end

return CameraFeel
