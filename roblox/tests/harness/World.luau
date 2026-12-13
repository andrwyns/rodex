--!nocheck

local mount = require("./MountProject")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local Scheduler = require("./Scheduler")
local Signal = require("./Signal")
local InstanceModule = require("./Instance")
local Classes = require("./Classes")
local Backend = require("./DataStoreBackend")
local MemoryStoreBackend = require("./MemoryStoreBackend")

local Vector3, CFrame, Vector2, Enum = roblox.Vector3, roblox.CFrame, roblox.Vector2, roblox.Enum

local function lookAtFrame(position, target, up)
	local look = (target - position).Unit
	local right = look:Cross(up or Vector3.yAxis)
	if right.Magnitude < 1e-6 then
		right = look:Cross(Vector3.zAxis)
	end
	right = right.Unit
	return CFrame.fromMatrix(position, right, right:Cross(look), -look)
end

local CFrameShim = setmetatable({
	lookAt = lookAtFrame,
	new = function(...)
		local first, second = ...
		if select("#", ...) == 2 and typeof(first) == "Vector3" and typeof(second) == "Vector3" then
			return lookAtFrame(first, second)
		end
		return CFrame.new(...)
	end,
}, { __index = CFrame })

local World = {}
World.__index = World
World.Backend = Backend
World.MemoryStoreBackend = MemoryStoreBackend
World.Scheduler = Scheduler

local EPOCH = 1760000000
local jobCounter = 0

local function makeRandom()
	local RandomClass = {}
	RandomClass.__index = RandomClass
	function RandomClass.new(seed: number?)
		return setmetatable({ _state = (seed or 1) % 2147483647 }, RandomClass)
	end
	function RandomClass:_next()
		self._state = (self._state * 48271) % 2147483647
		return self._state / 2147483647
	end
	function RandomClass:NextNumber(min: number?, max: number?)
		local low, high = min or 0, max or 1
		return low + (high - low) * self:_next()
	end
	function RandomClass:NextInteger(min: number, max: number)
		return min + math.floor(self:_next() * (max - min + 1))
	end
	function RandomClass:NextUnitVector()
		local z = self:NextNumber(-1, 1)
		local angle = self:NextNumber(0, 2 * math.pi)
		local radius = math.sqrt(1 - z * z)
		return Vector3.new(radius * math.cos(angle), radius * math.sin(angle), z)
	end
	function RandomClass:Clone()
		return setmetatable({ _state = self._state }, RandomClass)
	end
	return RandomClass
end

function World.new(options: any?)
	options = options or {}
	jobCounter += 1
	local self = setmetatable({}, World)
	self.scheduler = options.scheduler or Scheduler.new()
	self.backend = options.backend or Backend.new(self.scheduler)
	self.memoryStore = options.memoryStore or MemoryStoreBackend.new(self.scheduler)
	self.privateServerId = options.privateServerId or ""
	self.teleport = { latency = 0.1, departDelay = 1, requests = {}, handler = nil }
	self.jobId = options.jobId or string.format("job-%04d", jobCounter)
	self.isServer = options.isClient ~= true
	self.isStudio = options.isStudio == true
	self.clockSkew = options.clockSkew or 0
	self.signals = {}
	self.warnings = {}
	self.output = {}
	self.network = {}
	self.deprecated = {}
	self.instanceCount = 0
	self.closeCallbacks = {}
	self.moduleCache = {}
	self.loading = {}
	self.perf = { spatialQueries = 0, partsScanned = 0, raycasts = 0, bulkMoves = 0, bulkMovedParts = 0 }
	self.pathfinding = {
		latency = 0.05,
		computeCount = 0,
		resolver = function()
			return "success"
		end,
	}
	self.moveBlocker = nil
	self.products = options.products or {}
	self.gamePasses = options.gamePasses or {}
	self.instances = InstanceModule.factory(self)
	self.instances.UNSUPPORTED = InstanceModule.UNSUPPORTED
	Classes.install(self, self.instances)
	self:_installServices()
	self.game = self.instances.new("DataModel")
	self.instances.stateOf(self.game).props.Name = "Game"
	self.workspace = self.game:GetService("Workspace")
	self.players = self:_playersApi()
	self.env = self:_buildEnvironment()
	if options.project then
		self:mountProject(options.project)
	end
	return self
end

function World:_noteDeprecated(member: string)
	self.deprecated[member] = (self.deprecated[member] or 0) + 1
end

function World:_tagChanged(instance, tag: string, added: boolean)
	local service = self.game and self.game:FindFirstChild("CollectionService")
	if service then
		local state = self.instances.stateOf(service)
		local signals = if added then state.tagAdded else state.tagRemoved
		if signals[tag] then
			signals[tag]:Fire(instance)
		end
	end
end

function World:now(): number
	return EPOCH + self.scheduler.now + self.clockSkew
end

function World:_installServices()
	local world = self
	local instances = self.instances
	local behaviors = instances.behaviors
	local stateOf = instances.stateOf
	local eventOf = instances.eventOf

	behaviors.DataModel = {
		methods = {
			GetService = function(game, name: string)
				local existing = game:FindFirstChild(name)
				if existing then
					return existing
				end
				local ok, service = pcall(instances.new, name)
				if not ok then
					error("'" .. tostring(name) .. "' is not a valid Service name", 2)
				end
				service.Parent = game
				return service
			end,
			BindToClose = function(_game, callback)
				assert(type(callback) == "function", "BindToClose expects a function")
				table.insert(world.closeCallbacks, callback)
			end,
			IsLoaded = function()
				return true
			end,
		},
		hooks = {
			init = function(_object, state)
				state.props.JobId = world.jobId
				state.props.PlaceId = 1000
				state.props.GameId = 2000
				state.props.PrivateServerId = world.privateServerId
			end,
		},
	}
	behaviors.DataModel.methods.FindService = function(game, name)
		return game:FindFirstChild(name)
	end

	behaviors.Workspace = {
		hooks = {
			init = function(object, _state)
				local camera = instances.new("Camera")
				camera.Parent = object
				instances.stateOf(object).props.CurrentCamera = camera
			end,
		},
		methods = {
			GetServerTimeNow = function()
				return world:now()
			end,
			GetPartBoundsInRadius = function(workspace, position, radius, params)
				world.perf.spatialQueries += 1
				local found = {}
				for _, part in workspace:GetDescendants() do
					if part:IsA("BasePart") then
						world.perf.partsScanned += 1
						if (part.Position - position).Magnitude <= radius and world:_passesFilter(part, params) then
							table.insert(found, part)
						end
					end
				end
				return found
			end,
			GetPartBoundsInBox = function(workspace, cframe, size, params)
				world.perf.spatialQueries += 1
				local half = size / 2
				local found = {}
				for _, part in workspace:GetDescendants() do
					if part:IsA("BasePart") then
						world.perf.partsScanned += 1
						local partHalf = part.Size / 2
						local low = Vector3.new(math.huge, math.huge, math.huge)
						local high = -low
						for _, sx in { -1, 1 } do
							for _, sy in { -1, 1 } do
								for _, sz in { -1, 1 } do
									local corner = part.CFrame
										* Vector3.new(sx * partHalf.X, sy * partHalf.Y, sz * partHalf.Z)
									local localCorner = cframe:PointToObjectSpace(corner)
									low = low:Min(localCorner)
									high = high:Max(localCorner)
								end
							end
						end
						local overlaps = low.X <= half.X
							and high.X >= -half.X
							and low.Y <= half.Y
							and high.Y >= -half.Y
							and low.Z <= half.Z
							and high.Z >= -half.Z
						if overlaps and world:_passesFilter(part, params) then
							table.insert(found, part)
						end
					end
				end
				return found
			end,
			Raycast = function(workspace, origin, direction, params)
				world.perf.raycasts += 1
				local best, bestT = nil, math.huge
				for _, part in workspace:GetDescendants() do
					if part:IsA("BasePart") and world:_passesFilter(part, params) then
						local half = part.Size / 2
						local low, high = part.Position - half, part.Position + half
						local tMin, tMax = 0, 1
						local hit = true
						for _, axis in { "X", "Y", "Z" } do
							local o, d = origin[axis], direction[axis]
							if math.abs(d) < 1e-9 then
								if o < low[axis] or o > high[axis] then
									hit = false
									break
								end
							else
								local t1, t2 = (low[axis] - o) / d, (high[axis] - o) / d
								if t1 > t2 then
									t1, t2 = t2, t1
								end
								tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
								if tMin > tMax then
									hit = false
									break
								end
							end
						end
						if hit and tMin < bestT then
							best, bestT = part, tMin
						end
					end
				end
				if best == nil then
					return nil
				end
				return {
					Instance = best,
					Position = origin + direction * bestT,
					Distance = direction.Magnitude * bestT,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
				}
			end,
		},
	}

	behaviors.WorldRoot = {
		methods = {
			BulkMoveTo = function(_root, partList, cframeList, eventMode)
				if type(partList) ~= "table" or type(cframeList) ~= "table" then
					error("HARNESS: BulkMoveTo expects two arrays", 2)
				end
				if #partList ~= #cframeList then
					error("HARNESS: BulkMoveTo partList and cframeList must have the same length", 2)
				end
				local mode = eventMode or Enum.BulkMoveMode.FireAllEvents
				if typeof(mode) ~= "EnumItem" or mode.EnumType ~= Enum.BulkMoveMode then
					error("HARNESS: BulkMoveTo eventMode must be an Enum.BulkMoveMode", 2)
				end
				for index, part in partList do
					if not instances.isInstance(part) or not part:IsA("BasePart") then
						error("HARNESS: BulkMoveTo partList entries must be BaseParts", 2)
					end
					if typeof(cframeList[index]) ~= "CFrame" then
						error("HARNESS: BulkMoveTo cframeList entries must be CFrames", 2)
					end
				end
				world.perf.bulkMoves += 1
				world.perf.bulkMovedParts += #partList
				local names = if mode == Enum.BulkMoveMode.FireCFrameChanged
					then { "CFrame" }
					else { "CFrame", "Position", "Orientation", "Rotation" }
				for index, part in partList do
					local state = stateOf(part)
					state.props.CFrame = cframeList[index]
					for _, name in names do
						local signal = state.propertySignals[name]
						if signal then
							signal:Fire()
						end
						local changed = state.events.Changed
						if changed then
							changed:Fire(name)
						end
					end
				end
			end,
		},
	}

	behaviors.Players = {
		hooks = {
			init = function(_object, state)
				state.props.CharacterAutoLoads = false
				state.props.RespawnTime = 5
				state.props.MaxPlayers = 50
			end,
		},
		methods = {
			GetPlayers = function(players)
				local list = {}
				for _, child in players:GetChildren() do
					if child:IsA("Player") then
						table.insert(list, child)
					end
				end
				return list
			end,
			GetPlayerByUserId = function(players, userId)
				for _, player in players:GetPlayers() do
					if player.UserId == userId then
						return player
					end
				end
				return nil
			end,
			GetPlayerFromCharacter = function(players, character)
				for _, player in players:GetPlayers() do
					if player.Character == character and character ~= nil then
						return player
					end
				end
				return nil
			end,
		},
	}

	behaviors.DataStoreService = {
		methods = {
			GetDataStore = function(_service, name, scope, _options)
				return world.backend:dataStore(world, name, scope)
			end,
			GetGlobalDataStore = function(_service)
				return world.backend:dataStore(world, "__global")
			end,
			GetRequestBudgetForRequestType = function(_service, _requestType)
				return 60 + 40 * #world.game:GetService("Players"):GetPlayers()
			end,
		},
	}

	behaviors.MemoryStoreService = {
		methods = {
			GetSortedMap = function(_service, name)
				if not world.isServer then
					error("InvalidClientAccess: MemoryStoreService must be called from server.", 2)
				end
				return world.memoryStore:sortedMap(world, name)
			end,
		},
	}

	behaviors.TeleportOptions = {
		hooks = {
			init = function(_object, state)
				state.props.ReservedServerId = ""
				state.props.VipServerId = ""
				state.props.ServerInstanceId = ""
				state.props.ReservedServerAccessCode = ""
				state.props.ShouldReserveServer = false
				state.props.ForcePublicServer = false
				state.teleportData = nil
			end,
		},
		methods = {
			SetTeleportData = function(options, data)
				stateOf(options).teleportData = Classes.sanitizeForNetwork(instances, data)
			end,
			GetTeleportData = function(options)
				return Classes.sanitizeForNetwork(instances, stateOf(options).teleportData)
			end,
		},
	}

	behaviors.TeleportService = {
		methods = {
			TeleportAsync = function(service, placeId, players, options)
				if not world.isServer then
					error("TeleportAsync called from Client", 2)
				end
				if type(placeId) ~= "number" or placeId < 0 then
					error("Invalid placeId", 2)
				end
				if type(players) ~= "table" or #players == 0 then
					error("Players empty", 2)
				end
				for _, player in players do
					if not instances.isInstance(player) or stateOf(player).className ~= "Player" then
						error("List of players instances is incorrect", 2)
					end
				end
				if #players > 50 then
					error("HARNESS: TeleportAsync accepts at most 50 players", 2)
				end
				local reservedServerId = ""
				local data = nil
				if options ~= nil then
					if not instances.isInstance(options) or stateOf(options).className ~= "TeleportOptions" then
						error("TeleportOptions not of correct type", 2)
					end
					local props = stateOf(options).props
					local routes = 0
					for _, field in
						{ "ReservedServerId", "VipServerId", "ServerInstanceId", "ReservedServerAccessCode" }
					do
						if props[field] ~= "" then
							routes += 1
						end
					end
					if props.ShouldReserveServer then
						routes += 1
					end
					if routes > 1 then
						error("Incompatible Parameters", 2)
					end
					reservedServerId = props.ReservedServerId
					data = stateOf(options).teleportData
				end
				world.scheduler.task.wait(world.teleport.latency)
				local request = {
					placeId = placeId,
					players = table.clone(players),
					reservedServerId = reservedServerId,
					teleportData = Classes.sanitizeForNetwork(instances, data),
					server = world.jobId,
				}
				table.insert(world.teleport.requests, request)
				local handler = world.teleport.handler
				local outcome, detail = "ok", nil
				if handler then
					outcome, detail = handler(request)
				end
				if outcome == "error" then
					error(detail or "HTTP 500 (injected teleport error)", 2)
				end
				for _, player in players do
					local result = if type(outcome) == "table" then outcome[player.UserId] or "ok" else outcome
					world.scheduler.task.delay(world.teleport.departDelay, function()
						if player.Parent ~= world.game:GetService("Players") then
							return
						end
						if result == "ok" then
							world.players._removePlayer(player)
						elseif result ~= "stall" then
							local retry = instances.new("TeleportOptions")
							stateOf(retry).props.ReservedServerId = reservedServerId
							stateOf(retry).teleportData = Classes.sanitizeForNetwork(instances, data)
							eventOf(service, "TeleportInitFailed"):Fire(
								player,
								result,
								"Teleport failed (injected)",
								placeId,
								retry
							)
						end
					end)
				end
				if reservedServerId ~= "" then
					local result = instances.new("TeleportAsyncResult")
					stateOf(result).props.PrivateServerId = reservedServerId
					return result
				end
				return nil
			end,
		},
	}

	behaviors.MarketplaceService = {
		hooks = {
			init = function(_object, state)
				state.receiptAssignments = 0
				state.prompts = {}
			end,
		},
		set = {
			ProcessReceipt = function(_object, state, callback)
				state.receiptAssignments += 1
				state.props.ProcessReceipt = callback
			end,
		},
		methods = {
			PromptProductPurchase = function(service, player, productId)
				if not world.isServer then
					table.insert(stateOf(service).prompts, { player = player, productId = productId })
					return
				end
				table.insert(stateOf(service).prompts, { player = player, productId = productId, fromServer = true })
			end,
			PromptGamePassPurchase = function(service, player, passId)
				table.insert(stateOf(service).prompts, { player = player, passId = passId })
			end,
			GetProductInfoAsync = function(_service, id, _infoType)
				world.scheduler.task.wait(0.05)
				local info = world.products[id]
				if not info then
					error("Product " .. tostring(id) .. " not found (harness catalog)", 2)
				end
				return table.clone(info)
			end,
			UserOwnsGamePassAsync = function(_service, userId, passId)
				world.scheduler.task.wait(0.05)
				local owners = world.gamePasses[passId] or {}
				return owners[userId] == true
			end,
		},
	}
	behaviors.MarketplaceService.methods.GetProductInfo = behaviors.MarketplaceService.methods.GetProductInfoAsync

	local function logAnalytics(service, kind, player, fields)
		if not world.isServer then
			error(instances.UNSUPPORTED .. ": AnalyticsService events from a client are not simulated", 3)
		end
		if instances.typeof(player) ~= "Instance" or not player:IsA("Player") then
			error("AnalyticsService:" .. kind .. " expects a Player as argument 1", 3)
		end
		for name, spec in fields do
			local value = spec[1]
			local expected = spec[2]
			local optional = spec[3]
			if not (optional and value == nil) and instances.typeof(value) ~= expected then
				error("AnalyticsService:" .. kind .. " expects " .. expected .. " for " .. name, 3)
			end
		end
		local record = { kind = kind, player = player }
		for name, spec in fields do
			record[name] = spec[1]
		end
		table.insert(stateOf(service).analyticsEvents, record)
	end

	behaviors.AnalyticsService = {
		hooks = {
			init = function(_object, state)
				state.analyticsEvents = {}
			end,
		},
		methods = {
			LogEconomyEvent = function(
				service,
				player,
				flowType,
				currencyType,
				amount,
				endingBalance,
				transactionType,
				itemSku,
				customFields
			)
				logAnalytics(service, "LogEconomyEvent", player, {
					flowType = { flowType, "EnumItem" },
					currencyType = { currencyType, "string" },
					amount = { amount, "number" },
					endingBalance = { endingBalance, "number" },
					transactionType = { transactionType, "string" },
					itemSku = { itemSku, "string", true },
					customFields = { customFields, "table", true },
				})
			end,
			LogOnboardingFunnelStepEvent = function(service, player, step, stepName, customFields)
				logAnalytics(service, "LogOnboardingFunnelStepEvent", player, {
					step = { step, "number" },
					stepName = { stepName, "string", true },
					customFields = { customFields, "table", true },
				})
			end,
			LogFunnelStepEvent = function(service, player, funnelName, funnelSessionId, step, stepName, customFields)
				logAnalytics(service, "LogFunnelStepEvent", player, {
					funnelName = { funnelName, "string" },
					funnelSessionId = { funnelSessionId, "string", true },
					step = { step, "number" },
					stepName = { stepName, "string", true },
					customFields = { customFields, "table", true },
				})
			end,
			LogCustomEvent = function(service, player, eventName, value, customFields)
				logAnalytics(service, "LogCustomEvent", player, {
					eventName = { eventName, "string" },
					value = { value, "number", true },
					customFields = { customFields, "table", true },
				})
			end,
		},
	}

	behaviors.PathfindingService = {
		methods = {
			CreatePath = function(_service, params)
				local path = instances.new("Path")
				instances.stateOf(path).params = params
				return path
			end,
		},
	}

	behaviors.RunService = {
		methods = {
			IsServer = function()
				return world.isServer
			end,
			IsClient = function()
				return not world.isServer
			end,
			IsStudio = function()
				return world.isStudio
			end,
			IsRunning = function()
				return true
			end,
			IsRunMode = function()
				return false
			end,
			IsEdit = function()
				return false
			end,
			BindToRenderStep = function(service, name, priority, fn)
				if world.isServer then
					error("BindToRenderStep can only be used from the client", 2)
				end
				if type(name) ~= "string" or type(priority) ~= "number" or type(fn) ~= "function" then
					error("BindToRenderStep expects (string, number, function); use Enum.RenderPriority.X.Value", 2)
				end
				stateOf(service).renderSteps = stateOf(service).renderSteps or {}
				stateOf(service).renderSteps[name] = { priority = priority, fn = fn }
			end,
			UnbindFromRenderStep = function(service, name)
				local steps = stateOf(service).renderSteps
				if steps then
					steps[name] = nil
				end
			end,
		},
	}

	behaviors.HttpService = {
		hooks = {
			init = function(_object, state)
				state.guidCounter = 0
			end,
		},
		methods = {
			GenerateGUID = function(service, wrapInCurlyBraces)
				local state = stateOf(service)
				state.guidCounter += 1
				local hex = string.format(
					"%08x-0000-4000-8000-%012x",
					jobCounter * 65536 + state.guidCounter,
					state.guidCounter
				)
				hex = world.jobId:gsub("%W", "") .. "-" .. hex
				if wrapInCurlyBraces == false then
					return hex
				end
				return "{" .. hex .. "}"
			end,
			JSONEncode = function(_service, value)
				return serde.encode("json", value)
			end,
			JSONDecode = function(_service, text)
				return serde.decode("json", text)
			end,
		},
	}

	behaviors.CollectionService = {
		hooks = {
			init = function(_object, state)
				state.tagAdded = {}
				state.tagRemoved = {}
			end,
		},
		methods = {
			GetTagged = function(_service, tag)
				local tagged = {}
				for _, descendant in world.game:GetDescendants() do
					if descendant:HasTag(tag) then
						table.insert(tagged, descendant)
					end
				end
				return tagged
			end,
			AddTag = function(_service, instance, tag)
				instance:AddTag(tag)
			end,
			RemoveTag = function(_service, instance, tag)
				instance:RemoveTag(tag)
			end,
			HasTag = function(_service, instance, tag)
				return instance:HasTag(tag)
			end,
			GetInstanceAddedSignal = function(service, tag)
				local state = stateOf(service)
				state.tagAdded[tag] = state.tagAdded[tag] or Signal.new(world.scheduler, "TagAdded:" .. tag)
				return state.tagAdded[tag]
			end,
			GetInstanceRemovedSignal = function(service, tag)
				local state = stateOf(service)
				state.tagRemoved[tag] = state.tagRemoved[tag] or Signal.new(world.scheduler, "TagRemoved:" .. tag)
				return state.tagRemoved[tag]
			end,
		},
	}

	behaviors.Debris = {
		methods = {
			AddItem = function(_service, item, lifetime)
				world.scheduler.task.delay(lifetime or 10, function()
					if not instances.isDestroyed(item) then
						item:Destroy()
					end
				end)
			end,
		},
	}

	behaviors.TweenService = {
		methods = {
			Create = function(_service, target, tweenInfo, goals)
				local tween = instances.new("Tween")
				local state = stateOf(tween)
				state.tweenTarget = target
				state.tweenInfo = tweenInfo
				state.goals = table.clone(goals)
				for key in goals do
					if instances.memberKind(stateOf(target).className, key) ~= "property" then
						error(key .. " is not a valid member of " .. stateOf(target).className, 2)
					end
				end
				return tween
			end,
		},
	}

	behaviors.ContextActionService = {
		hooks = {
			init = function(_object, state)
				state.actions = {}
			end,
		},
		methods = {
			BindAction = function(service, name, handler, createTouchButton, ...)
				if world.isServer then
					error("ContextActionService:BindAction can only be used from the client", 2)
				end
				stateOf(service).actions[name] =
					{ handler = handler, touchButton = createTouchButton, inputs = { ... } }
			end,
			BindActionAtPriority = function(service, name, handler, createTouchButton, _priority, ...)
				stateOf(service).actions[name] =
					{ handler = handler, touchButton = createTouchButton, inputs = { ... } }
			end,
			UnbindAction = function(service, name)
				stateOf(service).actions[name] = nil
			end,
			UnbindAllActions = function(service)
				table.clear(stateOf(service).actions)
			end,
			SetTitle = function() end,
			SetImage = function() end,
			SetPosition = function() end,
			SetDescription = function() end,
			GetButton = function()
				return nil
			end,
			_input = function(service, input, inputState)
				local inputObject = {
					KeyCode = if typeof(input) == "EnumItem" and input.EnumType == Enum.KeyCode
						then input
						else Enum.KeyCode.Unknown,
					UserInputType = if typeof(input) == "EnumItem" and input.EnumType == Enum.UserInputType
						then input
						else Enum.UserInputType.Keyboard,
					UserInputState = inputState,
					Position = Vector3.new(),
				}
				local delivered = 0
				for name, action in table.clone(stateOf(service).actions) do
					if table.find(action.inputs, input) then
						delivered += 1
						world.scheduler:spawn(action.handler, name, inputState, inputObject)
					end
				end
				local userInput = world.game:GetService("UserInputService")
				local eventName = if inputState == Enum.UserInputState.Begin
					then "InputBegan"
					elseif inputState == Enum.UserInputState.End then "InputEnded"
					else "InputChanged"
				eventOf(userInput, eventName):Fire(inputObject, false)
				return delivered
			end,
			_boundActions = function(service)
				return stateOf(service).actions
			end,
		},
	}

	behaviors.UserInputService = {
		hooks = {
			init = function(_object, state)
				state.props.TouchEnabled = false
				state.props.KeyboardEnabled = true
				state.props.MouseEnabled = true
				state.props.GamepadEnabled = false
				state.lastInput = Enum.UserInputType.Keyboard
			end,
		},
		methods = {
			GetLastInputType = function(service)
				return stateOf(service).lastInput
			end,
			GetFocusedTextBox = function()
				return nil
			end,
			GetConnectedGamepads = function()
				return {}
			end,
		},
	}

	behaviors.GuiService = {
		methods = {
			GetGuiInset = function()
				return Vector2.new(0, 58), Vector2.new(0, 0)
			end,
			IsTenFootInterface = function()
				return false
			end,
		},
	}
end

local function within(part, list)
	for _, item in list do
		if part == item or part:IsDescendantOf(item) then
			return true
		end
	end
	return false
end

function World:_passesFilter(part, params)
	if params == nil then
		return true
	end
	if params.ExcludeInstances and within(part, params.ExcludeInstances) then
		return false
	end
	if params.IncludeInstances and not within(part, params.IncludeInstances) then
		return false
	end
	local inList = within(part, params.FilterDescendantsInstances or {})
	if params.FilterType == Enum.RaycastFilterType.Include then
		return inList
	end
	return not inList
end

function World:_playersApi()
	local world = self
	local instances = self.instances
	local playersService = self.game:GetService("Players")
	local api = {}
	local nextUserId = 1000

	function api.add(spec: any?)
		spec = spec or {}
		nextUserId += 1
		local player = instances.new("Player")
		local userId = spec.UserId or nextUserId
		player.Name = spec.Name or ("Player" .. userId)
		local props = instances.stateOf(player).props
		props.UserId = userId
		props.DisplayName = player.Name
		props.AccountAge = spec.AccountAge or 365
		instances.stateOf(player).groupRanks = spec.groupRanks or {}
		instances.stateOf(player).joinData = spec.joinData or {}
		player.Parent = playersService
		instances.eventOf(playersService, "PlayerAdded"):Fire(player)
		if spec.character ~= false and (spec.character or playersService.CharacterAutoLoads) then
			api._spawnCharacter(player)
		end
		return player
	end

	function api._spawnCharacter(player)
		local old = player.Character
		if old then
			instances.eventOf(player, "CharacterRemoving"):Fire(old)
			old:Destroy()
		end
		local model = instances.new("Model")
		model.Name = player.Name
		local root = instances.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 2, 1)
		root.Position = world.spawnPosition or Vector3.new(0, 3, 0)
		root.Parent = model
		local head = instances.new("Part")
		head.Name = "Head"
		head.Position = root.Position + Vector3.new(0, 1.5, 0)
		head.Parent = model
		local humanoid = instances.new("Humanoid")
		humanoid.Parent = model
		model.PrimaryPart = root
		instances.stateOf(player).props.Character = model
		model.Parent = world.workspace
		instances.eventOf(player, "CharacterAdded"):Fire(model)
		humanoid.Died:Connect(function()
			if playersService.CharacterAutoLoads and player.Parent == playersService then
				world.scheduler.task.delay(playersService.RespawnTime, function()
					if player.Parent == playersService and player.Character == model then
						api._spawnCharacter(player)
					end
				end)
			end
		end)
		return model
	end
	api.respawn = api._spawnCharacter

	function api._removePlayer(player)
		if player.Parent ~= playersService then
			return
		end
		instances.eventOf(playersService, "PlayerRemoving"):Fire(player)
		local character = player.Character
		if character then
			instances.eventOf(player, "CharacterRemoving"):Fire(character)
			character:Destroy()
			instances.stateOf(player).props.Character = nil
		end
		player.Parent = nil
	end
	api.remove = api._removePlayer

	function api.kickMessage(player)
		return instances.stateOf(player).kicked
	end

	return api
end

function World:_buildEnvironment()
	local world = self
	local instances = self.instances
	local task = self.scheduler.task
	local env = {}
	local shared = {}
	local RandomClass = makeRandom()

	local function note(name)
		world:_noteDeprecated(name)
	end

	env.game = self.game
	env.Game = self.game
	env.workspace = self.workspace
	env.Workspace = self.workspace
	env.task = task
	env.Instance = {
		new = function(className, parent)
			return instances.new(className, parent)
		end,
		fromExisting = function(existing)
			return existing:Clone()
		end,
	}
	env.typeof = instances.typeof
	env.Vector3 = roblox.Vector3
	env.Vector2 = roblox.Vector2
	env.CFrame = CFrameShim
	env.Color3 = roblox.Color3
	env.UDim = roblox.UDim
	env.UDim2 = roblox.UDim2
	env.Enum = roblox.Enum
	env.BrickColor = roblox.BrickColor
	env.NumberRange = roblox.NumberRange
	env.NumberSequence = roblox.NumberSequence
	env.NumberSequenceKeypoint = roblox.NumberSequenceKeypoint
	env.ColorSequence = roblox.ColorSequence
	env.ColorSequenceKeypoint = roblox.ColorSequenceKeypoint
	env.Rect = roblox.Rect
	env.Font = roblox.Font
	env.Ray = roblox.Ray
	env.Region3 = roblox.Region3
	env.PhysicalProperties = roblox.PhysicalProperties
	env.Random = RandomClass
	env.TweenInfo = {
		new = function(time, easingStyle, easingDirection, repeatCount, reverses, delayTime)
			return {
				Time = time or 1,
				EasingStyle = easingStyle or Enum.EasingStyle.Quad,
				EasingDirection = easingDirection or Enum.EasingDirection.Out,
				RepeatCount = repeatCount or 0,
				Reverses = reverses or false,
				DelayTime = delayTime or 0,
			}
		end,
	}
	env.RaycastParams = {
		new = function()
			return {
				FilterDescendantsInstances = {},
				FilterType = Enum.RaycastFilterType.Exclude,
				IgnoreWater = false,
				CollisionGroup = "Default",
				RespectCanCollide = false,
			}
		end,
	}
	env.OverlapParams = {
		new = function()
			return {
				FilterDescendantsInstances = {},
				FilterType = Enum.RaycastFilterType.Exclude,
				MaxParts = 0,
				CollisionGroup = "Default",
				RespectCanCollide = false,
			}
		end,
	}
	env.DateTime = {
		now = function()
			local seconds = world:now()
			return { UnixTimestamp = math.floor(seconds), UnixTimestampMillis = math.floor(seconds * 1000) }
		end,
		fromUnixTimestamp = function(seconds)
			return { UnixTimestamp = seconds, UnixTimestampMillis = seconds * 1000 }
		end,
	}
	env.os = {
		time = function(input)
			if input ~= nil then
				return os.time(input)
			end
			return math.floor(world:now())
		end,
		clock = function()
			return world.scheduler.now
		end,
		date = os.date,
		difftime = os.difftime,
	}
	env.tick = function()
		note("global tick")
		return world:now()
	end
	env.time = function()
		return world.scheduler.now
	end
	env.elapsedTime = env.time
	env.wait = function(seconds)
		note("global wait")
		return task.wait(seconds)
	end
	env.delay = function(seconds, fn)
		note("global delay")
		return task.delay(seconds, fn)
	end
	env.spawn = function(fn)
		note("global spawn")
		return task.defer(fn)
	end
	env.print = function(...)
		local parts = {}
		for index = 1, select("#", ...) do
			parts[index] = tostring((select(index, ...)))
		end
		table.insert(world.output, { kind = "print", message = table.concat(parts, " ") })
	end
	env.warn = function(...)
		local parts = {}
		for index = 1, select("#", ...) do
			parts[index] = tostring((select(index, ...)))
		end
		table.insert(world.output, { kind = "warn", message = table.concat(parts, " ") })
	end
	env._G = {}
	env.shared = shared
	local builtins = {
		math = math,
		string = string,
		table = table,
		coroutine = coroutine,
		utf8 = utf8,
		bit32 = bit32,
		buffer = buffer,
		debug = debug,
		select = select,
		pairs = pairs,
		ipairs = ipairs,
		next = next,
		type = type,
		tostring = tostring,
		tonumber = tonumber,
		error = error,
		assert = assert,
		pcall = pcall,
		xpcall = xpcall,
		setmetatable = setmetatable,
		getmetatable = getmetatable,
		rawget = rawget,
		rawset = rawset,
		rawequal = rawequal,
		rawlen = rawlen,
		unpack = table.unpack,
		newproxy = newproxy,
		gcinfo = gcinfo,
		vector = vector,
	}
	for name, value in builtins do
		env[name] = value
	end
	return env
end

function World:mountProject(projectRoot: string)
	self.projectRoot = projectRoot
	mount(self.game, projectRoot, self.instances.new, function(instance, source, path)
		self:setSource(instance, source, path)
	end)
end

function World:setSource(scriptInstance, source: string, debugName: string?)
	local state = self.instances.stateOf(scriptInstance)
	state.sourceText = source
	state.sourcePath = debugName or scriptInstance:GetFullName()
end

function World:find(path: string)
	local current = self.game
	for segment in path:gmatch("[^%.]+") do
		local nextInstance = current:FindFirstChild(segment)
		if nextInstance == nil then
			if current == self.game then
				nextInstance = self.game:GetService(segment)
			else
				error("Cannot find " .. segment .. " in " .. current:GetFullName() .. " (path " .. path .. ")", 2)
			end
		end
		current = nextInstance
	end
	return current
end

function World:_requireModule(moduleScript, requiringScript)
	local instances = self.instances
	if type(moduleScript) == "string" then
		moduleScript = self:_resolveStringRequire(moduleScript, requiringScript)
	end
	if not instances.isInstance(moduleScript) or moduleScript.ClassName ~= "ModuleScript" then
		error("Attempted to call require with invalid argument(s).", 3)
	end
	local cached = self.moduleCache[moduleScript]
	if cached then
		return cached.value
	end
	if self.loading[moduleScript] then
		error("Requested module was required recursively: " .. moduleScript:GetFullName(), 3)
	end
	local state = instances.stateOf(moduleScript)
	local source = state.sourceText
	if source == nil then
		error("ModuleScript has no source: " .. moduleScript:GetFullName(), 3)
	end
	self.loading[moduleScript] = true
	local chunk = self:_load(source, moduleScript, state.sourcePath)
	local results = table.pack(pcall(chunk))
	self.loading[moduleScript] = nil
	if not results[1] then
		error(
			"Requested module experienced an error while loading: "
				.. moduleScript:GetFullName()
				.. "\n"
				.. tostring(results[2]),
			3
		)
	end
	if results.n ~= 2 then
		error("Module code did not return exactly one value: " .. moduleScript:GetFullName(), 3)
	end
	self.moduleCache[moduleScript] = { value = results[2] }
	return results[2]
end

function World:_resolveStringRequire(path: string, requiringScript)
	local current
	local rest = path
	if path:sub(1, 6) == "@self/" then
		current = requiringScript
		rest = path:sub(7)
	elseif path:sub(1, 2) == "./" then
		current = requiringScript.Parent
		rest = path:sub(3)
	elseif path:sub(1, 3) == "../" then
		current = requiringScript.Parent
		while rest:sub(1, 3) == "../" do
			current = current.Parent
			rest = rest:sub(4)
		end
	else
		error("Unsupported require path '" .. path .. "' (harness supports ./, ../ and @self/)", 4)
	end
	for segment in rest:gmatch("[^/]+") do
		if segment == ".." then
			current = current.Parent
		else
			current = current:FindFirstChild(segment)
			if current == nil then
				error("Could not resolve require path '" .. path .. "'", 4)
			end
		end
	end
	return current
end

function World:_load(source: string, scriptInstance, debugPath: string?)
	local world = self
	local scriptEnv = setmetatable({
		script = scriptInstance,
		require = function(target)
			return world:_requireModule(target, scriptInstance)
		end,
	}, { __index = self.env })
	local name = debugPath or scriptInstance:GetFullName()
	if self.projectRoot and name:sub(1, #self.projectRoot) == self.projectRoot then
		name = name:sub(#self.projectRoot + 2)
	end
	return luau.load(
		source,
		{ debugName = name, environment = scriptEnv, injectGlobals = false, codegenEnabled = false }
	)
end

function World:require(path: string)
	local target = self:find(path)
	local result
	self:call(function()
		result = self:_requireModule(target, nil)
	end)
	return result
end

function World:runScript(target)
	if type(target) == "string" then
		target = self:find(target)
	end
	local state = self.instances.stateOf(target)
	local source = state.sourceText
	assert(source, "script has no source")
	local chunk = self:_load(source, target, state.sourcePath)
	return self.scheduler:spawn(chunk)
end

function World:call(fn, ...)
	local results
	local failure
	local thread = coroutine.create(function(...)
		local packed = table.pack(xpcall(fn, function(message)
			return debug.traceback(tostring(message), 2)
		end, ...))
		if packed[1] then
			results = packed
		else
			failure = packed[2]
		end
	end)
	self.scheduler:spawn(thread, ...)
	local finished = self.scheduler:run(function()
		return results ~= nil or failure ~= nil
	end, 7200)
	if failure then
		error(failure, 2)
	end
	if not finished then
		error("World:call did not finish (thread still yielding after 2 hours of virtual time)", 2)
	end
	return table.unpack(results, 2, results.n)
end

function World:start(fn, ...)
	local handle = { finished = false }
	local thread = coroutine.create(function(...)
		local packed = table.pack(pcall(fn, ...))
		handle.finished = true
		handle.ok = packed[1]
		handle.values = packed
	end)
	self.scheduler:spawn(thread, ...)
	function handle.result()
		if not handle.finished then
			error("handle has not finished", 2)
		end
		if not handle.ok then
			error(handle.values[2], 2)
		end
		return table.unpack(handle.values, 2, handle.values.n)
	end
	return handle
end

function World:advance(seconds: number)
	self.scheduler:advance(seconds)
end

function World:settle(maxSeconds: number?)
	self.scheduler:run(function()
		return self.scheduler:pending() == 0
	end, maxSeconds or 120)
end

function World:renderSteps(): { { name: string, priority: number } }
	local steps = self.instances.stateOf(self.game:GetService("RunService")).renderSteps or {}
	local ordered = {}
	for name, binding in steps do
		table.insert(ordered, { name = name, priority = binding.priority, fn = binding.fn })
	end
	table.sort(ordered, function(a, b)
		if a.priority ~= b.priority then
			return a.priority < b.priority
		end
		return a.name < b.name
	end)
	return ordered
end

function World:step(frames: number?, dt: number?)
	local runService = self.game:GetService("RunService")
	local heartbeat = self.instances.eventOf(runService, "Heartbeat")
	local stepped = self.instances.eventOf(runService, "Stepped")
	local preRender = if self.isServer then nil else self.instances.eventOf(runService, "PreRender")
	local renderStepped = if self.isServer then nil else self.instances.eventOf(runService, "RenderStepped")
	local delta = dt or 1 / 60
	for _ = 1, frames or 1 do
		self.scheduler:advance(delta)
		for _, binding in self:renderSteps() do
			local current = self.instances.stateOf(runService).renderSteps[binding.name]
			if current and current.fn == binding.fn then
				local ok, err = pcall(binding.fn, delta)
				if not ok then
					table.insert(self.scheduler.errors, "render step " .. binding.name .. ": " .. tostring(err))
				end
			end
		end
		if preRender and renderStepped then
			preRender:Fire(delta)
			renderStepped:Fire(delta)
		end
		stepped:Fire(self.scheduler.now, delta)
		heartbeat:Fire(delta)
	end
end

function World:shutdown(reason: any?): (boolean, number)
	local remaining = #self.closeCallbacks
	local started = self.scheduler.now
	for _, callback in self.closeCallbacks do
		self.scheduler:spawn(function()
			local ok, err = pcall(callback, reason or Enum.CloseReason.Unknown)
			if not ok then
				table.insert(self.scheduler.errors, "BindToClose callback error: " .. tostring(err))
			end
			remaining -= 1
		end)
	end
	local finished = self.scheduler:run(function()
		return remaining == 0
	end, 30)
	return finished, self.scheduler.now - started
end

function World:deliverReceipt(receipt, maxSeconds: number?)
	local service = self.game:GetService("MarketplaceService")
	local callback = service.ProcessReceipt
	if callback == nil then
		return nil, "ProcessReceipt not set"
	end
	local decision, failure
	local done = false
	self.scheduler:spawn(function()
		local ok, value = pcall(callback, table.clone(receipt))
		if ok then
			decision = value
		else
			failure = value
		end
		done = true
	end)
	self.scheduler:run(function()
		return done
	end, maxSeconds or 120)
	return decision, failure
end

function World:receiptAssignments(): number
	return self.instances.stateOf(self.game:GetService("MarketplaceService")).receiptAssignments
end

function World:analyticsEvents(): { any }
	return self.instances.stateOf(self.game:GetService("AnalyticsService")).analyticsEvents
end

function World:liveConnections(filter: ((any) -> boolean)?): number
	local total = 0
	for _, signal in self.signals do
		if filter == nil or filter(signal) then
			total += signal:connectionCount()
		end
	end
	return total
end

function World:signalOf(instance, eventName: string)
	return self.instances.eventOf(instance, eventName)
end

function World:uncaughtErrors(): { string }
	return self.scheduler.errors
end

function World:warningsMatching(pattern: string): number
	local count = 0
	for _, entry in self.output do
		if entry.kind == "warn" and entry.message:find(pattern) then
			count += 1
		end
	end
	return count
end

function World:makeRemote(className: string, name: string, parent: any?)
	local remote = self.instances.new(className)
	remote.Name = name
	remote.Parent = parent or self.game:GetService("ReplicatedStorage")
	return remote
end

return World
