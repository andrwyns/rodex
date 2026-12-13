--!strict

export type Move = {
	damage: number,
	cooldown: number,
	size: Vector3,
	offset: CFrame,
}

export type Options = {
	moves: { [string]: Move },
	canDamage: ((attacker: Model, target: Model) -> boolean)?,
	clock: (() -> number)?,
	history: any?,
	maxRewind: number?,
	tolerance: number?,
}

local CombatHitbox = {}
CombatHitbox.__index = CombatHitbox

export type CombatHitbox = typeof(setmetatable(
	{} :: {
		_moves: { [string]: Move },
		_canDamage: (attacker: Model, target: Model) -> boolean,
		_clock: () -> number,
		_history: any?,
		_maxRewind: number,
		_tolerance: number,
		_lastUsed: { [any]: { [string]: number } },
	},
	CombatHitbox
))

export type Swing = {
	move: Move,
	character: Model,
	hits: { [Model]: boolean },
}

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

local function characterModel(part: Instance): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model ~= nil do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function characterOf(attacker: Instance): Model?
	if attacker:IsA("Player") then
		return (attacker :: Player).Character
	end
	return if attacker:IsA("Model") then attacker :: Model else nil
end

function CombatHitbox.new(options: Options): CombatHitbox
	for name, move in options.moves do
		assert(move.damage >= 0 and move.damage == move.damage, name .. ": damage must be a non-negative number")
		assert(move.cooldown >= 0, name .. ": cooldown must not be negative")
	end
	return setmetatable({
		_moves = options.moves,
		_canDamage = options.canDamage or function()
			return true
		end,
		_clock = options.clock or function()
			return workspace:GetServerTimeNow()
		end,
		_history = options.history,
		_maxRewind = options.maxRewind or 0.25,
		_tolerance = options.tolerance or 1,
		_lastUsed = {},
	}, CombatHitbox)
end

function CombatHitbox.query(
	cframe: CFrame,
	size: Vector3,
	exclude: { Instance },
	seen: { [Model]: boolean }?
): { Model }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local found: { [Model]: boolean } = {}
	local list: { Model } = {}
	for _, part in workspace:GetPartBoundsInBox(cframe, size, params) do
		local model = characterModel(part)
		if model and not found[model] and not (seen and seen[model]) and livingHumanoid(model) then
			found[model] = true
			table.insert(list, model)
		end
	end
	return list
end

function CombatHitbox.begin(self: CombatHitbox, attacker: Instance, moveName: string): (Swing?, string?)
	local move = self._moves[moveName]
	if move == nil then
		return nil, "unknown move"
	end
	local character = characterOf(attacker)
	if character == nil or livingHumanoid(character) == nil or character:FindFirstChild("HumanoidRootPart") == nil then
		return nil, "not alive"
	end
	local now = self._clock()
	local used = self._lastUsed[attacker]
	if used == nil then
		used = {}
		self._lastUsed[attacker] = used
	end
	local last = used[moveName]
	if last and now - last < move.cooldown then
		return nil, "cooldown"
	end
	used[moveName] = now
	return { move = move, character = character, hits = {} }, nil
end

function CombatHitbox.sample(self: CombatHitbox, swing: Swing): { Model }
	local character = swing.character
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or livingHumanoid(character) == nil then
		return {}
	end
	local hits = {}
	for _, target in CombatHitbox.query(root.CFrame * swing.move.offset, swing.move.size, { character }, swing.hits) do
		swing.hits[target] = true
		if self._canDamage(character, target) then
			local humanoid = livingHumanoid(target)
			if humanoid then
				humanoid:TakeDamage(swing.move.damage)
				table.insert(hits, target)
			end
		end
	end
	return hits
end

function CombatHitbox.tryAttack(self: CombatHitbox, attacker: Instance, moveName: string): (boolean, { Model } | string)
	local swing, reason = self:begin(attacker, moveName)
	if swing == nil then
		return false, reason :: string
	end
	return true, self:sample(swing)
end

function CombatHitbox.tryClaim(
	self: CombatHitbox,
	attacker: Instance,
	moveName: string,
	target: Model,
	viewTime: number
): (boolean, string?)
	local history = self._history
	assert(history ~= nil, "tryClaim needs a PositionHistory")
	if type(viewTime) ~= "number" or viewTime ~= viewTime then
		return false, "invalid time"
	end
	local now = self._clock()
	if viewTime > now or viewTime < now - self._maxRewind then
		return false, "time out of range"
	end
	if typeof(target) ~= "Instance" or not target:IsA("Model") or livingHumanoid(target) == nil then
		return false, "invalid target"
	end
	local character = characterOf(attacker)
	if character == nil or character == target then
		return false, "invalid target"
	end
	local attackerAt = history:at(character, viewTime)
	local targetAt = history:at(target, viewTime)
	if attackerAt == nil or targetAt == nil then
		return false, "no history"
	end
	local swing, reason = self:begin(attacker, moveName)
	if swing == nil then
		return false, reason
	end
	local move = swing.move
	local box = attackerAt * move.offset
	local localPoint = box:PointToObjectSpace(targetAt.Position)
	local half = move.size / 2
	local tolerance = self._tolerance
	if
		math.abs(localPoint.X) > half.X + tolerance
		or math.abs(localPoint.Y) > half.Y + tolerance
		or math.abs(localPoint.Z) > half.Z + tolerance
	then
		return false, "out of range"
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, target }
	if workspace:Raycast(attackerAt.Position, targetAt.Position - attackerAt.Position, params) then
		return false, "obstructed"
	end
	if not self._canDamage(character, target) then
		return false, "not allowed"
	end
	local humanoid = livingHumanoid(target)
	if humanoid == nil then
		return false, "invalid target"
	end
	humanoid:TakeDamage(move.damage)
	return true, nil
end

function CombatHitbox.forget(self: CombatHitbox, attacker: Instance)
	self._lastUsed[attacker] = nil
end

return CombatHitbox
