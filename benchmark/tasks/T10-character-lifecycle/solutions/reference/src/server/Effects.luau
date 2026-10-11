--!strict
-- Status effects scoped to one character. Each character gets a session
-- that owns its effects' threads, connections and instances; ending the
-- session (death, removal, respawn, leave) releases all of them.
local Players = game:GetService("Players")

type Effect = { expires: number, thread: thread?, cleanup: () -> () }
type Session = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	effects: { [string]: Effect },
	connections: { RBXScriptConnection },
	ended: boolean,
}

local BURN_DAMAGE = 5
local HASTE_SPEED = 24
local MAX_DURATION = 600

local Effects = {}
Effects.__index = Effects

function Effects.new()
	return setmetatable({
		_sessions = {} :: { [Player]: Session },
		_connections = {} :: { RBXScriptConnection },
		_playerConnections = {} :: { [Player]: RBXScriptConnection },
	}, Effects)
end

local function endEffect(session: Session, name: string)
	local effect = session.effects[name]
	if effect == nil then
		return
	end
	session.effects[name] = nil
	if effect.thread and coroutine.running() ~= effect.thread and coroutine.status(effect.thread) == "suspended" then
		task.cancel(effect.thread)
	end
	effect.cleanup()
end

function Effects._endSession(self: any, player: Player)
	local session: Session? = self._sessions[player]
	if session == nil then
		return
	end
	self._sessions[player] = nil
	session.ended = true
	for name in table.clone(session.effects) do
		endEffect(session, name)
	end
	for _, connection in session.connections do
		connection:Disconnect()
	end
end

function Effects._beginSession(self: any, player: Player, character: Model)
	self:_endSession(player)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if humanoid == nil or root == nil or player.Character ~= character then
		return
	end
	local session: Session = {
		character = character,
		humanoid = humanoid :: Humanoid,
		root = root :: BasePart,
		effects = {},
		connections = {},
		ended = false,
	}
	self._sessions[player] = session
	table.insert(session.connections, (session.humanoid.Died:Connect(function()
		self:_endSession(player)
	end)))
	table.insert(session.connections, (character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			self:_endSession(player)
		end
	end)))
end

function Effects.apply(self: any, player: Player, name: string, seconds: number): boolean
	if name ~= "Burning" and name ~= "Haste" then
		return false
	end
	if type(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 or seconds > MAX_DURATION then
		return false
	end
	local session: Session? = self._sessions[player]
	if session == nil or session.ended or session.humanoid.Health <= 0 then
		return false
	end
	local existing = session.effects[name]
	if existing then
		existing.expires = os.clock() + seconds
		return true
	end
	local effect: Effect = { expires = os.clock() + seconds, thread = nil, cleanup = function() end }
	-- Register before starting the thread: task.spawn runs it immediately.
	session.effects[name] = effect
	if name == "Burning" then
		local fire = Instance.new("Fire")
		fire.Parent = session.root
		effect.cleanup = function()
			fire:Destroy()
		end
		effect.thread = task.spawn(function()
			-- Damage lands on each whole second after application while the
			-- effect is still active; a refresh moves `expires`, not the ticks.
			local nextTick = os.clock() + 1
			while not session.ended and session.effects[name] == effect do
				local now = os.clock()
				if now >= effect.expires - 1e-6 and nextTick > effect.expires + 1e-6 then
					break
				end
				local target = math.min(nextTick, effect.expires)
				if target > now then
					task.wait(target - now)
				end
				if session.ended or session.effects[name] ~= effect then
					return
				end
				if os.clock() >= nextTick - 1e-6 and nextTick <= effect.expires + 1e-6 then
					session.humanoid:TakeDamage(BURN_DAMAGE)
					nextTick += 1
				end
			end
			endEffect(session, name)
		end)
	else
		local previous = session.humanoid.WalkSpeed
		session.humanoid.WalkSpeed = HASTE_SPEED
		effect.cleanup = function()
			if session.humanoid.Parent ~= nil then
				session.humanoid.WalkSpeed = previous
			end
		end
		effect.thread = task.spawn(function()
			while os.clock() < effect.expires - 1e-6 do
				task.wait(effect.expires - os.clock())
			end
			if session.effects[name] == effect then
				endEffect(session, name)
			end
		end)
	end
	return true
end

function Effects.active(self: any, player: Player): { string }
	local names = {}
	local session: Session? = self._sessions[player]
	if session then
		for name in session.effects do
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function Effects.start(self: any)
	local function watch(player: Player)
		self._playerConnections[player] = player.CharacterAdded:Connect(function(character: Model)
			self:_beginSession(player, character)
		end)
		if player.Character then
			task.spawn(self._beginSession, self, player, player.Character)
		end
	end
	table.insert(self._connections, (Players.PlayerAdded:Connect(watch)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		local connection = self._playerConnections[player]
		if connection then
			connection:Disconnect()
			self._playerConnections[player] = nil
		end
		self:_endSession(player)
	end)))
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Effects
