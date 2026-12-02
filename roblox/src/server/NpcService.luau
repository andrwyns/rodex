--!strict
--[[
	NpcService: server-owned NPC spawning, pathfinding and cleanup.

	Each NPC owns its connections, its Path object and its walk thread, and
	releases all of them on death, removal or `destroy()`. Walks carry a
	generation number: starting a new walk, stopping, dying or despawning
	invalidates the old walk so late path results or MoveToFinished events
	cannot move the NPC afterwards.

		local npcs = NpcService.new({ template = ServerStorage.Npcs.Guard, parent = workspace.Npcs })
		local guard = npcs:spawn(CFrame.new(0, 3, 0))
		if guard then
			task.spawn(guard.walkTo, guard, Vector3.new(40, 3, 10))
		end

	Path computation failures are bounded (`maxPathFailures`); the NPC then
	stays idle instead of retrying every frame. Damage enters through
	`takeDamage`, which accepts only finite positive numbers, so gameplay
	code - not clients - decides NPC health.
]]

local PathfindingService = game:GetService("PathfindingService")

export type Options = {
	template: Model,
	parent: Instance,
	maxNpcs: number?,
	despawnDelay: number?,
	maxPathFailures: number?,
	agentParams: { [string]: any }?,
	onDied: ((npc: Npc) -> ())?,
}

local Npc = {}
Npc.__index = Npc

export type Npc = typeof(setmetatable(
	{} :: {
		Model: Model,
		Humanoid: Humanoid,
		Root: BasePart,
		_service: any,
		_path: Path?,
		_connections: { RBXScriptConnection },
		_generation: number,
		_wake: ((boolean) -> ())?,
		_destroyed: boolean,
		dead: boolean,
		pathFailures: number,
	},
	Npc
))

local NpcService = {}
NpcService.__index = NpcService

export type NpcService = typeof(setmetatable(
	{} :: {
		_options: Options,
		_npcs: { [Npc]: true },
		_count: number,
	},
	NpcService
))

function NpcService.new(options: Options): NpcService
	assert(typeof(options.template) == "Instance" and options.template:IsA("Model"), "template must be a Model")
	assert(options.template:FindFirstChildOfClass("Humanoid"), "template needs a Humanoid")
	return setmetatable({ _options = options, _npcs = {}, _count = 0 }, NpcService)
end

function NpcService.count(self: NpcService): number
	return self._count
end

function NpcService.spawn(self: NpcService, at: CFrame): Npc?
	if self._count >= (self._options.maxNpcs or 20) then
		return nil
	end
	local model = self._options.template:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) :: BasePart
	assert(root, "template needs a HumanoidRootPart or PrimaryPart")
	model:PivotTo(at)
	model.Parent = self._options.parent
	-- Server physics ownership keeps nearby clients from moving the NPC.
	if root:CanSetNetworkOwnership() then
		root:SetNetworkOwner(nil)
	end

	local npc: Npc = setmetatable(
		{
			Model = model,
			Humanoid = humanoid,
			Root = root,
			_service = self,
			_path = nil,
			_connections = {},
			_generation = 0,
			_wake = nil,
			_destroyed = false,
			dead = false,
			pathFailures = 0,
		} :: any,
		Npc
	)
	self._npcs[npc] = true
	self._count += 1

	table.insert(npc._connections, (humanoid.Died:Connect(function()
		npc:_onDied()
	end)))
	table.insert(npc._connections, (model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			npc:destroy()
		end
	end)))
	return npc
end

function NpcService.destroyAll(self: NpcService)
	for npc in table.clone(self._npcs) do
		npc:destroy()
	end
end

function Npc._onDied(self: Npc)
	if self.dead then
		return
	end
	self.dead = true
	self:stop()
	local onDied = self._service._options.onDied
	if onDied then
		task.spawn(onDied, self)
	end
	task.delay(self._service._options.despawnDelay or 3, function()
		self:destroy()
	end)
end

-- Server-side damage entry point; clients never set NPC health directly.
function Npc.takeDamage(self: Npc, amount: number): boolean
	if self.dead or self._destroyed then
		return false
	end
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return false
	end
	self.Humanoid:TakeDamage(amount)
	return true
end

-- Cancels the current walk without destroying the NPC.
function Npc.stop(self: Npc)
	self._generation += 1
	local wake = self._wake
	self._wake = nil
	if wake then
		if not self.dead and not self._destroyed then
			self.Humanoid:MoveTo(self.Root.Position)
		end
		wake(false)
	end
end

-- Yields until the humanoid reaches its current MoveTo target, the target
-- times out, or the walk is cancelled.
function Npc._awaitMove(self: Npc, timeout: number): boolean
	local thread = coroutine.running()
	local finished = false
	local connection: RBXScriptConnection
	local timer: thread
	local function finish(reached: boolean)
		if finished then
			return
		end
		finished = true
		self._wake = nil
		connection:Disconnect()
		if coroutine.running() ~= timer then
			task.cancel(timer)
		end
		task.spawn(thread, reached)
	end
	connection = self.Humanoid.MoveToFinished:Connect(finish)
	timer = task.delay(timeout, finish, false)
	self._wake = finish
	return coroutine.yield()
end

-- Walks to `goal`. Returns true when every waypoint was reached. A newer
-- walk, stop(), death or destroy() makes this return false.
function Npc.walkTo(self: Npc, goal: Vector3): boolean
	if self.dead or self._destroyed then
		return false
	end
	self:stop()
	local generation = self._generation
	self.pathFailures = 0
	local options = self._service._options
	local maxFailures = options.maxPathFailures or 3
	local path = self._path
	if path == nil then
		path = PathfindingService:CreatePath(options.agentParams or {})
		self._path = path
	end
	assert(path ~= nil, "path")

	local blockedAt: number? = nil
	local blockedConnection = path.Blocked:Connect(function(index: number)
		blockedAt = index
	end)
	local function current(): boolean
		return generation == self._generation and not self.dead and not self._destroyed
	end

	local result = false
	while current() do
		local ok = pcall(function()
			path:ComputeAsync(self.Root.Position, goal)
		end)
		if not current() then
			break
		end
		if not ok or path.Status ~= Enum.PathStatus.Success then
			self.pathFailures += 1
			if self.pathFailures >= maxFailures then
				break
			end
			task.wait(1)
			continue
		end
		blockedAt = nil
		local waypoints = path:GetWaypoints()
		local completed = true
		for index = 2, #waypoints do
			if not current() then
				completed = false
				break
			end
			if blockedAt and blockedAt >= index then
				-- An obstacle appeared on the remaining route: recompute.
				completed = false
				break
			end
			local waypoint = waypoints[index]
			if waypoint.Action == Enum.PathWaypointAction.Jump then
				self.Humanoid.Jump = true
			end
			local distance = (waypoint.Position - self.Root.Position).Magnitude
			local timeout = math.min(distance / math.max(self.Humanoid.WalkSpeed, 1) * 1.5 + 1, 8)
			self.Humanoid:MoveTo(waypoint.Position)
			if not self:_awaitMove(timeout) then
				completed = false
				break
			end
		end
		if completed and current() then
			self.pathFailures = 0
			result = true
			break
		end
		if not current() then
			break
		end
		-- Blocked or stuck: count it as a failure and try a fresh path.
		self.pathFailures += 1
		if self.pathFailures >= maxFailures then
			break
		end
	end
	blockedConnection:Disconnect()
	return result
end

function Npc.destroy(self: Npc)
	if self._destroyed then
		return
	end
	self._destroyed = true
	self:stop()
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	if self._path then
		self._path:Destroy()
		self._path = nil
	end
	if self.Model.Parent ~= nil then
		self.Model:Destroy()
	end
	local service = self._service
	if service._npcs[self] then
		service._npcs[self] = nil
		service._count -= 1
	end
end

return NpcService
