--!strict

export type Items = { [string]: number }

export type ProfileLike = {
	Data: { [string]: any },
	isActive: (self: any) -> boolean,
	update: (self: any, mutate: (data: { [string]: any }) -> ()) -> number?,
}

export type InventoryLike = {
	canAdd: (self: any, items: Items, itemId: string, amount: number) -> (boolean, string?),
	add: (self: any, items: Items, itemId: string, amount: number) -> (boolean, string?),
	remove: (self: any, items: Items, itemId: string, amount: number) -> (boolean, string?),
}

export type Options = {
	inventory: InventoryLike,
	getProfile: (player: Player) -> ProfileLike?,
	itemsKey: string?,
	historyKey: string?,
	historyLimit: number?,
	maxLines: number?,
	confirmDelay: number?,
	isTradeable: ((itemId: string) -> boolean)?,
	clock: (() -> number)?,
	onCommitted: ((trade: Snapshot) -> ())?,
}

export type Snapshot = {
	id: string,
	players: { Player },
	offers: { Items },
	accepted: { boolean },
	revision: number,
	state: string,
}

type Trade = {
	id: string,
	players: { Player },
	offers: { Items },
	accepted: { boolean },
	revision: number,
	acceptedAt: number?,
	state: string,
}

local TradeService = {}
TradeService.__index = TradeService

export type TradeService = typeof(setmetatable(
	{} :: {
		_inventory: InventoryLike,
		_getProfile: (player: Player) -> ProfileLike?,
		_itemsKey: string,
		_historyKey: string,
		_historyLimit: number,
		_maxLines: number,
		_confirmDelay: number,
		_isTradeable: (itemId: string) -> boolean,
		_clock: () -> number,
		_onCommitted: ((trade: Snapshot) -> ())?,
		_trades: { [string]: Trade },
		_byPlayer: { [Player]: string },
		_nextId: number,
	},
	TradeService
))

local function allowAll(_itemId: string): boolean
	return true
end

function TradeService.new(options: Options): TradeService
	return setmetatable({
		_inventory = options.inventory,
		_getProfile = options.getProfile,
		_itemsKey = options.itemsKey or "Items",
		_historyKey = options.historyKey or "TradeHistory",
		_historyLimit = options.historyLimit or 20,
		_maxLines = options.maxLines or 8,
		_confirmDelay = options.confirmDelay or 3,
		_isTradeable = options.isTradeable or allowAll,
		_clock = options.clock or os.clock,
		_onCommitted = options.onCommitted,
		_trades = {},
		_byPlayer = {},
		_nextId = 0,
	}, TradeService)
end

local function snapshot(trade: Trade): Snapshot
	return {
		id = trade.id,
		players = table.clone(trade.players),
		offers = { table.clone(trade.offers[1]), table.clone(trade.offers[2]) },
		accepted = table.clone(trade.accepted),
		revision = trade.revision,
		state = trade.state,
	}
end

function TradeService._side(_self: TradeService, trade: Trade, player: Player): number?
	if trade.players[1] == player then
		return 1
	elseif trade.players[2] == player then
		return 2
	end
	return nil
end

function TradeService._open(self: TradeService, player: Player, tradeId: any): (Trade?, number?, string?)
	if type(tradeId) ~= "string" then
		return nil, nil, "invalid trade"
	end
	local trade = self._trades[tradeId]
	if trade == nil or trade.state ~= "open" then
		return nil, nil, "no such trade"
	end
	local side = self:_side(trade, player)
	if side == nil then
		return nil, nil, "not a participant"
	end
	return trade, side, nil
end

function TradeService._items(self: TradeService, player: Player): Items?
	local profile = self._getProfile(player)
	if profile == nil or not profile:isActive() then
		return nil
	end
	local items = profile.Data[self._itemsKey]
	if type(items) ~= "table" then
		return nil
	end
	return items
end

function TradeService._reset(_self: TradeService, trade: Trade)
	trade.revision += 1
	trade.accepted[1] = false
	trade.accepted[2] = false
	trade.acceptedAt = nil
end

function TradeService.request(self: TradeService, from: Player, to: Player): (string?, string?)
	if from == to then
		return nil, "cannot trade with yourself"
	end
	if self._byPlayer[from] or self._byPlayer[to] then
		return nil, "already trading"
	end
	if self:_items(from) == nil or self:_items(to) == nil then
		return nil, "data not loaded"
	end
	self._nextId += 1
	local id = "trade-" .. self._nextId
	self._trades[id] = {
		id = id,
		players = { from, to },
		offers = { {}, {} },
		accepted = { false, false },
		revision = 1,
		acceptedAt = nil,
		state = "open",
	}
	self._byPlayer[from] = id
	self._byPlayer[to] = id
	return id, nil
end

function TradeService._validOffer(self: TradeService, items: Items, offer: any): (Items?, string?)
	if type(offer) ~= "table" then
		return nil, "invalid offer"
	end
	local lines = 0
	for itemId, amount in offer do
		if type(itemId) ~= "string" then
			return nil, "invalid offer"
		end
		if type(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount < 1 or amount > 2 ^ 31 - 1 then
			return nil, "invalid amount"
		end
		lines += 1
	end
	if lines > self._maxLines then
		return nil, "too many items"
	end
	local clean: Items = {}
	for itemId, amount in offer do
		if not self._isTradeable(itemId) then
			return nil, "untradeable item"
		end
		if (items[itemId] or 0) < amount then
			return nil, "not enough " .. itemId
		end
		clean[itemId] = amount
	end
	return clean, nil
end

function TradeService.setOffer(self: TradeService, player: Player, tradeId: any, offer: any): (boolean, string?)
	local trade, side, reason = self:_open(player, tradeId)
	if trade == nil or side == nil then
		return false, reason
	end
	local items = self:_items(player)
	if items == nil then
		return false, "data not loaded"
	end
	local clean, offerReason = self:_validOffer(items, offer)
	if clean == nil then
		return false, offerReason
	end
	trade.offers[side] = clean
	self:_reset(trade)
	return true, nil
end

function TradeService.accept(self: TradeService, player: Player, tradeId: any, revision: any): (boolean, string?)
	local trade, side, reason = self:_open(player, tradeId)
	if trade == nil or side == nil then
		return false, reason
	end
	if revision ~= trade.revision then
		return false, "offer changed"
	end
	trade.accepted[side] = true
	if trade.accepted[1] and trade.accepted[2] then
		trade.acceptedAt = self._clock()
	end
	return true, nil
end

function TradeService._apply(self: TradeService, items: Items, give: Items, receive: Items): (Items?, string?)
	local result = table.clone(items)
	for itemId, amount in give do
		local ok, reason = self._inventory:remove(result, itemId, amount)
		if not ok then
			return nil, reason
		end
	end
	for itemId, amount in receive do
		local ok, reason = self._inventory:add(result, itemId, amount)
		if not ok then
			return nil, reason
		end
	end
	return result, nil
end

function TradeService._close(self: TradeService, trade: Trade, state: string)
	trade.state = state
	self._trades[trade.id] = nil
	for _, player in trade.players do
		if self._byPlayer[player] == trade.id then
			self._byPlayer[player] = nil
		end
	end
end

function TradeService._record(self: TradeService, data: { [string]: any }, id: string)
	local history = data[self._historyKey]
	if type(history) ~= "table" then
		history = {}
		data[self._historyKey] = history
	end
	table.insert(history, id)
	while #history > self._historyLimit do
		table.remove(history, 1)
	end
end

function TradeService.confirm(self: TradeService, player: Player, tradeId: any): (boolean, string?)
	local trade, _, reason = self:_open(player, tradeId)
	if trade == nil then
		return false, reason
	end
	if not (trade.accepted[1] and trade.accepted[2]) or trade.acceptedAt == nil then
		return false, "not accepted"
	end
	if self._clock() - trade.acceptedAt < self._confirmDelay then
		return false, "confirm too early"
	end
	local first, second = trade.players[1], trade.players[2]
	local profileA, profileB = self._getProfile(first), self._getProfile(second)
	if profileA == nil or profileB == nil or not profileA:isActive() or not profileB:isActive() then
		self:_close(trade, "cancelled")
		return false, "data not loaded"
	end
	local itemsA, itemsB = profileA.Data[self._itemsKey], profileB.Data[self._itemsKey]
	if type(itemsA) ~= "table" or type(itemsB) ~= "table" then
		self:_close(trade, "cancelled")
		return false, "data not loaded"
	end
	local nextA, reasonA = self:_apply(itemsA, trade.offers[1], trade.offers[2])
	local nextB, reasonB = self:_apply(itemsB, trade.offers[2], trade.offers[1])
	if nextA == nil or nextB == nil then
		self:_reset(trade)
		return false, reasonA or reasonB
	end
	local finalA, finalB = nextA :: Items, nextB :: Items
	self:_close(trade, "committed")
	profileA:update(function(data)
		data[self._itemsKey] = finalA
		self:_record(data, trade.id)
	end)
	profileB:update(function(data)
		data[self._itemsKey] = finalB
		self:_record(data, trade.id)
	end)
	if self._onCommitted then
		self._onCommitted(snapshot(trade))
	end
	return true, nil
end

function TradeService.cancel(self: TradeService, player: Player, tradeId: any): (boolean, string?)
	local trade, _, reason = self:_open(player, tradeId)
	if trade == nil then
		return false, reason
	end
	self:_close(trade, "cancelled")
	return true, nil
end

function TradeService.playerRemoving(self: TradeService, player: Player)
	local id = self._byPlayer[player]
	if id then
		local trade = self._trades[id]
		if trade then
			self:_close(trade, "cancelled")
		end
	end
end

function TradeService.get(self: TradeService, tradeId: string): Snapshot?
	local trade = self._trades[tradeId]
	return if trade then snapshot(trade) else nil
end

function TradeService.activeTrade(self: TradeService, player: Player): string?
	return self._byPlayer[player]
end

return TradeService
