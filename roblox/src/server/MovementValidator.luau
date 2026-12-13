--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

export type Action = "ok" | "correct" | "flag"

export type Decision = {
	action: Action,
	reason: string?,
	score: number,
	position: Vector3?,
}

export type Context = {
	maxSpeed: number?,
	jumpHeight: number?,
	grounded: boolean?,
	seated: boolean?,
	carrySpeed: number?,
	exempt: boolean?,
}

export type Grant = {
	duration: number,
	speed: number?,
	vertical: boolean?,
}

export type Options = {
	walkSpeed: number?,
	jumpHeight: number?,
	gravity: number?,
	speedTolerance: number?,
	burstSeconds: number?,
	positionSlack: number?,
	verticalSlack: number?,
	airSlack: number?,
	snapDistance: number?,
	obstructionScore: number?,
	correctScore: number?,
	flagScore: number?,
	maxSampleScore: number?,
	decayPerSecond: number?,
	correctionGrace: number?,
	teleportGrace: number?,
	grantPadding: number?,
	vehicleSpeed: number?,
	maxCarrySpeed: number?,
	obstructed: ((from: Vector3, to: Vector3) -> boolean)?,
	clock: (() -> number)?,
}

export type StartOptions = {
	interval: number?,
	groundMargin: number?,
	speedOf: ((player: Player) -> number?)?,
	exempt: ((player: Player, character: Model) -> boolean)?,
	onDecision: ((player: Player, decision: Decision) -> ())?,
}

type ActiveGrant = { expires: number, speed: number, vertical: boolean }

type Track = {
	time: number,
	position: Vector3,
	credit: number,
	score: number,
	flagged: boolean,
	airBaseY: number,
	airSince: number,
	grants: { ActiveGrant },
	pending: Vector3?,
	pendingUntil: number,
	pendingCorrects: boolean,
}

local MovementValidator = {}
MovementValidator.__index = MovementValidator

export type MovementValidator = typeof(setmetatable(
	{} :: {
		walkSpeed: number,
		jumpHeight: number,
		gravity: number,
		speedTolerance: number,
		burstSeconds: number,
		positionSlack: number,
		verticalSlack: number,
		airSlack: number,
		snapDistance: number,
		obstructionScore: number,
		correctScore: number,
		flagScore: number,
		maxSampleScore: number,
		decayPerSecond: number,
		correctionGrace: number,
		teleportGrace: number,
		grantPadding: number,
		vehicleSpeed: number?,
		maxCarrySpeed: number,
		_obstructed: ((from: Vector3, to: Vector3) -> boolean)?,
		_clock: () -> number,
		_tracks: { [any]: Track },
		_characters: { [Player]: Model },
		_connections: { RBXScriptConnection },
	},
	MovementValidator
))

local WARN_INTERVAL = 10

local function finiteNumber(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function nonNegative(value: number?): number
	if value == nil or not finiteNumber(value) then
		return 0
	end
	return math.max(value, 0)
end

local function finite(value: Vector3): boolean
	return finiteNumber(value.X) and finiteNumber(value.Y) and finiteNumber(value.Z)
end

local function horizontal(value: Vector3): number
	return Vector3.new(value.X, 0, value.Z).Magnitude
end

function MovementValidator.new(options: Options?): MovementValidator
	local opts: Options = options or {}
	local walkSpeed = opts.walkSpeed or 16
	local self = setmetatable({
		walkSpeed = walkSpeed,
		jumpHeight = opts.jumpHeight or 7.2,
		gravity = opts.gravity or 196.2,
		speedTolerance = opts.speedTolerance or 0.15,
		burstSeconds = opts.burstSeconds or 1.5,
		positionSlack = opts.positionSlack or 2,
		verticalSlack = opts.verticalSlack or 3,
		airSlack = opts.airSlack or 0.5,
		snapDistance = opts.snapDistance or 10,
		obstructionScore = opts.obstructionScore or 10,
		correctScore = opts.correctScore or 20,
		flagScore = opts.flagScore or 120,
		maxSampleScore = opts.maxSampleScore or 30,
		decayPerSecond = opts.decayPerSecond or 2,
		correctionGrace = opts.correctionGrace or 0.5,
		teleportGrace = opts.teleportGrace or 1,
		grantPadding = opts.grantPadding or 0.5,
		vehicleSpeed = opts.vehicleSpeed,
		maxCarrySpeed = opts.maxCarrySpeed or walkSpeed * 4,
		_obstructed = opts.obstructed,
		_clock = opts.clock or os.clock,
		_tracks = {},
		_characters = {},
		_connections = {},
	}, MovementValidator)
	assert(self.walkSpeed >= 0 and self.gravity > 0 and self.jumpHeight >= 0, "invalid movement limits")
	assert(self.maxCarrySpeed >= 0 and finiteNumber(self.maxCarrySpeed), "maxCarrySpeed must be a finite number >= 0")
	assert(self.maxSampleScore < self.flagScore, "one sample must not be able to flag")
	assert(self.correctScore <= self.flagScore, "correctScore must not exceed flagScore")
	return self
end

function MovementValidator._rebaseAir(_self: MovementValidator, track: Track, time: number, position: Vector3)
	track.airBaseY = position.Y
	track.airSince = time
end

function MovementValidator._riseAllowance(self: MovementValidator, elapsed: number, height: number): number
	local gravity = self.gravity
	local launch = math.sqrt(2 * gravity * height)
	local apex = launch / gravity
	local low = math.max(elapsed - self.airSlack, 0)
	local high = elapsed + self.airSlack
	if high <= apex then
		return launch * high - 0.5 * gravity * high * high
	elseif low >= apex then
		return launch * low - 0.5 * gravity * low * low
	end
	return height
end

function MovementValidator._decision(_self: MovementValidator, track: Track, action: Action, reason: string?): Decision
	return {
		action = action,
		reason = reason,
		score = track.score,
		position = if action ~= "ok" then track.position else nil,
	}
end

function MovementValidator._violate(
	self: MovementValidator,
	track: Track,
	time: number,
	position: Vector3,
	amount: number,
	reason: string,
	snap: boolean
): Decision
	track.score += math.min(amount, self.maxSampleScore)
	local action: Action = "ok"
	if snap or amount > self.snapDistance or track.score >= self.correctScore then
		action = "correct"
		track.credit = 0
		track.pending = track.position
		track.pendingUntil = time + self.correctionGrace
		track.pendingCorrects = true
	else
		track.position = position
	end
	if track.score >= self.flagScore and not track.flagged then
		track.flagged = true
		action = "flag"
	end
	return self:_decision(track, action, reason)
end

function MovementValidator.reset(self: MovementValidator, key: any, time: number, position: Vector3)
	local previous = self._tracks[key]
	local track: Track = {
		time = time,
		position = position,
		credit = 0,
		score = if previous then previous.score else 0,
		flagged = if previous then previous.flagged else false,
		airBaseY = position.Y,
		airSince = time,
		grants = {},
		pending = nil,
		pendingUntil = 0,
		pendingCorrects = false,
	}
	self._tracks[key] = track
end

function MovementValidator.teleported(self: MovementValidator, key: any, time: number, position: Vector3)
	local track = self._tracks[key]
	if track == nil then
		self:reset(key, time, position)
		return
	end
	track.position = position
	track.credit = math.huge
	track.pending = position
	track.pendingUntil = time + self.teleportGrace
	track.pendingCorrects = false
	self:_rebaseAir(track, time, position)
end

function MovementValidator.grant(self: MovementValidator, key: any, time: number, grant: Grant)
	local track = self._tracks[key]
	assert(grant.duration > 0, "grant duration must be positive")
	if track == nil then
		return
	end
	table.insert(track.grants, {
		expires = time + grant.duration + self.grantPadding,
		speed = nonNegative(grant.speed),
		vertical = grant.vertical == true,
	})
	if grant.vertical then
		self:_rebaseAir(track, time, track.position)
	end
end

function MovementValidator.observe(
	self: MovementValidator,
	key: any,
	time: number,
	position: Vector3,
	context: Context?
): Decision
	local ctx: Context = context or {}
	local track = self._tracks[key]
	if track == nil then
		self:reset(key, time, position)
		return self:_decision(self._tracks[key], "ok", nil)
	end
	local elapsed = time - track.time
	if not (elapsed > 0) then
		return self:_decision(track, "ok", nil)
	end
	track.time = time
	track.score = math.max(track.score - self.decayPerSecond * elapsed, 0)
	if track.flagged and track.score < self.flagScore / 2 then
		track.flagged = false
	end
	if not finite(position) then
		return self:_violate(track, time, track.position, self.maxSampleScore, "invalid position", true)
	end

	local extraSpeed = 0
	local verticalGrant = false
	for index = #track.grants, 1, -1 do
		local active = track.grants[index]
		if active.expires < time then
			table.remove(track.grants, index)
		else
			extraSpeed += active.speed
			verticalGrant = verticalGrant or active.vertical
		end
	end

	local pending = track.pending
	if pending then
		if time <= track.pendingUntil and (position - pending).Magnitude > self.snapDistance then
			if track.pendingCorrects then
				return self:_decision(track, "correct", "correcting")
			end
			return self:_decision(track, "ok", "awaiting teleport")
		end
		track.pending = nil
	end

	local seated = ctx.seated == true
	if ctx.exempt or (seated and self.vehicleSpeed == nil) then
		track.position = position
		track.credit = 0
		self:_rebaseAir(track, time, position)
		return self:_decision(track, "ok", nil)
	end

	local base = if seated
		then self.vehicleSpeed :: number
		elseif ctx.maxSpeed ~= nil then nonNegative(ctx.maxSpeed)
		else self.walkSpeed
	local carry = math.min(nonNegative(ctx.carrySpeed), self.maxCarrySpeed)
	local limit = base * (1 + self.speedTolerance) + extraSpeed + carry
	local banked = math.min(track.credit, limit * self.burstSeconds)
	local remaining = banked + limit * elapsed - horizontal(position - track.position)
	local overflow = math.max(-remaining - self.positionSlack, 0)
	track.credit = math.max(remaining, -self.positionSlack)
	local reason = "speed"

	local excess = -math.huge
	if not verticalGrant and not seated then
		local jumpHeight = ctx.jumpHeight or self.jumpHeight
		local airTime = time - track.airSince + self.airSlack
		local fall = track.airBaseY - position.Y - 0.5 * self.gravity * airTime * airTime
		local rise = if ctx.grounded == false
			then position.Y - track.airBaseY - self:_riseAllowance(time - track.airSince, jumpHeight)
			else position.Y - track.position.Y - jumpHeight - limit * elapsed
		excess = math.max(rise, fall) - self.verticalSlack
		if excess > overflow then
			overflow = excess
			reason = "vertical"
		end
	end
	if (ctx.grounded ~= false or verticalGrant or seated) and excess <= 0 then
		self:_rebaseAir(track, time, position)
	end

	if overflow > 0 then
		return self:_violate(track, time, position, overflow, reason, false)
	end
	local obstructed = self._obstructed
	if obstructed and obstructed(track.position, position) then
		return self:_violate(track, time, position, self.obstructionScore, "obstructed", true)
	end
	track.position = position
	return self:_decision(track, "ok", nil)
end

function MovementValidator.scoreOf(self: MovementValidator, key: any): number
	local track = self._tracks[key]
	return if track then track.score else 0
end

function MovementValidator.forget(self: MovementValidator, key: any)
	self._tracks[key] = nil
	if typeof(key) == "Instance" and key:IsA("Player") then
		self._characters[key :: Player] = nil
	end
end

local function rootOf(character: Model?): (BasePart?, Humanoid?)
	if character == nil then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return nil, nil
	end
	return root :: BasePart, humanoid
end

function MovementValidator.staticObstruction(geometry: { Instance }): (from: Vector3, to: Vector3) -> boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = geometry
	params.RespectCanCollide = true
	return function(from: Vector3, to: Vector3): boolean
		local hit = workspace:Raycast(from, to - from, params)
		return hit ~= nil and hit.Instance:IsA("BasePart") and (hit.Instance :: BasePart).Anchored
	end
end

function MovementValidator.teleportCharacter(self: MovementValidator, player: Player, destination: CFrame)
	local character = player.Character
	local root = rootOf(character)
	if character == nil or root == nil then
		return
	end
	character:PivotTo(destination * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	local now = self._clock()
	if self._characters[player] ~= character then
		self._characters[player] = character
		self:reset(player, now, destination.Position)
	end
	self:teleported(player, now, destination.Position)
end

function MovementValidator.start(self: MovementValidator, options: StartOptions?)
	local opts: StartOptions = options or {}
	local interval = opts.interval or 0.1
	local groundMargin = opts.groundMargin or 2
	local lastWarn: { [Player]: number } = {}
	local onDecision = opts.onDecision
		or function(player: Player, decision: Decision)
			local character = player.Character
			local root = rootOf(character)
			local target = decision.position
			if decision.action ~= "ok" and character and root and target then
				character:PivotTo(
					CFrame.new(target) * root.CFrame.Rotation * root.CFrame:ToObjectSpace(character:GetPivot())
				)
				root.AssemblyLinearVelocity = Vector3.zero
			end
			if decision.action == "flag" then
				local now = os.clock()
				if (lastWarn[player] or -math.huge) + WARN_INTERVAL <= now then
					lastWarn[player] = now
					warn(
						string.format(
							"[MovementValidator] %s (%d) flagged: %s, score %.0f",
							player.Name,
							player.UserId,
							tostring(decision.reason),
							decision.score
						)
					)
				end
			end
		end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local accumulated = 0

	local function sample(player: Player, now: number)
		local character = player.Character
		local root, humanoid = rootOf(character)
		if character == nil or root == nil or humanoid == nil or humanoid.Health <= 0 then
			return
		end
		local position = root.Position
		if self._characters[player] ~= character then
			self._characters[player] = character
			self:reset(player, now, position)
			return
		end
		params.FilterDescendantsInstances = { character }
		local probe = root.Size.Y / 2 + math.max(humanoid.HipHeight, 2) + groundMargin
		local hit = workspace:Raycast(position, Vector3.new(0, -probe, 0), params)
		local carrySpeed = 0
		if hit and hit.Instance:IsA("BasePart") then
			local velocity = (hit.Instance :: BasePart).AssemblyLinearVelocity
			carrySpeed = if typeof(velocity) == "Vector3" then horizontal(velocity) else 0
		end
		local decision = self:observe(player, now, position, {
			maxSpeed = if opts.speedOf then opts.speedOf(player) else nil,
			grounded = hit ~= nil,
			seated = humanoid.SeatPart ~= nil,
			carrySpeed = carrySpeed,
			exempt = if opts.exempt then opts.exempt(player, character) else false,
		})
		if decision.action ~= "ok" then
			onDecision(player, decision)
		end
	end

	table.insert(self._connections, (RunService.Heartbeat:Connect(function(deltaTime: number)
		accumulated += deltaTime
		if accumulated < interval then
			return
		end
		accumulated = 0
		local now = self._clock()
		for _, player in Players:GetPlayers() do
			sample(player, now)
		end
	end)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self:forget(player)
		lastWarn[player] = nil
	end)))
end

function MovementValidator.destroy(self: MovementValidator)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	table.clear(self._tracks)
	table.clear(self._characters)
end

return MovementValidator
