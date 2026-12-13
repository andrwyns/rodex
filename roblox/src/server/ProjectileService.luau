--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Projectile = require(ReplicatedStorage.Shared.Projectile)
local Validate = require(ReplicatedStorage.Shared.Validate)
local RemoteGuard = require(script.Parent.RemoteGuard)

export type Weapon = {
	damage: number,
	cooldown: number,
	projectile: Projectile.Config,
}

export type Options = {
	weapons: { [string]: Weapon },
	clock: (() -> number)?,
	originTolerance: number?,
	maxRewind: number?,
	filter: { Instance }?,
	canDamage: ((attacker: Model, target: Model) -> boolean)?,
	takeAmmo: ((attacker: Instance, weaponName: string) -> boolean)?,
	onHit: ((attacker: Instance, target: Model, shot: any) -> ())?,
	onError: ((err: any, shot: any) -> ())?,
	replicate: (RemoteEvent | UnreliableRemoteEvent)?,
}

export type Shot = {
	weapon: string,
	attacker: Instance,
	character: Model,
	origin: Vector3,
	direction: Vector3,
	startTime: number,
	projectile: Projectile.Projectile,
	hits: { [Model]: boolean },
}

local UNIT_TOLERANCE = 1e-3
local NAME_PATTERN = "^[%w_]+$"

local finiteVector = Validate.vector3()
local finiteNumber = Validate.number()

local ProjectileService = {}
ProjectileService.__index = ProjectileService

export type ProjectileService = typeof(setmetatable(
	{} :: {
		_weapons: { [string]: Weapon },
		_clock: () -> number,
		_originTolerance: number,
		_maxRewind: number,
		_filter: { Instance },
		_canDamage: (attacker: Model, target: Model) -> boolean,
		_takeAmmo: ((attacker: Instance, weaponName: string) -> boolean)?,
		_onHit: ((attacker: Instance, target: Model, shot: any) -> ())?,
		_onError: (err: any, shot: any) -> (),
		_replicate: (RemoteEvent | UnreliableRemoteEvent)?,
		_lastUsed: { [Instance]: { [string]: number } },
		_connections: { RBXScriptConnection },
		active: { Shot },
	},
	ProjectileService
))

local function characterOf(attacker: Instance): Model?
	if attacker:IsA("Player") then
		return (attacker :: Player).Character
	end
	return if attacker:IsA("Model") then attacker :: Model else nil
end

local function reportError(err: any, shot: any)
	warn("[ProjectileService] " .. tostring(shot.weapon) .. " hit callback failed: " .. tostring(err))
end

local function targetOf(part: Instance): (Model?, Humanoid?)
	local model = part:FindFirstAncestorOfClass("Model")
	while model ~= nil do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			return model, humanoid
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil, nil
end

local function livingHumanoid(model: Instance?): Humanoid?
	if model == nil then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

function ProjectileService.new(options: Options): ProjectileService
	for name, weapon in options.weapons do
		assert(string.find(name, NAME_PATTERN) ~= nil, name .. ": weapon names must match " .. NAME_PATTERN)
		assert(weapon.damage >= 0 and weapon.damage == weapon.damage, name .. ": damage must be a non-negative number")
		assert(weapon.cooldown >= 0, name .. ": cooldown must not be negative")
		Projectile.validate(weapon.projectile)
	end
	return setmetatable({
		_weapons = options.weapons,
		_clock = options.clock or function()
			return workspace:GetServerTimeNow()
		end,
		_originTolerance = options.originTolerance or 4,
		_maxRewind = options.maxRewind or 0.2,
		_filter = options.filter or {},
		_canDamage = options.canDamage or function()
			return true
		end,
		_takeAmmo = options.takeAmmo,
		_onHit = options.onHit,
		_onError = options.onError or reportError,
		_replicate = options.replicate,
		_lastUsed = {},
		_connections = {},
		active = {},
	}, ProjectileService)
end

function ProjectileService._respond(self: ProjectileService, shot: Shot, result: RaycastResult): Projectile.HitResponse
	local model, humanoid = targetOf(result.Instance)
	if model == nil or humanoid == nil then
		return "stop"
	end
	if shot.hits[model] or humanoid.Health <= 0 then
		return "pass"
	end
	shot.hits[model] = true
	local ok, response = pcall(function(): Projectile.HitResponse
		if not self._canDamage(shot.character, model) then
			return "pass"
		end
		humanoid:TakeDamage(self._weapons[shot.weapon].damage)
		if self._onHit then
			self._onHit(shot.attacker, model, shot)
		end
		return "pierce"
	end)
	if not ok then
		pcall(self._onError, response, shot)
		return "stop"
	end
	return response
end

function ProjectileService.fire(
	self: ProjectileService,
	attacker: Instance,
	weaponName: string,
	origin: Vector3,
	direction: Vector3,
	fireTime: number?
): (Shot?, string?)
	local weapon = self._weapons[weaponName]
	if weapon == nil then
		return nil, "unknown weapon"
	end
	if not (finiteVector(origin) and finiteVector(direction)) then
		return nil, "invalid vector"
	end
	if math.abs(direction.Magnitude - 1) > UNIT_TOLERANCE then
		return nil, "direction not unit"
	end
	if fireTime ~= nil and not finiteNumber(fireTime) then
		return nil, "invalid time"
	end
	local character = characterOf(attacker)
	local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if character == nil or root == nil or livingHumanoid(character) == nil then
		return nil, "not alive"
	end
	if (origin - root.Position).Magnitude > self._originTolerance then
		return nil, "origin too far"
	end
	local exclude = table.clone(self._filter)
	table.insert(exclude, character)
	local check = RaycastParams.new()
	check.ExcludeInstances = exclude
	if workspace:Raycast(root.Position, origin - root.Position, check) then
		return nil, "origin obstructed"
	end
	local now = self._clock()
	local used = self._lastUsed[attacker]
	local last = used and used[weaponName]
	if last and now - last < weapon.cooldown then
		return nil, "cooldown"
	end
	if self._takeAmmo and not self._takeAmmo(attacker, weaponName) then
		return nil, "no ammo"
	end
	if used == nil then
		used = {}
		self._lastUsed[attacker] = used
	end
	used[weaponName] = now
	local startTime = if fireTime then math.clamp(fireTime, now - self._maxRewind, now) else now
	local params = RaycastParams.new()
	params.ExcludeInstances = table.clone(exclude)
	local shot: Shot
	local projectile = Projectile.new({
		config = weapon.projectile,
		origin = origin,
		direction = direction,
		params = params,
		onHit = function(result: RaycastResult)
			return self:_respond(shot, result)
		end,
	})
	shot = {
		weapon = weaponName,
		attacker = attacker,
		character = character,
		origin = origin,
		direction = direction,
		startTime = startTime,
		projectile = projectile,
		hits = {},
	}
	if self._replicate then
		self._replicate:FireAllClients(attacker, weaponName, origin, direction, startTime)
	end
	if projectile:advanceTo(now - startTime) then
		table.insert(self.active, shot)
	end
	return shot, nil
end

function ProjectileService.update(self: ProjectileService, now: number?)
	local time = now or self._clock()
	local active = self.active
	local index = 1
	while index <= #active do
		local shot = active[index]
		if shot.projectile:advanceTo(time - shot.startTime) then
			index += 1
		else
			active[index] = active[#active]
			active[#active] = nil
		end
	end
end

function ProjectileService.listen(
	self: ProjectileService,
	guard: RemoteGuard.RemoteGuard,
	remote: RemoteEvent,
	rate: { capacity: number, refillPerSecond: number }?
): RBXScriptConnection
	return guard:onEvent(remote, {
		args = {
			Validate.string({ maxLength = 32, pattern = NAME_PATTERN }),
			Validate.vector3(),
			Validate.vector3({ maxMagnitude = 1 + UNIT_TOLERANCE }),
			Validate.optional(Validate.number()),
		},
		rate = rate or { capacity = 20, refillPerSecond = 15 },
	}, function(player: Player, weaponName: string, origin: Vector3, direction: Vector3, fireTime: number?)
		self:fire(player, weaponName, origin, direction, fireTime)
	end)
end

function ProjectileService.start(self: ProjectileService)
	table.insert(self._connections, (RunService.Heartbeat:Connect(function()
		self:update()
	end)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self:forget(player)
	end)))
end

function ProjectileService.forget(self: ProjectileService, attacker: Instance)
	self._lastUsed[attacker] = nil
end

function ProjectileService.destroy(self: ProjectileService)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	for _, shot in self.active do
		shot.projectile:stop()
	end
	table.clear(self.active)
	table.clear(self._lastUsed)
end

return ProjectileService
