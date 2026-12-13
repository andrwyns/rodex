--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ObjectPool = require(ReplicatedStorage.Shared.ObjectPool)
local Projectile = require(ReplicatedStorage.Shared.Projectile)
local QualityGovernor = require(ReplicatedStorage.Shared.QualityGovernor)

export type Shot = {
	shooter: Instance?,
	config: Projectile.Config,
	origin: Vector3,
	direction: Vector3,
	startTime: number,
	isLocal: boolean?,
}

export type Options = {
	tracer: BasePart?,
	impact: BasePart?,
	maxVisuals: number?,
	maxImpacts: number?,
	impactsPerFrame: number?,
	impactLifetime: number?,
	matchWindow: number?,
	prewarm: number?,
	density: { number }?,
	governor: QualityGovernor.QualityGovernor?,
	parent: Instance?,
	exclude: { Instance }?,
	clock: (() -> number)?,
	onHit: ((result: RaycastResult, projectile: Projectile.Projectile) -> Projectile.HitResponse?)?,
	onImpact: ((part: BasePart, position: Vector3, normal: Vector3?, confirmed: boolean) -> ())?,
}

export type Visual = {
	shooter: Instance?,
	startTime: number,
	isLocal: boolean,
	projectile: Projectile.Projectile,
	part: BasePart,
	normal: Vector3?,
}

type Impact = {
	shooter: Instance?,
	startTime: number,
	position: Vector3,
	normal: Vector3?,
	confirmed: boolean,
	part: BasePart?,
	expires: number,
}

export type Stats = {
	live: number,
	impacts: number,
	pending: number,
	culled: number,
	droppedImpacts: number,
	tracers: ObjectPool.Stats,
	impactPool: ObjectPool.Stats,
}

local ProjectileVisuals = {}
ProjectileVisuals.__index = ProjectileVisuals

export type ProjectileVisuals = typeof(setmetatable(
	{} :: {
		container: Folder,
		_tracers: ObjectPool.ObjectPool,
		_impactPool: ObjectPool.ObjectPool,
		_halfLength: number,
		_maxVisuals: number,
		_maxImpacts: number,
		_impactsPerFrame: number,
		_impactLifetime: number,
		_matchWindow: number,
		_density: { number }?,
		_governor: QualityGovernor.QualityGovernor?,
		_exclude: { Instance },
		_clock: () -> number,
		_onHit: ((result: RaycastResult, projectile: Projectile.Projectile) -> Projectile.HitResponse?)?,
		_onImpact: ((part: BasePart, position: Vector3, normal: Vector3?, confirmed: boolean) -> ())?,
		_visuals: { Visual },
		_impacts: { Impact },
		_confirmedQueue: { Impact },
		_predictedQueue: { Impact },
		_parts: { BasePart },
		_frames: { CFrame },
		_culled: number,
		_dropped: number,
		_connection: RBXScriptConnection?,
		_destroyed: boolean,
	},
	ProjectileVisuals
))

local function count(value: number, name: string): number
	assert(value >= 1 and value % 1 == 0, name .. " must be a positive integer")
	return value
end

local function positive(value: number, name: string): number
	assert(value == value and value > 0 and value < math.huge, name .. " must be a positive finite number")
	return value
end

local function defaultTracer(): BasePart
	local part = Instance.new("Part")
	part.Name = "Tracer"
	part.Size = Vector3.new(0.15, 0.15, 4)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 220, 120)
	return part
end

local function defaultImpact(): BasePart
	local part = Instance.new("Part")
	part.Name = "Impact"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(0.6, 0.6, 0.6)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 180, 90)
	return part
end

local function inert(template: BasePart): () -> Instance
	return function()
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		return part
	end
end

function ProjectileVisuals.new(options: Options?): ProjectileVisuals
	local settings: Options = options or {}
	local density = settings.density
	if density then
		for _, value in density do
			assert(value == value and value > 0 and value <= 1, "density values must be in (0, 1]")
		end
	end
	assert(settings.governor == nil or density ~= nil, "a governor needs one density value per tier")
	local maxVisuals = count(settings.maxVisuals or 64, "maxVisuals")
	local maxImpacts = count(settings.maxImpacts or 32, "maxImpacts")
	local tracer = settings.tracer or defaultTracer()
	local impact = settings.impact or defaultImpact()
	local container = Instance.new("Folder")
	container.Name = "ProjectileVisuals"
	container.Parent = settings.parent or workspace
	local exclude = table.clone(settings.exclude or {})
	table.insert(exclude, container)
	return setmetatable({
		container = container,
		_tracers = ObjectPool.new({
			create = inert(tracer),
			capacity = maxVisuals,
			prewarm = math.min(settings.prewarm or 0, maxVisuals),
		}),
		_impactPool = ObjectPool.new({
			create = inert(impact),
			capacity = maxImpacts,
			prewarm = math.min(settings.prewarm or 0, maxImpacts),
		}),
		_halfLength = tracer.Size.Z / 2,
		_maxVisuals = maxVisuals,
		_maxImpacts = maxImpacts,
		_impactsPerFrame = count(settings.impactsPerFrame or 8, "impactsPerFrame"),
		_impactLifetime = positive(settings.impactLifetime or 0.3, "impactLifetime"),
		_matchWindow = positive(settings.matchWindow or 0.5, "matchWindow"),
		_density = density,
		_governor = settings.governor,
		_exclude = exclude,
		_clock = settings.clock or function()
			return workspace:GetServerTimeNow()
		end,
		_onHit = settings.onHit,
		_onImpact = settings.onImpact,
		_visuals = {},
		_impacts = {},
		_confirmedQueue = {},
		_predictedQueue = {},
		_parts = table.create(maxVisuals),
		_frames = table.create(maxVisuals),
		_culled = 0,
		_dropped = 0,
		_connection = nil :: RBXScriptConnection?,
		_destroyed = false,
	}, ProjectileVisuals)
end

function ProjectileVisuals.density(self: ProjectileVisuals): number
	local governor = self._governor
	local density = self._density
	if governor and density then
		return governor:pick(density)
	end
	return 1
end

local function scaled(limit: number, density: number): number
	return math.max(1, math.floor(limit * density))
end

local function tracerFrame(self: ProjectileVisuals, projectile: Projectile.Projectile): CFrame
	local head: Vector3 = projectile.position
	local initial: Vector3 = projectile.velocity
	local gravity: Vector3 = projectile.gravity
	local velocity = initial + gravity * projectile.time
	if velocity.Magnitude < 1e-6 then
		velocity = initial
	end
	return CFrame.lookAt(head, head + velocity) * CFrame.new(0, 0, self._halfLength)
end

local function nearest(list: { any }, shooter: Instance?, startTime: number, window: number): number?
	local best, bestGap = nil, window
	for index, record in list do
		if record.shooter == shooter and not record.confirmed then
			local gap = math.abs(record.startTime - startTime)
			if gap <= bestGap then
				best, bestGap = index, gap
			end
		end
	end
	return best
end

local function removeAt<T>(list: { T }, index: number)
	list[index] = list[#list]
	list[#list] = nil
end

local function queueImpact(self: ProjectileVisuals, impact: Impact)
	local queue = if impact.confirmed then self._confirmedQueue else self._predictedQueue
	table.insert(queue, impact)
	if #queue > self._maxImpacts then
		table.remove(queue, 1)
		self._dropped += 1
	end
end

local function predictImpact(self: ProjectileVisuals, visual: Visual, now: number)
	local projectile = visual.projectile
	if projectile.ended == "hit" and now - (visual.startTime + projectile.time) <= self._impactLifetime then
		queueImpact(self, {
			shooter = visual.shooter,
			startTime = visual.startTime,
			position = projectile.position,
			normal = visual.normal,
			confirmed = false,
			part = nil,
			expires = 0,
		})
	end
end

function ProjectileVisuals.spawn(self: ProjectileVisuals, shot: Shot): Visual?
	if self._destroyed then
		return nil
	end
	local isLocal = shot.isLocal == true
	local limit = if isLocal then self._maxVisuals else scaled(self._maxVisuals, self:density())
	if #self._visuals >= limit then
		self._culled += 1
		return nil
	end
	local exclude = table.clone(self._exclude)
	local shooter = shot.shooter
	if shooter then
		local character = if shooter:IsA("Player") then (shooter :: Player).Character else shooter
		if character then
			table.insert(exclude, character)
		end
	end
	local params = RaycastParams.new()
	params.ExcludeInstances = exclude
	local onHit = self._onHit
	local visual: Visual = {
		shooter = shooter,
		startTime = shot.startTime,
		isLocal = isLocal,
		projectile = nil :: any,
		part = nil :: any,
		normal = nil,
	}
	local projectile = Projectile.new({
		config = shot.config,
		origin = shot.origin,
		direction = shot.direction,
		params = params,
		onHit = function(result: RaycastResult, current: Projectile.Projectile): Projectile.HitResponse?
			visual.normal = result.Normal
			if onHit then
				return onHit(result, current)
			end
			return "stop"
		end,
	})
	visual.projectile = projectile
	local now = self._clock()
	if not projectile:advanceTo(now - shot.startTime) then
		predictImpact(self, visual, now)
		return nil
	end
	local part = self._tracers:acquire() :: BasePart?
	if part == nil then
		self._culled += 1
		return nil
	end
	visual.part = part
	part.CFrame = tracerFrame(self, projectile)
	part.Parent = self.container
	table.insert(self._visuals, visual)
	return visual
end

function ProjectileVisuals.confirm(
	self: ProjectileVisuals,
	shooter: Instance?,
	startTime: number,
	position: Vector3,
	normal: Vector3?,
	ended: boolean?
): boolean
	if self._destroyed then
		return false
	end
	local stops = ended ~= false
	local found = false
	local index = nearest(self._visuals, shooter, startTime, self._matchWindow)
	if index and stops then
		local visual = self._visuals[index]
		removeAt(self._visuals, index)
		visual.projectile:stop()
		self._tracers:release(visual.part)
		found = true
	elseif index then
		found = true
	end
	if stops then
		local pending = nearest(self._predictedQueue, shooter, startTime, self._matchWindow)
		if pending then
			table.remove(self._predictedQueue, pending)
			found = true
		end
		local shown = nearest(self._impacts, shooter, startTime, self._matchWindow)
		if shown then
			local impact = self._impacts[shown]
			removeAt(self._impacts, shown)
			if impact.part then
				self._impactPool:release(impact.part)
			end
			found = true
		end
	end
	queueImpact(self, {
		shooter = shooter,
		startTime = startTime,
		position = position,
		normal = normal,
		confirmed = true,
		part = nil,
		expires = 0,
	})
	return found
end

local function showImpact(self: ProjectileVisuals, impact: Impact, now: number): boolean
	local part = self._impactPool:acquire() :: BasePart?
	if part == nil then
		return false
	end
	local normal = impact.normal
	part.CFrame = if normal and normal.Magnitude > 0
		then CFrame.lookAt(impact.position, impact.position + normal)
		else CFrame.new(impact.position)
	part.Parent = self.container
	impact.part = part
	impact.expires = now + self._impactLifetime
	table.insert(self._impacts, impact)
	local onImpact = self._onImpact
	if onImpact then
		onImpact(part, impact.position, normal, impact.confirmed)
	end
	return true
end

function ProjectileVisuals.update(self: ProjectileVisuals, at: number?)
	if self._destroyed then
		return
	end
	local now = at or self._clock()
	local impacts = self._impacts
	local index = 1
	while index <= #impacts do
		local impact = impacts[index]
		if now >= impact.expires then
			removeAt(impacts, index)
			if impact.part then
				self._impactPool:release(impact.part)
			end
		else
			index += 1
		end
	end
	local visuals = self._visuals
	local parts, frames = self._parts, self._frames
	table.clear(parts)
	table.clear(frames)
	index = 1
	while index <= #visuals do
		local visual = visuals[index]
		local projectile = visual.projectile
		if projectile:advanceTo(now - visual.startTime) then
			table.insert(parts, visual.part)
			table.insert(frames, tracerFrame(self, projectile))
			index += 1
		else
			removeAt(visuals, index)
			self._tracers:release(visual.part)
			predictImpact(self, visual, now)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local budget = scaled(self._impactsPerFrame, self:density())
	local confirmed = self._confirmedQueue
	while budget > 0 and #confirmed > 0 do
		local impact = table.remove(confirmed, 1) :: Impact
		if not showImpact(self, impact, now) then
			self._dropped += 1
		end
		budget -= 1
	end
	local queued = self._predictedQueue
	self._predictedQueue = {}
	for _, impact in queued do
		if budget > 0 and showImpact(self, impact, now) then
			budget -= 1
		else
			self._dropped += 1
		end
	end
end

function ProjectileVisuals.start(self: ProjectileVisuals)
	if self._destroyed or self._connection then
		return
	end
	self._connection = RunService.PreRender:Connect(function()
		self:update()
	end)
end

function ProjectileVisuals.stats(self: ProjectileVisuals): Stats
	return {
		live = #self._visuals,
		impacts = #self._impacts,
		pending = #self._confirmedQueue + #self._predictedQueue,
		culled = self._culled,
		droppedImpacts = self._dropped,
		tracers = self._tracers:stats(),
		impactPool = self._impactPool:stats(),
	}
end

function ProjectileVisuals.destroy(self: ProjectileVisuals)
	if self._destroyed then
		return
	end
	self._destroyed = true
	local connection = self._connection
	if connection then
		connection:Disconnect()
		self._connection = nil
	end
	for _, visual in self._visuals do
		visual.projectile:stop()
		self._tracers:release(visual.part)
	end
	for _, impact in self._impacts do
		if impact.part then
			self._impactPool:release(impact.part)
		end
	end
	table.clear(self._visuals)
	table.clear(self._impacts)
	table.clear(self._confirmedQueue)
	table.clear(self._predictedQueue)
	table.clear(self._parts)
	table.clear(self._frames)
	self._tracers:destroy()
	self._impactPool:destroy()
	self.container:Destroy()
end

return ProjectileVisuals
