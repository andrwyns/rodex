--!strict
-- Healing pads with a uniform spatial grid. Pads are bucketed once (and on
-- add/remove); each tick checks only the 27 cells around each player, and
-- work runs every `interval` seconds instead of every frame.
local Players = game:GetService("Players")

type Options = { pads: Folder, radius: number, amount: number, interval: number }

local HealingPads = {}
HealingPads.__index = HealingPads

function HealingPads.new(options: Options)
	return setmetatable({
		_options = options,
		_grid = {} :: { [string]: { BasePart } },
		_cellOf = {} :: { [BasePart]: string },
		_connections = {} :: { RBXScriptConnection },
		_thread = nil :: thread?,
	}, HealingPads)
end

local function key(x: number, y: number, z: number): string
	return x .. "," .. y .. "," .. z
end

function HealingPads._cellCoords(self: any, position: Vector3): (number, number, number)
	local size = self._options.radius
	return math.floor(position.X / size), math.floor(position.Y / size), math.floor(position.Z / size)
end

function HealingPads._add(self: any, pad: Instance)
	if not pad:IsA("BasePart") or self._cellOf[pad] then
		return
	end
	local cell = key(self:_cellCoords(pad.Position))
	local bucket = self._grid[cell] or {}
	table.insert(bucket, pad)
	self._grid[cell] = bucket
	self._cellOf[pad] = cell
end

function HealingPads._remove(self: any, pad: Instance)
	local cell = self._cellOf[pad :: BasePart]
	if cell == nil then
		return
	end
	self._cellOf[pad :: BasePart] = nil
	local bucket = self._grid[cell]
	local index = table.find(bucket, pad :: BasePart)
	if index then
		table.remove(bucket, index)
	end
	if #bucket == 0 then
		self._grid[cell] = nil
	end
end

function HealingPads._near(self: any, position: Vector3): boolean
	local radius = self._options.radius
	local cx, cy, cz = self:_cellCoords(position)
	for dx = -1, 1 do
		for dy = -1, 1 do
			for dz = -1, 1 do
				local bucket = self._grid[key(cx + dx, cy + dy, cz + dz)]
				if bucket then
					for _, pad in bucket do
						if (pad.Position - position).Magnitude <= radius then
							return true
						end
					end
				end
			end
		end
	end
	return false
end

function HealingPads._tick(self: any)
	local amount = self._options.amount
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if
			humanoid
			and root
			and humanoid.Health > 0
			and humanoid.Health < humanoid.MaxHealth
			and self:_near(root.Position)
		then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
		end
	end
end

function HealingPads.start(self: any)
	local folder = self._options.pads
	for _, pad in folder:GetChildren() do
		self:_add(pad)
	end
	table.insert(self._connections, (folder.ChildAdded:Connect(function(pad)
		self:_add(pad)
	end)))
	table.insert(self._connections, (folder.ChildRemoved:Connect(function(pad)
		self:_remove(pad)
	end)))
	self._thread = task.spawn(function()
		while true do
			task.wait(self._options.interval)
			self:_tick()
		end
	end)
end

function HealingPads.stop(self: any)
	if self._thread then
		task.cancel(self._thread)
		self._thread = nil
	end
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	table.clear(self._grid)
	table.clear(self._cellOf)
end

return HealingPads
