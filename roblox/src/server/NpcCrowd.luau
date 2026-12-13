--!strict

local NpcCrowd = {}

local AttackSlots = {}
AttackSlots.__index = AttackSlots

export type AttackSlots = typeof(setmetatable(
	{} :: {
		maxPerTarget: number,
		lease: number,
		_holders: { [any]: { target: any, expires: number } },
		_targets: { [any]: { [any]: true } },
	},
	AttackSlots
))

function NpcCrowd.slots(maxPerTarget: number, lease: number?): AttackSlots
	assert(
		type(maxPerTarget) == "number" and maxPerTarget >= 1 and maxPerTarget % 1 == 0,
		"maxPerTarget must be a positive integer"
	)
	local leaseTime = lease or 2
	assert(leaseTime > 0 and leaseTime < math.huge, "lease must be a positive finite number")
	return setmetatable({ maxPerTarget = maxPerTarget, lease = leaseTime, _holders = {}, _targets = {} }, AttackSlots)
end

function AttackSlots.release(self: AttackSlots, holder: any)
	local held = self._holders[holder]
	if held == nil then
		return
	end
	self._holders[holder] = nil
	local set = self._targets[held.target]
	if set then
		set[holder] = nil
		if next(set) == nil then
			self._targets[held.target] = nil
		end
	end
end

function AttackSlots._purge(self: AttackSlots, target: any, now: number)
	local set = self._targets[target]
	if set == nil then
		return
	end
	for holder in table.clone(set) do
		local held = self._holders[holder]
		if held == nil or held.expires < now then
			self:release(holder)
		end
	end
end

function AttackSlots.count(self: AttackSlots, target: any, now: number): number
	self:_purge(target, now)
	local count = 0
	local set: { [any]: true } = self._targets[target] or {}
	for _ in set do
		count += 1
	end
	return count
end

function AttackSlots.holds(self: AttackSlots, holder: any, target: any, now: number): boolean
	local held = self._holders[holder]
	return held ~= nil and held.target == target and held.expires >= now
end

function AttackSlots.request(self: AttackSlots, target: any, holder: any, now: number): boolean
	local held = self._holders[holder]
	if held and held.target == target and held.expires >= now then
		held.expires = now + self.lease
		return true
	end
	self:release(holder)
	if self:count(target, now) < self.maxPerTarget then
		self._holders[holder] = { target = target, expires = now + self.lease }
		local set = self._targets[target]
		if set == nil then
			set = {}
			self._targets[target] = set
		end
		set[holder] = true
		return true
	end
	return false
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function NpcCrowd.waitPosition(target: Vector3, from: Vector3, radius: number, angle: number?): Vector3
	local offset = flat(from - target)
	local direction = if offset.Magnitude > 1e-3 then offset.Unit else Vector3.new(0, 0, 1)
	local turn = angle or 0
	local cos, sin = math.cos(turn), math.sin(turn)
	local rotated = Vector3.new(direction.X * cos - direction.Z * sin, 0, direction.X * sin + direction.Z * cos)
	return Vector3.new(target.X, from.Y, target.Z) + rotated * radius
end

function NpcCrowd.separation(position: Vector3, neighbors: { Vector3 }, radius: number, maxOffset: number): Vector3
	local push = Vector3.zero
	for index, other in neighbors do
		local away = flat(position - other)
		local distance = away.Magnitude
		if distance < radius then
			local direction = if distance > 1e-3
				then away / distance
				else Vector3.new(math.cos(index * 2.399), 0, math.sin(index * 2.399))
			push += direction * (1 - distance / radius)
		end
	end
	if push.Magnitude > 1 then
		push = push.Unit
	end
	return push * maxOffset
end

function NpcCrowd.awake(
	wasAwake: boolean,
	position: Vector3,
	players: { Vector3 },
	wakeRadius: number,
	sleepRadius: number
): boolean
	assert(sleepRadius >= wakeRadius, "sleepRadius must be at least wakeRadius")
	local radius = if wasAwake then sleepRadius else wakeRadius
	for _, player in players do
		if (player - position).Magnitude <= radius then
			return true
		end
	end
	return false
end

local Grid = {}
Grid.__index = Grid

export type Grid = typeof(setmetatable(
	{} :: {
		cellSize: number,
		_cells: { [number]: { { id: any, position: Vector3 } } },
	},
	Grid
))

function NpcCrowd.grid(cellSize: number): Grid
	assert(cellSize > 0 and cellSize < math.huge, "cellSize must be a positive finite number")
	return setmetatable({ cellSize = cellSize, _cells = {} }, Grid)
end

local function cellKey(x: number, z: number): number
	return (x + 1048576) * 2097152 + (z + 1048576)
end

function Grid._cell(self: Grid, position: Vector3): (number, number)
	local size = self.cellSize
	return math.floor(position.X / size), math.floor(position.Z / size)
end

function Grid.clear(self: Grid)
	table.clear(self._cells)
end

function Grid.insert(self: Grid, id: any, position: Vector3)
	local key = cellKey(self:_cell(position))
	local cell = self._cells[key]
	if cell == nil then
		cell = {}
		self._cells[key] = cell
	end
	table.insert(cell, { id = id, position = position })
end

function Grid.near(self: Grid, position: Vector3, radius: number, exclude: any?): { Vector3 }
	assert(radius >= 0 and radius < math.huge, "radius must be a finite non-negative number")
	local lowX, lowZ = self:_cell(position - Vector3.new(radius, 0, radius))
	local highX, highZ = self:_cell(position + Vector3.new(radius, 0, radius))
	local found = {}
	for x = lowX, highX do
		for z = lowZ, highZ do
			local cell: { { id: any, position: Vector3 } } = self._cells[cellKey(x, z)] or {}
			for _, entry in cell do
				if entry.id ~= exclude and flat(entry.position - position).Magnitude <= radius then
					table.insert(found, entry.position)
				end
			end
		end
	end
	return found
end

function Grid.nearIds(self: Grid, position: Vector3, radius: number, exclude: any?): { any }
	assert(radius >= 0 and radius < math.huge, "radius must be a finite non-negative number")
	local lowX, lowZ = self:_cell(position - Vector3.new(radius, 0, radius))
	local highX, highZ = self:_cell(position + Vector3.new(radius, 0, radius))
	local found = {}
	for x = lowX, highX do
		for z = lowZ, highZ do
			local cell: { { id: any, position: Vector3 } } = self._cells[cellKey(x, z)] or {}
			for _, entry in cell do
				if entry.id ~= exclude and flat(entry.position - position).Magnitude <= radius then
					table.insert(found, entry.id)
				end
			end
		end
	end
	return found
end

export type Alertable = {
	alert: (self: any, id: any, position: Vector3, now: number, threat: number?) -> boolean,
}

function NpcCrowd.broadcast(
	grid: Grid,
	brains: { [any]: Alertable },
	from: any,
	position: Vector3,
	radius: number,
	sightings: { { id: any, position: Vector3 } },
	now: number,
	threat: number?
): number
	local alerted = 0
	for _, id in grid:nearIds(position, radius, from) do
		local brain = brains[id]
		if brain then
			local changed = false
			for _, sighting in sightings do
				if brain:alert(sighting.id, sighting.position, now, threat) then
					changed = true
				end
			end
			if changed then
				alerted += 1
			end
		end
	end
	return alerted
end

return NpcCrowd
