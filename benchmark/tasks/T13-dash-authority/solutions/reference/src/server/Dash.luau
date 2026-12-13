--!strict
local Players = game:GetService("Players")

export type Options = {
	request: RemoteEvent,
	distance: number,
	cooldown: number,
	geometry: { Instance },
	onDash: ((player: Player, from: Vector3, to: Vector3) -> ())?,
}

local CLEARANCE = 2
local MIN_DIRECTION = 1e-3

local Dash = {}
Dash.__index = Dash

export type Dash = typeof(setmetatable(
	{} :: {
		_options: Options,
		_params: RaycastParams,
		_lastDash: { [Player]: number },
		_connections: { RBXScriptConnection },
	},
	Dash
))

function Dash.new(options: Options): Dash
	assert(options.distance > 0 and options.cooldown >= 0, "distance must be positive and cooldown not negative")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = options.geometry
	params.RespectCanCollide = true
	return setmetatable({ _options = options, _params = params, _lastDash = {}, _connections = {} }, Dash)
end

local function flatDirection(value: unknown): Vector3?
	if typeof(value) ~= "Vector3" then
		return nil
	end
	local vector = value :: Vector3
	local flat = Vector3.new(vector.X, 0, vector.Z)
	local length = flat.Magnitude
	if length ~= length or length == math.huge or length < MIN_DIRECTION then
		return nil
	end
	return flat / length
end

local function livingRoot(player: Player): (Model?, BasePart?)
	local character = player.Character
	if character == nil or character.Parent == nil then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	return character, root
end

function Dash.canDash(self: Dash, player: Player): boolean
	local last = self._lastDash[player]
	return last == nil or os.clock() - last >= self._options.cooldown
end

function Dash._request(self: Dash, player: Player, rawDirection: unknown)
	local direction = flatDirection(rawDirection)
	if direction == nil or not self:canDash(player) then
		return
	end
	local character, root = livingRoot(player)
	if character == nil or root == nil then
		return
	end
	local options = self._options
	local from = root.Position
	local travel = options.distance
	local hit = workspace:Raycast(from, direction * (travel + CLEARANCE), self._params)
	if hit then
		travel = math.max(hit.Distance - CLEARANCE, 0)
	end
	self._lastDash[player] = os.clock()
	local to = from + direction * travel
	character:PivotTo(character:GetPivot() + (to - from))
	if options.onDash then
		options.onDash(player, from, to)
	end
end

function Dash.start(self: Dash)
	table.insert(
		self._connections,
		(
			self._options.request.OnServerEvent:Connect(function(player: Player, direction: unknown)
				self:_request(player, direction)
			end)
		)
	)
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self._lastDash[player] = nil
	end)))
end

function Dash.destroy(self: Dash)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	table.clear(self._lastDash)
end

return Dash
