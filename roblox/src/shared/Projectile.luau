--!strict

export type HitResponse = "stop" | "pierce" | "pass"

export type Config = {
	speed: number,
	maxDistance: number,
	lifetime: number?,
	gravity: Vector3?,
	pierce: number?,
	step: number?,
}

export type Options = {
	config: Config,
	origin: Vector3,
	direction: Vector3,
	params: RaycastParams?,
	onHit: ((result: RaycastResult, projectile: any) -> HitResponse?)?,
	cast: ((origin: Vector3, direction: Vector3, params: RaycastParams) -> RaycastResult?)?,
}

local DEFAULT_STEP = 1 / 60
local MAX_RAY_LENGTH = 15000

local Projectile = {}
Projectile.__index = Projectile

export type Projectile = typeof(setmetatable(
	{} :: {
		origin: Vector3,
		velocity: Vector3,
		gravity: Vector3,
		params: RaycastParams,
		time: number,
		distance: number,
		position: Vector3,
		hits: number,
		alive: boolean,
		ended: string?,
		_maxDistance: number,
		_lifetime: number,
		_pierce: number,
		_step: number,
		_onHit: ((result: RaycastResult, projectile: any) -> HitResponse?)?,
		_cast: (origin: Vector3, direction: Vector3, params: RaycastParams) -> RaycastResult?,
	},
	Projectile
))

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function finiteVector(value: Vector3): boolean
	return isFinite(value.X) and isFinite(value.Y) and isFinite(value.Z)
end

local function defaultCast(origin: Vector3, direction: Vector3, params: RaycastParams): RaycastResult?
	return workspace:Raycast(origin, direction, params)
end

function Projectile.validate(config: Config)
	assert(isFinite(config.speed) and config.speed > 0, "speed must be a positive finite number")
	assert(isFinite(config.maxDistance) and config.maxDistance > 0, "maxDistance must be a positive finite number")
	local lifetime = config.lifetime
	assert(lifetime == nil or (lifetime == lifetime and lifetime > 0), "lifetime must be positive")
	local pierce = config.pierce or 0
	assert(isFinite(pierce) and pierce >= 0 and pierce % 1 == 0, "pierce must be a non-negative integer")
	local step = config.step or DEFAULT_STEP
	assert(isFinite(step) and step > 0, "step must be a positive finite number")
	assert(config.speed * step <= MAX_RAY_LENGTH, "speed * step exceeds the raycast length limit")
	assert(config.gravity == nil or finiteVector(config.gravity), "gravity must be finite")
end

function Projectile.new(options: Options): Projectile
	local config = options.config
	Projectile.validate(config)
	local direction = options.direction
	assert(finiteVector(direction) and direction.Magnitude > 0, "direction must be finite and non-zero")
	assert(finiteVector(options.origin), "origin must be finite")
	return setmetatable({
		origin = options.origin,
		velocity = direction.Unit * config.speed,
		gravity = config.gravity or Vector3.zero,
		params = options.params or RaycastParams.new(),
		time = 0,
		distance = 0,
		position = options.origin,
		hits = 0,
		alive = true,
		ended = nil :: string?,
		_maxDistance = config.maxDistance,
		_lifetime = config.lifetime or math.huge,
		_pierce = config.pierce or 0,
		_step = config.step or DEFAULT_STEP,
		_onHit = options.onHit,
		_cast = options.cast or defaultCast,
	}, Projectile)
end

function Projectile.at(self: Projectile, time: number): Vector3
	return self.origin + self.velocity * time + self.gravity * (0.5 * time * time)
end

function Projectile._finish(self: Projectile, reason: string)
	self.alive = false
	self.ended = reason
end

function Projectile._exclude(self: Projectile, instance: Instance)
	local exclude = self.params.ExcludeInstances or {}
	table.insert(exclude, instance)
	self.params.ExcludeInstances = exclude
end

function Projectile._segment(self: Projectile, toTime: number)
	local from = self.position
	local fromTime = self.time
	local fromDistance = self.distance
	local offset = self:at(toTime) - from
	local length = offset.Magnitude
	local remaining = self._maxDistance - fromDistance
	local clipped = false
	if length >= remaining then
		offset = if length > 0 then offset * (remaining / length) else offset
		length = remaining
		clipped = true
	end
	local finish = from + offset
	local origin = from
	while length > 0 do
		local direction = finish - origin
		if direction.Magnitude <= 1e-6 then
			break
		end
		local result = self._cast(origin, direction, self.params)
		if result == nil then
			break
		end
		local along = (result.Position - from).Magnitude
		self.position = result.Position
		self.distance = fromDistance + along
		self.time = fromTime + (toTime - fromTime) * math.min(along / length, 1)
		local response: HitResponse = "pierce"
		if self._onHit then
			response = self._onHit(result, self) or "pierce"
		end
		if not self.alive then
			return
		end
		if response == "stop" then
			self:_finish("hit")
			return
		elseif response == "pierce" then
			self.hits += 1
			if self.hits > self._pierce then
				self:_finish("hit")
				return
			end
		end
		self:_exclude(result.Instance)
		origin = result.Position
	end
	self.position = finish
	self.distance = fromDistance + length
	self.time = toTime
	if clipped then
		self:_finish("distance")
	end
end

function Projectile.advanceTo(self: Projectile, elapsed: number): boolean
	local target = math.min(elapsed, self._lifetime)
	while self.alive and self.time < target do
		self:_segment(math.min(self.time + self._step, target))
	end
	if self.alive and self.time >= self._lifetime then
		self:_finish("lifetime")
	end
	return self.alive
end

function Projectile.stop(self: Projectile)
	if self.alive then
		self:_finish("stopped")
	end
end

return Projectile
