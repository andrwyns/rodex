--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StateMachine = require(ReplicatedStorage.Shared.StateMachine)
local NpcCrowd = require(script.Parent.NpcCrowd)

export type State = "Patrol" | "Chase" | "Attack" | "Wait" | "Search" | "Return" | "Flee"

export type Config = {
	tickRate: number?,
	sightRange: number?,
	fieldOfView: number?,
	loseRange: number?,
	hearingRange: number?,
	memory: number?,
	attackRange: number?,
	attackCooldown: number?,
	leashRange: number?,
	homeRadius: number?,
	arriveRadius: number?,
	threatHalfLife: number?,
	sightThreat: number?,
	hearThreat: number?,
	alertThreat: number?,
	distanceWeight: number?,
	switchRatio: number?,
	searchTime: number?,
	fleeHealth: number?,
	fleeDistance: number?,
	patrol: { Vector3 }?,
	lineOfSight: ((from: Vector3, to: Vector3, target: any) -> boolean)?,
	slots: NpcCrowd.AttackSlots?,
	engageRange: number?,
	waitRadius: number?,
	circleStep: number?,
	separationRadius: number?,
	separationOffset: number?,
}

export type Body = {
	position: Vector3,
	look: Vector3,
	health: number?,
	maxHealth: number?,
	neighbors: { Vector3 }?,
}

export type Candidate = {
	id: any,
	position: Vector3,
}

export type Decision = {
	state: State,
	target: any?,
	targetPosition: Vector3?,
	moveTo: Vector3?,
	attack: boolean,
	reason: string,
}

type Memory = { position: Vector3, time: number, visible: boolean }

type Resolved = {
	interval: number,
	sightRange: number,
	cosHalfFov: number,
	loseRange: number,
	hearingRange: number,
	memory: number,
	attackRange: number,
	attackCooldown: number,
	leashRange: number,
	homeRadius: number,
	arriveRadius: number,
	threatHalfLife: number,
	sightThreat: number,
	hearThreat: number,
	alertThreat: number,
	distanceWeight: number,
	switchRatio: number,
	searchTime: number,
	fleeHealth: number?,
	fleeDistance: number,
	patrol: { Vector3 },
	lineOfSight: ((from: Vector3, to: Vector3, target: any) -> boolean)?,
	slots: NpcCrowd.AttackSlots?,
	engageRange: number,
	waitRadius: number,
	circleStep: number,
	separationRadius: number,
	separationOffset: number,
}

local NpcBrain = {}
NpcBrain.__index = NpcBrain

export type NpcBrain = typeof(setmetatable(
	{} :: {
		home: Vector3,
		target: any?,
		reason: string,
		_config: Resolved,
		_machine: StateMachine.StateMachine,
		_holder: any,
		_position: Vector3,
		_look: Vector3,
		_body: Body?,
		_now: number,
		_lastTick: number?,
		_nextTick: number,
		_lastAttack: number,
		_patrolIndex: number,
		_threat: { [any]: number },
		_memory: { [any]: Memory },
		_sightings: { Candidate },
	},
	NpcBrain
))

local random = Random.new()

local function positive(value: number?, default: number, name: string): number
	local result = if value == nil then default else value
	assert(type(result) == "number" and result > 0 and result < math.huge, name .. " must be a positive finite number")
	return result
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function resolve(config: Config): Resolved
	local sightRange = positive(config.sightRange, 60, "sightRange")
	local attackRange = positive(config.attackRange, 5, "attackRange")
	local fieldOfView = positive(config.fieldOfView, 120, "fieldOfView")
	assert(fieldOfView <= 360, "fieldOfView must be at most 360 degrees")
	local loseRange = positive(config.loseRange, sightRange * 1.5, "loseRange")
	assert(loseRange >= sightRange, "loseRange must be at least sightRange")
	local switchRatio = positive(config.switchRatio, 1.3, "switchRatio")
	assert(switchRatio >= 1, "switchRatio must be at least 1")
	local fleeHealth = config.fleeHealth
	assert(fleeHealth == nil or (fleeHealth > 0 and fleeHealth < 1), "fleeHealth must be between 0 and 1")
	return {
		interval = 1 / positive(config.tickRate, 5, "tickRate"),
		sightRange = sightRange,
		cosHalfFov = math.cos(math.rad(fieldOfView / 2)),
		loseRange = loseRange,
		hearingRange = positive(config.hearingRange, 40, "hearingRange"),
		memory = positive(config.memory, 6, "memory"),
		attackRange = attackRange,
		attackCooldown = positive(config.attackCooldown, 1, "attackCooldown"),
		leashRange = positive(config.leashRange, 120, "leashRange"),
		homeRadius = positive(config.homeRadius, 4, "homeRadius"),
		arriveRadius = positive(config.arriveRadius, 3, "arriveRadius"),
		threatHalfLife = positive(config.threatHalfLife, 4, "threatHalfLife"),
		sightThreat = positive(config.sightThreat, 1, "sightThreat"),
		hearThreat = positive(config.hearThreat, 0.5, "hearThreat"),
		alertThreat = positive(config.alertThreat, config.hearThreat or 0.5, "alertThreat"),
		distanceWeight = positive(config.distanceWeight, 0.05, "distanceWeight"),
		switchRatio = switchRatio,
		searchTime = positive(config.searchTime, 5, "searchTime"),
		fleeHealth = fleeHealth,
		fleeDistance = positive(config.fleeDistance, 30, "fleeDistance"),
		patrol = config.patrol or {},
		lineOfSight = config.lineOfSight,
		slots = config.slots,
		engageRange = positive(config.engageRange, attackRange + 6, "engageRange"),
		waitRadius = positive(config.waitRadius, attackRange + 6, "waitRadius"),
		circleStep = positive(config.circleStep, 0.35, "circleStep"),
		separationRadius = positive(config.separationRadius, 4, "separationRadius"),
		separationOffset = positive(config.separationOffset, 3, "separationOffset"),
	}
end

local function dropSighting(self: NpcBrain, id: any)
	local sightings = self._sightings
	for index = #sightings, 1, -1 do
		if sightings[index].id == id then
			table.remove(sightings, index)
		end
	end
end

local function choose(self: NpcBrain): State
	return self:_choose()
end

local function dropAggro(self: NpcBrain)
	self:_setTarget(nil, "leash")
	table.clear(self._threat)
end

function NpcBrain.new(config: Config, home: Vector3, options: { phase: number?, now: number?, holder: any? }?): NpcBrain
	local resolved = resolve(config)
	local phase = if options and options.phase then options.phase else random:NextNumber()
	assert(phase >= 0 and phase <= 1, "phase must be between 0 and 1")
	local self = setmetatable({
		home = home,
		target = nil,
		reason = "spawned",
		_config = resolved,
		_machine = (nil :: any) :: StateMachine.StateMachine,
		_holder = nil :: any,
		_position = home,
		_look = Vector3.new(0, 0, -1),
		_body = nil :: Body?,
		_now = 0,
		_lastTick = nil :: number?,
		_nextTick = (if options and options.now then options.now else 0) + resolved.interval * phase,
		_lastAttack = -math.huge,
		_patrolIndex = 1,
		_threat = {},
		_memory = {},
		_sightings = {},
	}, NpcBrain)
	self._holder = if options and options.holder ~= nil then options.holder else self
	self._machine = StateMachine.new({
		Patrol = { update = choose },
		Chase = { update = choose },
		Attack = { update = choose },
		Wait = { update = choose },
		Search = { update = choose },
		Return = { enter = dropAggro, update = choose },
		Flee = { update = choose },
	}, "Patrol", self)
	return self
end

function NpcBrain.state(self: NpcBrain): State
	return self._machine.state :: State
end

function NpcBrain.due(self: NpcBrain, now: number): boolean
	if now < self._nextTick then
		return false
	end
	local nextTick = self._nextTick + self._config.interval
	self._nextTick = if nextTick > now then nextTick else now + self._config.interval
	return true
end

function NpcBrain.threat(self: NpcBrain, id: any): number
	return self._threat[id] or 0
end

function NpcBrain.remembers(self: NpcBrain, id: any): boolean
	return self._memory[id] ~= nil
end

function NpcBrain.addThreat(self: NpcBrain, id: any, amount: number, position: Vector3?)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	self._threat[id] = (self._threat[id] or 0) + amount
	if position then
		local memory = self._memory[id]
		if memory then
			memory.position = position
			memory.time = self._now
		else
			self._memory[id] = { position = position, time = self._now, visible = false }
		end
	end
end

function NpcBrain.hear(self: NpcBrain, id: any, position: Vector3, now: number, loudness: number?): boolean
	local reach = self._config.hearingRange * (loudness or 1)
	if (position - self._position).Magnitude > reach then
		return false
	end
	local memory = self._memory[id]
	if memory == nil then
		self._memory[id] = { position = position, time = now, visible = false }
	elseif not memory.visible then
		memory.position = position
		memory.time = now
	end
	self._threat[id] = math.max(self._threat[id] or 0, self._config.hearThreat)
	return true
end

function NpcBrain.alert(self: NpcBrain, id: any, position: Vector3, now: number, threat: number?): boolean
	local amount = threat or self._config.alertThreat
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return false
	end
	local memory = self._memory[id]
	if memory and (memory.visible or memory.time >= now) then
		return false
	end
	if memory then
		memory.position = position
		memory.time = now
	else
		self._memory[id] = { position = position, time = now, visible = false }
	end
	self._threat[id] = math.max(self._threat[id] or 0, amount)
	return true
end

function NpcBrain.takeSightings(self: NpcBrain): { Candidate }
	local sightings = self._sightings
	self._sightings = {}
	return sightings
end

function NpcBrain.forget(self: NpcBrain, id: any)
	dropSighting(self, id)
	self._memory[id] = nil
	self._threat[id] = nil
	if self.target == id then
		self:_setTarget(nil, "forgotten")
	end
end

function NpcBrain.release(self: NpcBrain)
	local slots = self._config.slots
	if slots then
		slots:release(self._holder)
	end
end

function NpcBrain._setTarget(self: NpcBrain, id: any?, reason: string)
	if id == self.target then
		return
	end
	self:release()
	self.target = id
	self.reason = reason
end

function NpcBrain._sees(self: NpcBrain, candidate: Candidate, engaged: boolean): boolean
	local config = self._config
	local offset = candidate.position - self._position
	local distance = offset.Magnitude
	if distance > (if engaged then config.loseRange else config.sightRange) then
		return false
	end
	if not engaged and distance > 1e-3 and self._look:Dot(offset / distance) < config.cosHalfFov then
		return false
	end
	local lineOfSight = config.lineOfSight
	return lineOfSight == nil or lineOfSight(self._position, candidate.position, candidate.id)
end

function NpcBrain._perceive(self: NpcBrain, now: number, dt: number, candidates: { Candidate })
	local config = self._config
	local state = self._machine.state
	local engagedState = state == "Chase" or state == "Attack" or state == "Wait"
	local present = {}
	for _, candidate in candidates do
		local id = candidate.id
		present[id] = true
		local memory = self._memory[id]
		if self:_sees(candidate, engagedState and id == self.target) then
			if memory == nil or not memory.visible then
				dropSighting(self, id)
				table.insert(self._sightings, { id = id, position = candidate.position })
			end
			if memory then
				memory.position = candidate.position
				memory.time = now
				memory.visible = true
			else
				self._memory[id] = { position = candidate.position, time = now, visible = true }
			end
			self._threat[id] = math.max(self._threat[id] or 0, config.sightThreat)
		elseif memory then
			memory.visible = false
		end
	end
	local decay = 0.5 ^ (dt / config.threatHalfLife)
	for id, memory in self._memory do
		if not present[id] or now - memory.time > config.memory then
			self:forget(id)
		elseif not memory.visible and self._threat[id] then
			self._threat[id] *= decay
		end
	end
	for id in self._threat do
		if self._memory[id] == nil then
			self._threat[id] = nil
		end
	end
end

function NpcBrain._select(self: NpcBrain): any?
	local config = self._config
	local current = self.target
	local best, bestScore, currentScore = nil, 0, 0
	for id, threat in self._threat do
		local memory = self._memory[id]
		if memory then
			local score = threat / (1 + config.distanceWeight * (memory.position - self._position).Magnitude)
			if id == current then
				currentScore = score
			end
			if score > bestScore then
				best, bestScore = id, score
			end
		end
	end
	if
		current ~= nil
		and self._memory[current]
		and best ~= current
		and bestScore <= currentScore * config.switchRatio
	then
		return current
	end
	return best
end

function NpcBrain._choose(self: NpcBrain): State
	local config = self._config
	local state: string = self._machine.state
	local homeDistance = flat(self._position - self.home).Magnitude
	if state == "Return" and homeDistance > config.homeRadius then
		return "Return"
	end
	if homeDistance > config.leashRange then
		return "Return"
	end
	local target = self:_select()
	if target ~= self.target then
		self:_setTarget(target, if target == nil then "lost" elseif self.target == nil then "acquired" else "switched")
	end
	if target == nil then
		return "Patrol"
	end
	local memory = self._memory[target]
	local body = self._body
	local fleeHealth = config.fleeHealth
	if
		fleeHealth
		and body
		and body.health
		and body.maxHealth
		and body.maxHealth > 0
		and body.health / body.maxHealth <= fleeHealth
	then
		self:release()
		return "Flee"
	end
	if not memory.visible then
		self:release()
		if state == "Search" and self._machine.elapsed >= config.searchTime then
			self:forget(target)
			self.reason = "search timeout"
			return "Patrol"
		end
		return "Search"
	end
	local distance = (memory.position - self._position).Magnitude
	local slots = config.slots
	if slots then
		if distance > config.engageRange then
			slots:release(self._holder)
		elseif not slots:request(target, self._holder, self._now) then
			return "Wait"
		end
	end
	if distance <= config.attackRange then
		return "Attack"
	end
	return "Chase"
end

function NpcBrain._separated(self: NpcBrain, goal: Vector3): Vector3
	local body = self._body
	local neighbors = body and body.neighbors
	if neighbors == nil or #neighbors == 0 then
		return goal
	end
	local config = self._config
	return goal + NpcCrowd.separation(self._position, neighbors, config.separationRadius, config.separationOffset)
end

function NpcBrain._act(self: NpcBrain, now: number): Decision
	local config = self._config
	local state: State = self._machine.state :: any
	local target = self.target
	local memory = if target ~= nil then self._memory[target] else nil
	local targetPosition = if memory then memory.position else nil
	local decision: Decision = {
		state = state,
		target = target,
		targetPosition = targetPosition,
		moveTo = nil,
		attack = false,
		reason = self.reason,
	}
	if state == "Return" then
		decision.moveTo = self.home
	elseif state == "Patrol" then
		local patrol = config.patrol
		if #patrol > 0 then
			if flat(patrol[self._patrolIndex] - self._position).Magnitude <= config.arriveRadius then
				self._patrolIndex = self._patrolIndex % #patrol + 1
			end
			decision.moveTo = patrol[self._patrolIndex]
		elseif flat(self.home - self._position).Magnitude > config.homeRadius then
			decision.moveTo = self.home
		end
	elseif targetPosition == nil then
		return decision
	elseif state == "Chase" then
		local back = flat(self._position - targetPosition)
		local approach = math.min(config.attackRange * 0.75, back.Magnitude)
		local goal = if back.Magnitude > 1e-3 then targetPosition + back.Unit * approach else targetPosition
		decision.moveTo = self:_separated(goal)
	elseif state == "Wait" then
		decision.moveTo =
			self:_separated(NpcCrowd.waitPosition(targetPosition, self._position, config.waitRadius, config.circleStep))
	elseif state == "Attack" then
		if now - self._lastAttack >= config.attackCooldown then
			self._lastAttack = now
			decision.attack = true
		end
	elseif state == "Search" then
		if flat(targetPosition - self._position).Magnitude > config.arriveRadius then
			decision.moveTo = targetPosition
		end
	elseif state == "Flee" then
		local away = flat(self._position - targetPosition)
		local direction = if away.Magnitude > 1e-3 then away.Unit else flat(-self._look).Unit
		decision.moveTo = self._position + direction * config.fleeDistance
	end
	return decision
end

function NpcBrain.tick(self: NpcBrain, now: number, body: Body, candidates: { Candidate }): Decision
	local lastTick = self._lastTick
	local dt = if lastTick then math.max(now - lastTick, 0) else 0
	self._lastTick = now
	self._now = now
	self._body = body
	self._position = body.position
	local look = flat(body.look)
	if look.Magnitude > 1e-3 then
		self._look = look.Unit
	end
	self:_perceive(now, dt, candidates)
	self._machine:update(dt)
	return self:_act(now)
end

export type BindOptions = {
	targets: (() -> { Candidate })?,
	attack: ((npc: any, target: any, decision: Decision) -> ())?,
	combat: any?,
	move: string?,
	neighbors: ((npc: any) -> { Vector3 })?,
	alert: ((npc: any, sightings: { Candidate }, now: number) -> ())?,
	repathDistance: number?,
	repathInterval: number?,
	directRange: number?,
	clock: (() -> number)?,
}

local Binding = {}
Binding.__index = Binding

export type Binding = typeof(setmetatable(
	{} :: {
		brain: NpcBrain,
		npc: any,
		_options: BindOptions,
		_clock: () -> number,
		_goal: Vector3?,
		_walk: {}?,
		_walkedAt: number,
		_direct: boolean,
		_destroyed: boolean,
	},
	Binding
))

local function playerTargets(): { Candidate }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and humanoid.Health > 0 and root then
			table.insert(list, { id = character, position = root.Position })
		end
	end
	return list
end

function NpcBrain.bind(brain: NpcBrain, npc: any, options: BindOptions?): Binding
	local resolved: BindOptions = options or {}
	return setmetatable({
		brain = brain,
		npc = npc,
		_options = resolved,
		_clock = resolved.clock or function(): number
			return workspace:GetServerTimeNow()
		end,
		_goal = nil :: Vector3?,
		_walk = nil :: {}?,
		_walkedAt = -math.huge,
		_direct = false,
		_destroyed = false,
	}, Binding)
end

function Binding._moveTo(self: Binding, goal: Vector3, now: number, direct: boolean)
	local npc = self.npc
	local options = self._options
	local current = self._goal
	if direct then
		if
			self._direct
			and current ~= nil
			and (current - goal).Magnitude <= (options.repathDistance or 6)
			and now - self._walkedAt < 4
		then
			return
		end
		if self._walk ~= nil then
			self._walk = nil
			npc:stop()
		end
		self._goal = goal
		self._direct = true
		self._walkedAt = now
		npc.Humanoid:MoveTo(goal)
		return
	end
	if current ~= nil and not self._direct and (current - goal).Magnitude <= (options.repathDistance or 6) then
		if self._walk ~= nil or now - self._walkedAt < 2 or (goal - npc.Root.Position).Magnitude < 2 then
			return
		end
	elseif current ~= nil and now - self._walkedAt < (options.repathInterval or 0.5) then
		return
	end
	self._goal = goal
	self._direct = false
	self._walkedAt = now
	local token = {}
	self._walk = token
	task.spawn(function()
		npc:walkTo(goal)
		if self._walk == token then
			self._walk = nil
		end
	end)
end

function Binding._halt(self: Binding)
	if self._goal == nil then
		return
	end
	local npc = self.npc
	self._goal = nil
	self._walk = nil
	npc:stop()
	if self._direct then
		self._direct = false
		npc.Humanoid:MoveTo(npc.Root.Position)
	end
end

function Binding.step(self: Binding, now: number?): Decision?
	local npc = self.npc
	if self._destroyed then
		return nil
	end
	if npc.dead or npc._destroyed then
		self:destroy()
		return nil
	end
	local time = now or self._clock()
	local brain = self.brain
	if not brain:due(time) then
		return nil
	end
	local options = self._options
	local root = npc.Root :: BasePart
	local humanoid = npc.Humanoid :: Humanoid
	local decision = brain:tick(time, {
		position = root.Position,
		look = root.CFrame.LookVector,
		health = humanoid.Health,
		maxHealth = humanoid.MaxHealth,
		neighbors = if options.neighbors then options.neighbors(npc) else nil,
	}, if options.targets then options.targets() else playerTargets())
	local sightings = brain:takeSightings()
	if options.alert and #sightings > 0 then
		options.alert(npc, sightings, time)
	end
	local goal = decision.moveTo
	if goal then
		local direct = decision.state == "Chase"
			and options.directRange ~= nil
			and (goal - root.Position).Magnitude <= options.directRange
		self:_moveTo(goal, time, direct)
	else
		self:_halt()
	end
	local targetPosition = decision.targetPosition
	if decision.state == "Attack" and targetPosition then
		local facing = flat(targetPosition - root.Position)
		if facing.Magnitude > 1e-3 then
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-facing.X, -facing.Z), 0)
		end
	end
	if decision.attack and decision.target ~= nil then
		if options.attack then
			options.attack(npc, decision.target, decision)
		elseif options.combat then
			options.combat:tryAttack(npc.Model, options.move or "Attack")
		end
	end
	return decision
end

function Binding.destroy(self: Binding)
	if self._destroyed then
		return
	end
	self._destroyed = true
	self.brain:release()
	if not self.npc.dead and not self.npc._destroyed then
		self:_halt()
	end
end

return NpcBrain
