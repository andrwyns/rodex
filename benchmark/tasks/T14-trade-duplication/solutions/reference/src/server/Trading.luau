--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

export type Items = { [string]: number }

export type Options = {
	remote: RemoteEvent,
	getItems: (player: Player) -> Items?,
	maxLines: number,
	confirmDelay: number,
	onTraded: ((a: Player, b: Player, tradeId: string) -> ())?,
}

type Side = {
	player: Player,
	offer: Items,
	accepted: boolean,
}

type Trade = {
	id: string,
	revision: number,
	sides: { Side },
	bothAcceptedAt: number?,
}

type Status = "open" | "completed" | "cancelled"

local Trading = {}
Trading.__index = Trading

export type Trading = typeof(setmetatable(
	{} :: {
		_options: Options,
		_tradeOf: { [Player]: Trade },
		_connections: { RBXScriptConnection },
	},
	Trading
))

function Trading.new(options: Options): Trading
	assert(
		options.maxLines >= 1 and options.confirmDelay >= 0,
		"maxLines must be positive and confirmDelay not negative"
	)
	return setmetatable({ _options = options, _tradeOf = {}, _connections = {} }, Trading)
end

local function isWholeCount(value: unknown): boolean
	return typeof(value) == "number" and value >= 1 and value == math.floor(value) and value < math.huge
end

local function owns(items: Items?, offer: Items): boolean
	if items == nil then
		return false
	end
	for itemId, count in offer do
		local owned = items[itemId]
		if typeof(owned) ~= "number" or owned < count then
			return false
		end
	end
	return true
end

local function parseOffer(raw: unknown, items: Items?, maxLines: number): Items?
	if items == nil or typeof(raw) ~= "table" then
		return nil
	end
	local offer: Items = {}
	local lines = 0
	for key, value in raw :: { [unknown]: unknown } do
		lines += 1
		if lines > maxLines or typeof(key) ~= "string" or not isWholeCount(value) then
			return nil
		end
		offer[key] = value :: number
	end
	if not owns(items, offer) then
		return nil
	end
	return offer
end

local function copyOffer(offer: Items): Items
	return table.clone(offer)
end

local function isPresent(player: Player): boolean
	return player.Parent == Players
end

function Trading._send(self: Trading, trade: Trade, status: Status)
	local sides = trade.sides
	for index, side in sides do
		local other = sides[3 - index]
		if isPresent(side.player) then
			self._options.remote:FireClient(side.player, "state", {
				tradeId = trade.id,
				revision = trade.revision,
				status = status,
				partner = other.player.UserId,
				yourOffer = copyOffer(side.offer),
				theirOffer = copyOffer(other.offer),
				youAccepted = side.accepted,
				theyAccepted = other.accepted,
			})
		end
	end
end

function Trading._finish(self: Trading, trade: Trade, status: Status)
	local active = false
	for _, side in trade.sides do
		if self._tradeOf[side.player] == trade then
			self._tradeOf[side.player] = nil
			active = true
		end
	end
	if not active then
		return
	end
	self:_send(trade, status)
end

function Trading._request(self: Trading, player: Player, target: unknown)
	if typeof(target) ~= "Instance" or not target:IsA("Player") then
		return
	end
	local other = target :: Player
	local getItems = self._options.getItems
	if
		other == player
		or not isPresent(player)
		or not isPresent(other)
		or self._tradeOf[player] ~= nil
		or self._tradeOf[other] ~= nil
		or getItems(player) == nil
		or getItems(other) == nil
	then
		return
	end
	local trade: Trade = {
		id = HttpService:GenerateGUID(false),
		revision = 1,
		sides = {
			{ player = player, offer = {}, accepted = false },
			{ player = other, offer = {}, accepted = false },
		},
		bothAcceptedAt = nil,
	}
	self._tradeOf[player] = trade
	self._tradeOf[other] = trade
	self:_send(trade, "open")
end

function Trading._offer(self: Trading, trade: Trade, side: Side, raw: unknown)
	local offer = parseOffer(raw, self._options.getItems(side.player), self._options.maxLines)
	if offer == nil then
		return
	end
	side.offer = offer
	trade.revision += 1
	for _, each in trade.sides do
		each.accepted = false
	end
	trade.bothAcceptedAt = nil
	self:_send(trade, "open")
end

function Trading._accept(self: Trading, trade: Trade, side: Side, revision: unknown)
	if typeof(revision) ~= "number" or revision ~= trade.revision or side.accepted then
		return
	end
	side.accepted = true
	if trade.sides[1].accepted and trade.sides[2].accepted then
		trade.bothAcceptedAt = os.clock()
	end
	self:_send(trade, "open")
end

function Trading._confirm(self: Trading, trade: Trade)
	local since = trade.bothAcceptedAt
	if since == nil or os.clock() - since < self._options.confirmDelay then
		return
	end
	local first, second = trade.sides[1], trade.sides[2]
	local getItems = self._options.getItems
	local firstItems, secondItems = getItems(first.player), getItems(second.player)
	if
		firstItems == nil
		or secondItems == nil
		or not owns(firstItems, first.offer)
		or not owns(secondItems, second.offer)
	then
		self:_finish(trade, "cancelled")
		return
	end
	local moves = {
		{ from = firstItems, to = secondItems, offer = first.offer },
		{ from = secondItems, to = firstItems, offer = second.offer },
	}
	for _, move in moves do
		for itemId, count in move.offer do
			local remaining = move.from[itemId] - count
			if remaining > 0 then
				move.from[itemId] = remaining
			else
				move.from[itemId] = nil
			end
		end
	end
	for _, move in moves do
		for itemId, count in move.offer do
			move.to[itemId] = (move.to[itemId] or 0) + count
		end
	end
	self:_finish(trade, "completed")
	local onTraded = self._options.onTraded
	if onTraded then
		task.spawn(onTraded, first.player, second.player, trade.id)
	end
end

function Trading._handle(self: Trading, player: Player, action: unknown, tradeId: unknown, argument: unknown)
	if action == "request" then
		self:_request(player, tradeId)
		return
	end
	local trade = self._tradeOf[player]
	if trade == nil or typeof(tradeId) ~= "string" or tradeId ~= trade.id then
		return
	end
	local side = if trade.sides[1].player == player then trade.sides[1] else trade.sides[2]
	if action == "offer" then
		self:_offer(trade, side, argument)
	elseif action == "accept" then
		self:_accept(trade, side, argument)
	elseif action == "confirm" then
		self:_confirm(trade)
	elseif action == "cancel" then
		self:_finish(trade, "cancelled")
	end
end

function Trading.start(self: Trading)
	table.insert(
		self._connections,
		(
			self._options.remote.OnServerEvent:Connect(
				function(player: Player, action: unknown, tradeId: unknown, argument: unknown)
					self:_handle(player, action, tradeId, argument)
				end
			)
		)
	)
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		local trade = self._tradeOf[player]
		if trade then
			self:_finish(trade, "cancelled")
		end
	end)))
end

function Trading.destroy(self: Trading)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	for _, trade in table.clone(self._tradeOf) do
		self:_finish(trade, "cancelled")
	end
end

return Trading
