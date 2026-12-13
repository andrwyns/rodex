--!strict
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

export type Options = {
	camera: Camera,
	maxOffset: number,
	maxAngle: number,
	decayPerSecond: number,
	random: Random?,
	reducedMotion: (() -> boolean)?,
}

local CameraShake = {}
CameraShake.__index = CameraShake

export type CameraShake = typeof(setmetatable(
	{} :: {
		_camera: Camera,
		_maxOffset: number,
		_maxAngle: number,
		_decayPerSecond: number,
		_random: Random,
		_reducedMotion: () -> boolean,
		_trauma: number,
		_running: boolean,
		_destroyed: boolean,
		_base: CFrame?,
		_applied: CFrame?,
		_restoreName: string,
		_applyName: string,
	},
	CameraShake
))

local instances = 0

local function defaultReducedMotion(): boolean
	return GuiService.ReducedMotionEnabled == true
end

local function isLimit(value: number): boolean
	return type(value) == "number" and value >= 0 and value < math.huge
end

function CameraShake.new(options: Options): CameraShake
	assert(typeof(options.camera) == "Instance" and options.camera:IsA("Camera"), "camera must be a Camera")
	assert(isLimit(options.maxOffset), "maxOffset must be a finite number >= 0")
	assert(isLimit(options.maxAngle), "maxAngle must be a finite number >= 0")
	assert(isLimit(options.decayPerSecond), "decayPerSecond must be a finite number >= 0")
	instances += 1
	return setmetatable({
		_camera = options.camera,
		_maxOffset = options.maxOffset,
		_maxAngle = options.maxAngle,
		_decayPerSecond = options.decayPerSecond,
		_random = options.random or Random.new(),
		_reducedMotion = options.reducedMotion or defaultReducedMotion,
		_trauma = 0,
		_running = false,
		_destroyed = false,
		_base = nil,
		_applied = nil,
		_restoreName = "CameraShakeRestore" .. instances,
		_applyName = "CameraShakeApply" .. instances,
	}, CameraShake)
end

function CameraShake.getTrauma(self: CameraShake): number
	return self._trauma
end

function CameraShake.addTrauma(self: CameraShake, amount: number)
	if self._destroyed or type(amount) ~= "number" or not (amount > 0) or amount == math.huge then
		return
	end
	self._trauma = math.min(1, self._trauma + amount)
end

function CameraShake._restore(self: CameraShake)
	local applied, base = self._applied, self._base
	self._applied, self._base = nil, nil
	if applied and base and self._camera.CFrame == applied then
		self._camera.CFrame = base
	end
end

function CameraShake._apply(self: CameraShake, deltaTime: number)
	local trauma = self._trauma
	self._trauma = math.max(0, trauma - self._decayPerSecond * deltaTime)
	if trauma <= 0 or self._reducedMotion() then
		return
	end
	local strength = trauma * trauma
	local random = self._random
	local translation = random:NextUnitVector() * (random:NextNumber() * strength * self._maxOffset)
	local angle = random:NextNumber(-1, 1) * strength * self._maxAngle
	local offset = CFrame.new(translation) * CFrame.fromAxisAngle(random:NextUnitVector(), angle)
	local base = self._camera.CFrame
	local shaken = base * offset
	self._base, self._applied = base, shaken
	self._camera.CFrame = shaken
end

function CameraShake.start(self: CameraShake)
	if self._destroyed or self._running then
		return
	end
	self._running = true
	RunService:BindToRenderStep(self._restoreName, Enum.RenderPriority.Camera.Value - 1, function()
		self:_restore()
	end)
	RunService:BindToRenderStep(self._applyName, Enum.RenderPriority.Camera.Value + 1, function(deltaTime: number)
		self:_apply(deltaTime)
	end)
end

function CameraShake.stop(self: CameraShake)
	if not self._running then
		return
	end
	self._running = false
	RunService:UnbindFromRenderStep(self._restoreName)
	RunService:UnbindFromRenderStep(self._applyName)
	self:_restore()
end

function CameraShake.destroy(self: CameraShake)
	self:stop()
	self._destroyed = true
	self._trauma = 0
end

return CameraShake
