--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

export type FieldValue = string | number | boolean
export type Fields = { [number]: FieldValue }
export type FlowDirection = "source" | "sink"

export type Flow = {
	flow: FlowDirection,
	currency: string,
	transactionType: string | EnumItem,
	amount: number?,
	sku: string?,
	fields: Fields?,
}

export type GrantSpec = {
	currency: string,
	sku: string?,
	transactionType: string?,
	fields: Fields?,
}

export type Grant = (data: { [string]: any }, receipt: any) -> ()

export type Options = {
	analytics: any?,
	clock: (() -> number)?,
	playerCount: (() -> number)?,
	generateId: (() -> string)?,
	requestsPerMinute: ((playerCount: number) -> number)?,
	balance: ((data: { [string]: any }, currency: string) -> number?)?,
	maxEventNames: number?,
	maxCurrencies: number?,
	maxTransactionTypes: number?,
	maxSkus: number?,
	maxFunnels: number?,
	maxFieldCombinations: number?,
	maxSessionsPerFunnel: number?,
	maxNameLength: number?,
	maxFieldLength: number?,
	privacyGuard: boolean?,
}

export type Counters = {
	sent: number,
	failed: number,
	invalid: number,
	cardinality: number,
	rateLimited: number,
	duplicate: number,
	privacy: number,
	inactive: number,
	fieldsStripped: number,
	skuStripped: number,
}

type FunnelState = { order: { string }, steps: { [string]: { [number]: boolean } } }
type PlayerState = { onboarding: { [number]: boolean }, funnels: { [string]: FunnelState } }
type PendingGrant = { userId: number, spec: GrantSpec, previous: number?, ending: number? }
type Prepared = { dictionary: { [string]: string }?, combination: string? }

local MAX_STEP = 100
local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}
local SOURCE_ONLY = { IAP = true, TimedReward = true, Onboarding = true }
local SINK_ONLY = { ContextualPurchase = true }

local function defaultBalance(data: { [string]: any }, currency: string): number?
	local value = data[currency]
	return if type(value) == "number" then value else nil
end

local function defaultRequests(playerCount: number): number
	return 120 + 20 * playerCount
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local Telemetry = {}
Telemetry.__index = Telemetry

export type Telemetry = typeof(setmetatable(
	{} :: {
		_analytics: any,
		_clock: () -> number,
		_playerCount: () -> number,
		_generateId: () -> string,
		_requestsPerMinute: (playerCount: number) -> number,
		_balance: (data: { [string]: any }, currency: string) -> number?,
		_limits: {
			eventNames: number,
			currencies: number,
			transactionTypes: number,
			skus: number,
			funnels: number,
			fieldCombinations: number,
			sessionsPerFunnel: number,
			nameLength: number,
			fieldLength: number,
		},
		_privacyGuard: boolean,
		_seen: {
			eventNames: { [string]: boolean },
			currencies: { [string]: boolean },
			transactionTypes: { [string]: boolean },
			skus: { [string]: boolean },
			funnels: { [string]: boolean },
			fieldCombinations: { [string]: boolean },
		},
		_seenCounts: { [string]: number },
		_players: { [Player]: PlayerState },
		_grants: { [string]: PendingGrant },
		_tokens: number,
		_refilledAt: number,
		_counters: Counters,
		_lastFailure: string?,
		_connection: RBXScriptConnection?,
	},
	Telemetry
))

local function positiveInteger(value: number?, default: number, label: string): number
	local result = value or default
	assert(isFinite(result) and result >= 0 and result % 1 == 0, label .. " must be a non-negative integer")
	return result
end

function Telemetry.new(options: Options?): Telemetry
	local config: Options = options or {}
	local self = setmetatable({
		_analytics = config.analytics or game:GetService("AnalyticsService"),
		_clock = config.clock or os.clock,
		_playerCount = config.playerCount or function()
			return #Players:GetPlayers()
		end,
		_generateId = config.generateId or function(): string
			return HttpService:GenerateGUID(false)
		end,
		_requestsPerMinute = config.requestsPerMinute or defaultRequests,
		_balance = config.balance or defaultBalance,
		_limits = {
			eventNames = positiveInteger(config.maxEventNames, 100, "maxEventNames"),
			currencies = positiveInteger(config.maxCurrencies, 5, "maxCurrencies"),
			transactionTypes = positiveInteger(config.maxTransactionTypes, 20, "maxTransactionTypes"),
			skus = positiveInteger(config.maxSkus, 100, "maxSkus"),
			funnels = positiveInteger(config.maxFunnels, 10, "maxFunnels"),
			fieldCombinations = positiveInteger(config.maxFieldCombinations, 8000, "maxFieldCombinations"),
			sessionsPerFunnel = math.max(1, positiveInteger(config.maxSessionsPerFunnel, 10, "maxSessionsPerFunnel")),
			nameLength = math.max(1, positiveInteger(config.maxNameLength, 50, "maxNameLength")),
			fieldLength = math.max(1, positiveInteger(config.maxFieldLength, 50, "maxFieldLength")),
		},
		_privacyGuard = config.privacyGuard ~= false,
		_seen = {
			eventNames = {},
			currencies = {},
			transactionTypes = {},
			skus = {},
			funnels = {},
			fieldCombinations = {},
		},
		_seenCounts = {
			eventNames = 0,
			currencies = 0,
			transactionTypes = 0,
			skus = 0,
			funnels = 0,
			fieldCombinations = 0,
		},
		_players = {},
		_grants = {},
		_tokens = 0,
		_refilledAt = 0,
		_counters = {
			sent = 0,
			failed = 0,
			invalid = 0,
			cardinality = 0,
			rateLimited = 0,
			duplicate = 0,
			privacy = 0,
			inactive = 0,
			fieldsStripped = 0,
			skuStripped = 0,
		},
		_lastFailure = nil :: string?,
		_connection = nil :: RBXScriptConnection?,
	}, Telemetry)
	self._refilledAt = self._clock()
	self._tokens = self:_capacity()
	return self
end

function Telemetry.counters(self: Telemetry): Counters
	return table.clone(self._counters)
end

function Telemetry.lastFailure(self: Telemetry): string?
	return self._lastFailure
end

function Telemetry.newSessionId(self: Telemetry): string
	return self._generateId()
end

function Telemetry._drop(self: Telemetry, counter: string, reason: string): (boolean, string?)
	local counters = self._counters :: any
	counters[counter] += 1
	return false, reason
end

function Telemetry._isName(self: Telemetry, value: any): boolean
	return type(value) == "string"
		and #value >= 1
		and #value <= self._limits.nameLength
		and utf8.len(value) ~= nil
		and string.find(value, "%c") == nil
end

function Telemetry._activePlayer(_self: Telemetry, player: any): (boolean, boolean)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return false, false
	end
	return true, player.Parent ~= nil
end

function Telemetry._exposes(self: Telemetry, player: Player, value: string): boolean
	if not self._privacyGuard then
		return false
	end
	local lowered = string.lower(value)
	for _, identity in { player.Name, player.DisplayName } do
		if #identity >= 3 and string.find(lowered, string.lower(identity), 1, true) then
			return true
		end
	end
	local userId = tostring(player.UserId)
	return #userId >= 6 and string.find(value, userId, 1, true) ~= nil
end

function Telemetry._prepareFields(self: Telemetry, player: Player, fields: any): (Prepared?, string?)
	if fields == nil then
		return {}, nil
	end
	if type(fields) ~= "table" then
		return nil, "invalid"
	end
	local values: { string } = { "", "", "" }
	local dictionary: { [string]: string } = {}
	local any = false
	for key, raw in fields do
		if type(key) ~= "number" or FIELD_KEYS[key] == nil then
			return nil, "invalid"
		end
		local text: string
		if type(raw) == "string" then
			text = raw
		elseif type(raw) == "boolean" or isFinite(raw) then
			text = tostring(raw)
		else
			return nil, "invalid"
		end
		if #text < 1 or #text > self._limits.fieldLength or utf8.len(text) == nil or string.find(text, "%c") then
			return nil, "invalid"
		end
		if self:_exposes(player, text) then
			return nil, "privacy"
		end
		values[key] = text
		dictionary[FIELD_KEYS[key]] = text
		any = true
	end
	if not any then
		return {}, nil
	end
	return { dictionary = dictionary, combination = table.concat(values, "\0") }, nil
end

function Telemetry._fits(self: Telemetry, set: string, key: string): boolean
	local seen = (self._seen :: any)[set]
	return seen[key] or self._seenCounts[set] < (self._limits :: any)[set]
end

function Telemetry._remember(self: Telemetry, set: string, key: string)
	local seen = (self._seen :: any)[set]
	if not seen[key] then
		seen[key] = true
		self._seenCounts[set] += 1
	end
end

function Telemetry._capacity(self: Telemetry): number
	local ok, capacity = pcall(function()
		return self._requestsPerMinute(self._playerCount())
	end)
	if not ok or not isFinite(capacity) or capacity < 0 then
		return 0
	end
	return capacity
end

function Telemetry._takeToken(self: Telemetry): boolean
	local now = self._clock()
	local capacity = self:_capacity()
	local elapsed = math.max(0, now - self._refilledAt)
	self._refilledAt = now
	self._tokens = math.min(capacity, self._tokens + elapsed * capacity / 60)
	if self._tokens < 1 then
		return false
	end
	self._tokens -= 1
	return true
end

function Telemetry._dispatch(self: Telemetry, method: string, ...: any)
	self._counters.sent += 1
	local analytics = self._analytics
	local args = table.pack(...)
	task.spawn(function()
		local ok, err = pcall(function()
			analytics[method](analytics, table.unpack(args, 1, args.n))
		end)
		if not ok then
			local message = method .. ": " .. tostring(err)
			self._counters.failed += 1
			self._lastFailure = message
			if self._counters.failed == 1 then
				warn("[Telemetry] " .. message)
			end
		end
	end)
end

function Telemetry._state(self: Telemetry, player: Player): PlayerState
	local state = self._players[player]
	if state == nil then
		state = { onboarding = {}, funnels = {} }
		self._players[player] = state
	end
	return state
end

function Telemetry._economy(
	self: Telemetry,
	player: any,
	direction: FlowDirection,
	currency: any,
	amount: any,
	endingBalance: any,
	transactionType: any,
	sku: any,
	fields: any
): (boolean, string?)
	local isPlayer, active = self:_activePlayer(player)
	if not isPlayer then
		return self:_drop("invalid", "invalid player")
	elseif not active then
		return self:_drop("inactive", "player left")
	end
	local typeName: any = transactionType
	if typeof(transactionType) == "EnumItem" then
		typeName = if transactionType.EnumType == Enum.AnalyticsEconomyTransactionType
			then transactionType.Name
			else nil
	end
	if direction ~= "source" and direction ~= "sink" then
		return self:_drop("invalid", "invalid flow")
	elseif not self:_isName(currency) then
		return self:_drop("invalid", "invalid currency")
	elseif not isFinite(amount) or amount <= 0 then
		return self:_drop("invalid", "invalid amount")
	elseif not isFinite(endingBalance) or endingBalance < 0 then
		return self:_drop("invalid", "invalid ending balance")
	elseif not self:_isName(typeName) then
		return self:_drop("invalid", "invalid transaction type")
	elseif direction == "sink" and SOURCE_ONLY[typeName] or direction == "source" and SINK_ONLY[typeName] then
		return self:_drop("invalid", "transaction type does not match flow")
	elseif sku ~= nil and not self:_isName(sku) then
		return self:_drop("invalid", "invalid sku")
	end
	local prepared, problem = self:_prepareFields(player, fields)
	if prepared == nil then
		return self:_drop(problem or "invalid", "invalid fields")
	end
	for _, text in { currency, typeName, sku } do
		if self:_exposes(player, text) then
			return self:_drop("privacy", "identifying value")
		end
	end
	if not self:_fits("currencies", currency) or not self:_fits("transactionTypes", typeName) then
		return self:_drop("cardinality", "cardinality cap")
	end
	if not self:_takeToken() then
		return self:_drop("rateLimited", "rate limited")
	end
	self:_remember("currencies", currency)
	self:_remember("transactionTypes", typeName)
	local skuArg: string? = sku
	if sku ~= nil then
		if self:_fits("skus", sku) then
			self:_remember("skus", sku)
		else
			skuArg = nil
			self._counters.skuStripped += 1
		end
	end
	local dictionary = self:_admitFields(prepared)
	local flowType = if direction == "source"
		then Enum.AnalyticsEconomyFlowType.Source
		else Enum.AnalyticsEconomyFlowType.Sink
	self:_dispatch("LogEconomyEvent", player, flowType, currency, amount, endingBalance, typeName, skuArg, dictionary)
	return true, nil
end

function Telemetry._admitFields(self: Telemetry, prepared: Prepared): { [string]: string }?
	local combination = prepared.combination
	if combination == nil then
		return nil
	end
	if self:_fits("fieldCombinations", combination) then
		self:_remember("fieldCombinations", combination)
		return prepared.dictionary
	end
	self._counters.fieldsStripped += 1
	return nil
end

function Telemetry.source(
	self: Telemetry,
	player: Player,
	currency: string,
	amount: number,
	endingBalance: number,
	transactionType: string | EnumItem,
	sku: string?,
	fields: Fields?
): (boolean, string?)
	return self:_economy(player, "source", currency, amount, endingBalance, transactionType, sku, fields)
end

function Telemetry.sink(
	self: Telemetry,
	player: Player,
	currency: string,
	amount: number,
	endingBalance: number,
	transactionType: string | EnumItem,
	sku: string?,
	fields: Fields?
): (boolean, string?)
	return self:_economy(player, "sink", currency, amount, endingBalance, transactionType, sku, fields)
end

function Telemetry._step(
	self: Telemetry,
	player: any,
	funnelName: string?,
	sessionId: any,
	step: any,
	stepName: any,
	fields: any
): (boolean, string?)
	local isPlayer, active = self:_activePlayer(player)
	if not isPlayer then
		return self:_drop("invalid", "invalid player")
	elseif not active then
		return self:_drop("inactive", "player left")
	elseif type(step) ~= "number" or step % 1 ~= 0 or step < 1 or step > MAX_STEP then
		return self:_drop("invalid", "invalid step")
	elseif funnelName ~= nil and not self:_isName(funnelName) then
		return self:_drop("invalid", "invalid funnel name")
	elseif sessionId ~= nil and not self:_isName(sessionId) then
		return self:_drop("invalid", "invalid session id")
	elseif stepName ~= nil and not self:_isName(stepName) then
		return self:_drop("invalid", "invalid step name")
	end
	local prepared, problem = self:_prepareFields(player, fields)
	if prepared == nil then
		return self:_drop(problem or "invalid", "invalid fields")
	end
	if
		funnelName ~= nil and self:_exposes(player, funnelName)
		or stepName ~= nil and self:_exposes(player, stepName)
	then
		return self:_drop("privacy", "identifying value")
	end
	if funnelName ~= nil and not self:_fits("funnels", funnelName) then
		return self:_drop("cardinality", "cardinality cap")
	end
	local state = self:_state(player)
	local steps: { [number]: boolean }
	local funnel: FunnelState? = nil
	local sessionKey = sessionId or ""
	if funnelName == nil then
		steps = state.onboarding
	else
		funnel = state.funnels[funnelName]
		local existing = funnel and funnel.steps[sessionKey]
		steps = existing or {}
	end
	if steps[step] then
		return self:_drop("duplicate", "step already logged")
	end
	if not self:_takeToken() then
		return self:_drop("rateLimited", "rate limited")
	end
	if funnelName ~= nil then
		self:_remember("funnels", funnelName)
		local current: FunnelState = funnel or { order = {}, steps = {} }
		state.funnels[funnelName] = current
		if current.steps[sessionKey] == nil then
			current.steps[sessionKey] = steps
			table.insert(current.order, sessionKey)
			while #current.order > self._limits.sessionsPerFunnel do
				local evicted = table.remove(current.order, 1)
				if evicted ~= nil then
					current.steps[evicted] = nil
				end
			end
		end
	end
	steps[step] = true
	local dictionary = self:_admitFields(prepared)
	if funnelName == nil then
		self:_dispatch("LogOnboardingFunnelStepEvent", player, step, stepName, dictionary)
	else
		self:_dispatch("LogFunnelStepEvent", player, funnelName, sessionId, step, stepName, dictionary)
	end
	return true, nil
end

function Telemetry.onboardingStep(
	self: Telemetry,
	player: Player,
	step: number,
	stepName: string?,
	fields: Fields?
): (boolean, string?)
	return self:_step(player, nil, nil, step, stepName, fields)
end

function Telemetry.funnelStep(
	self: Telemetry,
	player: Player,
	funnelName: string,
	sessionId: string?,
	step: number,
	stepName: string?,
	fields: Fields?
): (boolean, string?)
	if funnelName == nil then
		return self:_drop("invalid", "invalid funnel name")
	end
	return self:_step(player, funnelName, sessionId, step, stepName, fields)
end

function Telemetry.event(
	self: Telemetry,
	player: Player,
	eventName: string,
	value: number?,
	fields: Fields?
): (boolean, string?)
	local isPlayer, active = self:_activePlayer(player)
	if not isPlayer then
		return self:_drop("invalid", "invalid player")
	elseif not active then
		return self:_drop("inactive", "player left")
	elseif not self:_isName(eventName) then
		return self:_drop("invalid", "invalid event name")
	elseif value ~= nil and not isFinite(value) then
		return self:_drop("invalid", "invalid value")
	end
	local prepared, problem = self:_prepareFields(player, fields)
	if prepared == nil then
		return self:_drop(problem or "invalid", "invalid fields")
	end
	if self:_exposes(player, eventName) then
		return self:_drop("privacy", "identifying value")
	end
	if not self:_fits("eventNames", eventName) then
		return self:_drop("cardinality", "cardinality cap")
	end
	if not self:_takeToken() then
		return self:_drop("rateLimited", "rate limited")
	end
	self:_remember("eventNames", eventName)
	self:_dispatch("LogCustomEvent", player, eventName, value or 1, self:_admitFields(prepared))
	return true, nil
end

function Telemetry.commit(
	self: Telemetry,
	player: Player,
	profile: any,
	mutate: (data: { [string]: any }) -> { Flow }?
): (boolean, { Flow }?)
	local before = profile.Data
	local flows: { Flow }? = nil
	local version = profile:update(function(data)
		flows = mutate(data)
	end)
	if version == nil then
		return false, nil
	end
	if flows ~= nil then
		local after = profile.Data
		for _, flow in flows do
			local ending = self._balance(after, flow.currency)
			local amount = flow.amount
			if amount == nil then
				local previous = self._balance(before, flow.currency)
				if previous ~= nil and ending ~= nil then
					local delta = ending - previous
					amount = if flow.flow == "source" then delta else -delta
				end
			end
			self:_economy(player, flow.flow, flow.currency, amount, ending, flow.transactionType, flow.sku, flow.fields)
		end
	end
	return true, flows
end

function Telemetry.purchases(
	self: Telemetry,
	products: { [number]: Grant },
	specs: { [number]: GrantSpec }
): ({ [number]: Grant }, (player: Player, receipt: any) -> ())
	local wrapped = table.clone(products)
	for productId, spec in specs do
		local grant = products[productId]
		assert(grant ~= nil, "no grant for product " .. tostring(productId))
		wrapped[productId] = function(data: { [string]: any }, receipt: any)
			local previous = self._balance(data, spec.currency)
			grant(data, receipt)
			self._grants[receipt.PurchaseId] = {
				userId = receipt.PlayerId,
				spec = spec,
				previous = previous,
				ending = self._balance(data, spec.currency),
			}
		end
	end
	local function onGranted(player: Player, receipt: any)
		local pending = self._grants[receipt.PurchaseId]
		if pending == nil then
			return
		end
		self._grants[receipt.PurchaseId] = nil
		local amount = if pending.previous ~= nil and pending.ending ~= nil
			then pending.ending - pending.previous
			else nil
		local spec = pending.spec
		self:_economy(
			player,
			"source",
			spec.currency,
			amount,
			pending.ending,
			spec.transactionType or Enum.AnalyticsEconomyTransactionType.IAP.Name,
			spec.sku,
			spec.fields
		)
	end
	return wrapped, onGranted
end

function Telemetry.playerRemoving(self: Telemetry, player: Player)
	self._players[player] = nil
	task.defer(function()
		self._players[player] = nil
	end)
	for purchaseId, pending in self._grants do
		if pending.userId == player.UserId then
			self._grants[purchaseId] = nil
		end
	end
end

function Telemetry.start(self: Telemetry): Telemetry
	assert(self._connection == nil, "Telemetry already started")
	self._connection = Players.PlayerRemoving:Connect(function(player: Player)
		self:playerRemoving(player)
	end)
	return self
end

function Telemetry.stop(self: Telemetry)
	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end
end

return Telemetry
