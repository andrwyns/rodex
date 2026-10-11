--!nocheck
-- Runtime behavior for the Instance classes the harness simulates.

local roblox = require("@lune/roblox")
local Signal = require("./Signal")

local Vector3, CFrame, Vector2, Enum = roblox.Vector3, roblox.CFrame, roblox.Vector2, roblox.Enum

local Classes = {}

-- Copies a value across the simulated network boundary: tables are copied
-- without metatables, functions become nil and non-string keys of
-- dictionaries become strings, as documented for RemoteEvent arguments.
function Classes.sanitizeForNetwork(instances, value, seen)
	local kind = type(value)
	if kind == "function" or kind == "thread" then
		return nil
	elseif kind ~= "table" or instances.isInstance(value) then
		return value
	end
	seen = seen or {}
	if seen[value] then
		error("Tables with cyclic references cannot be sent over the network")
	end
	seen[value] = true
	local count = 0
	for _ in value do
		count += 1
	end
	local isArray = count == #value
	local copy = {}
	for key, item in value do
		local newKey = key
		if not isArray and type(key) ~= "string" then
			newKey = tostring(key)
		end
		copy[newKey] = Classes.sanitizeForNetwork(instances, item, seen)
	end
	seen[value] = nil
	return copy
end

local function sanitizeArgs(instances, ...)
	local packed = table.pack(...)
	local out = { n = packed.n }
	for index = 1, packed.n do
		out[index] = Classes.sanitizeForNetwork(instances, packed[index])
	end
	return out
end

function Classes.install(world, instances)
	local behaviors = instances.behaviors
	local scheduler = world.scheduler
	local stateOf = instances.stateOf
	local eventOf = instances.eventOf

	local function rootPartOf(model)
		if model == nil then
			return nil
		end
		return model:FindFirstChild("HumanoidRootPart") or stateOf(model).props.PrimaryPart
	end

	behaviors.BasePart = {
		hooks = {
			init = function(_object, state)
				state.props.CFrame = CFrame.new()
				state.props.Size = Vector3.new(4, 1, 2)
				state.props.Anchored = false
				state.props.CanCollide = true
				state.networkOwner = nil
				state.networkAuto = true
			end,
		},
		get = {
			Position = function(_object, state)
				return state.props.CFrame.Position
			end,
		},
		set = {
			Position = function(_object, state, value)
				assert(typeof(value) == "Vector3", "Position must be a Vector3")
				state.props.CFrame = state.props.CFrame.Rotation + value
			end,
		},
		methods = {
			SetNetworkOwner = function(self, owner)
				local state = stateOf(self)
				if state.props.Anchored then
					error(
						"Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.",
						2
					)
				end
				if owner ~= nil and not (instances.isInstance(owner) and stateOf(owner).className == "Player") then
					error("SetNetworkOwner expects a Player or nil", 2)
				end
				state.networkOwner = owner
				state.networkAuto = false
			end,
			SetNetworkOwnershipAuto = function(self)
				local state = stateOf(self)
				state.networkAuto = true
			end,
			GetNetworkOwner = function(self)
				return stateOf(self).networkOwner
			end,
			GetNetworkOwnershipAuto = function(self)
				return stateOf(self).networkAuto
			end,
			CanSetNetworkOwnership = function(self)
				if stateOf(self).props.Anchored then
					return false, "Cannot change network ownership of anchored part"
				end
				return true, nil
			end,
			GetMass = function(self)
				local size = stateOf(self).props.Size
				return size.X * size.Y * size.Z * 0.7
			end,
			-- Test helper: simulate a physics touch from another part.
			_touch = function(self, other)
				eventOf(self, "Touched"):Fire(other)
			end,
		},
	}

	behaviors.Model = {
		methods = {
			GetPivot = function(self)
				local primary = stateOf(self).props.PrimaryPart
				if primary then
					return primary.CFrame
				end
				local root = rootPartOf(self)
				return root and root.CFrame or CFrame.new()
			end,
			PivotTo = function(self, target)
				local pivot = behaviors.Model.methods.GetPivot(self)
				local delta = target.Position - pivot.Position
				for _, descendant in self:GetDescendants() do
					if descendant:IsA("BasePart") then
						descendant.Position = descendant.Position + delta
					end
				end
			end,
		},
	}

	behaviors.Humanoid = {
		hooks = {
			init = function(_object, state)
				state.props.MaxHealth = 100
				state.props.Health = 100
				state.props.WalkSpeed = 16
				state.humanoidState = Enum.HumanoidStateType.Running
				state.dead = false
				state.moveGeneration = 0
				state.moves = {}
			end,
		},
		set = {
			Health = function(object, state, value)
				assert(type(value) == "number", "Health must be a number")
				if state.dead then
					state.props.Health = 0
					return
				end
				local clamped = math.clamp(value, 0, state.props.MaxHealth)
				if clamped ~= clamped then
					clamped = 0
				end
				state.props.Health = clamped
				eventOf(object, "HealthChanged"):Fire(clamped)
				if clamped <= 0 then
					state.dead = true
					state.humanoidState = Enum.HumanoidStateType.Dead
					eventOf(object, "Died"):Fire()
				end
			end,
		},
		methods = {
			TakeDamage = function(self, amount)
				assert(type(amount) == "number", "TakeDamage expects a number")
				local model = self.Parent
				if model and model:FindFirstChildOfClass("ForceField") then
					return
				end
				self.Health = self.Health - amount
			end,
			GetState = function(self)
				return stateOf(self).humanoidState
			end,
			ChangeState = function(self, newState)
				local state = stateOf(self)
				local old = state.humanoidState
				state.humanoidState = newState
				eventOf(self, "StateChanged"):Fire(old, newState)
				if newState == Enum.HumanoidStateType.Dead and not state.dead then
					self.Health = 0
				end
			end,
			SetStateEnabled = function() end,
			MoveTo = function(self, position, _part)
				local state = stateOf(self)
				state.moveGeneration += 1
				local generation = state.moveGeneration
				table.insert(state.moves, position)
				local root = rootPartOf(self.Parent)
				if root == nil or state.dead then
					return
				end
				local start = root.Position
				local distance = (position - start).Magnitude
				local speed = math.max(state.props.WalkSpeed, 0.001)
				local travel = distance / speed
				local blocked = state.blocked or (world.moveBlocker and world.moveBlocker(self, start, position))
				local reached = not blocked and travel <= 8
				local duration = if reached then travel else 8
				scheduler.task.delay(duration, function()
					if state.moveGeneration ~= generation or state.dead or instances.isDestroyed(self) then
						return
					end
					if reached then
						root.Position = position
					elseif not blocked then
						root.Position = start + (position - start).Unit * speed * 8
					end
					eventOf(self, "MoveToFinished"):Fire(reached)
				end)
			end,
			LoadAnimation = function(_self, _animation)
				error(instances.UNSUPPORTED .. ": Humanoid:LoadAnimation is deprecated; use Animator:LoadAnimation", 2)
			end,
		},
	}

	behaviors.RemoteEvent = {
		methods = {
			FireClient = function(self, player, ...)
				if not (instances.isInstance(player) and stateOf(player).className == "Player") then
					error("FireClient: player argument must be a Player object", 2)
				end
				table.insert(
					world.network,
					{ remote = self, direction = "toClient", player = player, args = sanitizeArgs(instances, ...) }
				)
			end,
			FireAllClients = function(self, ...)
				table.insert(
					world.network,
					{ remote = self, direction = "toAllClients", args = sanitizeArgs(instances, ...) }
				)
			end,
			FireServer = function()
				error("FireServer can only be called from the client", 2)
			end,
			-- Test helper: deliver a client's FireServer call to the server.
			_clientFire = function(self, player, ...)
				local args = sanitizeArgs(instances, ...)
				eventOf(self, "OnServerEvent"):Fire(player, table.unpack(args, 1, args.n))
			end,
		},
	}
	behaviors.UnreliableRemoteEvent = behaviors.RemoteEvent

	behaviors.RemoteFunction = {
		methods = {
			InvokeClient = function(self, player, ...)
				table.insert(
					world.network,
					{ remote = self, direction = "invokeClient", player = player, args = sanitizeArgs(instances, ...) }
				)
				-- An unresponsive or malicious client can keep the server waiting forever.
				return coroutine.yield()
			end,
			InvokeServer = function()
				error("InvokeServer can only be called from the client", 2)
			end,
			-- Test helper: perform a client's InvokeServer and return
			-- (ok, results...) as the client would observe them.
			_clientInvoke = function(self, player, ...)
				local callback = stateOf(self).props.OnServerInvoke
				if callback == nil then
					return false, "OnServerInvoke is not set"
				end
				local args = sanitizeArgs(instances, ...)
				local results = table.pack(pcall(callback, player, table.unpack(args, 1, args.n)))
				if not results[1] then
					return false, results[2]
				end
				local out = { true }
				for index = 2, results.n do
					out[index] = Classes.sanitizeForNetwork(instances, results[index])
				end
				return table.unpack(out, 1, results.n)
			end,
		},
	}

	behaviors.BindableEvent = {
		methods = {
			Fire = function(self, ...)
				eventOf(self, "Event"):Fire(...)
			end,
		},
	}

	behaviors.BindableFunction = {
		methods = {
			Invoke = function(self, ...)
				local callback = stateOf(self).props.OnInvoke
				if callback == nil then
					error("OnInvoke is not set", 2)
				end
				return callback(...)
			end,
		},
	}

	behaviors.GuiButton = {
		methods = {
			-- Test helper: a player activates the button (click, tap or gamepad).
			_activate = function(self)
				eventOf(self, "Activated"):Fire(nil, 1)
				eventOf(self, "MouseButton1Click"):Fire()
			end,
		},
	}

	behaviors.Camera = {
		hooks = {
			init = function(_object, state)
				state.props.ViewportSize = Vector2.new(1280, 720)
				state.props.CFrame = CFrame.new()
			end,
		},
	}

	behaviors.Player = {
		hooks = {
			init = function(_object, state)
				state.kicked = nil
				state.groupRanks = {}
			end,
		},
		methods = {
			Kick = function(self, message)
				local state = stateOf(self)
				state.kicked = message or ""
				world.players:_removePlayer(self)
			end,
			LoadCharacter = function(self)
				world.players:_spawnCharacter(self)
			end,
			GetRankInGroup = function(self, groupId)
				return stateOf(self).groupRanks[groupId] or 0
			end,
			IsInGroup = function(self, groupId)
				return (stateOf(self).groupRanks[groupId] or 0) > 0
			end,
			GetNetworkPing = function()
				return 0.05
			end,
		},
	}

	behaviors.Path = {
		hooks = {
			init = function(_object, state)
				state.waypoints = {}
				state.props.Status = Enum.PathStatus.NoPath
			end,
		},
		methods = {
			ComputeAsync = function(self, start, goal)
				local state = stateOf(self)
				world.pathfinding.computeCount += 1
				scheduler.task.wait(world.pathfinding.latency)
				if instances.isDestroyed(self) then
					return
				end
				local outcome = world.pathfinding.resolver(start, goal, world.pathfinding.computeCount)
				if outcome == "error" then
					error("Path computation failed (injected)", 2)
				elseif outcome == "nopath" then
					state.props.Status = Enum.PathStatus.NoPath
					state.waypoints = {}
					return
				end
				state.props.Status = Enum.PathStatus.Success
				local steps = math.max(1, math.ceil((goal - start).Magnitude / 4))
				local waypoints = {}
				for index = 0, steps do
					local alpha = index / steps
					table.insert(waypoints, {
						Position = start:Lerp(goal, alpha),
						Action = Enum.PathWaypointAction.Walk,
						Label = "",
					})
				end
				state.waypoints = waypoints
			end,
			GetWaypoints = function(self)
				return table.clone(stateOf(self).waypoints)
			end,
			CheckOcclusionAsync = function()
				return -1
			end,
			-- Test helper: report a blocked waypoint.
			_block = function(self, index)
				eventOf(self, "Blocked"):Fire(index)
			end,
		},
	}

	behaviors.Tween = {
		methods = {
			Play = function(self)
				local state = stateOf(self)
				state.props.PlaybackState = Enum.PlaybackState.Playing
				state.playGeneration = (state.playGeneration or 0) + 1
				local generation = state.playGeneration
				scheduler.task.delay(state.tweenInfo.Time, function()
					if state.playGeneration ~= generation or instances.isDestroyed(self) then
						return
					end
					local target = state.tweenTarget
					if not instances.isDestroyed(target) then
						for key, value in state.goals do
							target[key] = value
						end
					end
					state.props.PlaybackState = Enum.PlaybackState.Completed
					eventOf(self, "Completed"):Fire(Enum.PlaybackState.Completed)
				end)
			end,
			Cancel = function(self)
				local state = stateOf(self)
				state.playGeneration = (state.playGeneration or 0) + 1
				state.props.PlaybackState = Enum.PlaybackState.Cancelled
				eventOf(self, "Completed"):Fire(Enum.PlaybackState.Cancelled)
			end,
			Pause = function(self)
				local state = stateOf(self)
				state.playGeneration = (state.playGeneration or 0) + 1
				state.props.PlaybackState = Enum.PlaybackState.Paused
			end,
		},
	}

	return Signal
end

return Classes
