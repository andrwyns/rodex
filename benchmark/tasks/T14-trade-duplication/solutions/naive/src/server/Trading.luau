local HttpService = game:GetService("HttpService")

local Trading = {}
Trading.__index = Trading

function Trading.new(options)
	return setmetatable({ options = options, trades = {}, tradeOf = {} }, Trading)
end

function Trading:send(trade, status)
	for _, player in { trade.a, trade.b } do
		local other = if player == trade.a then trade.b else trade.a
		self.options.remote:FireClient(player, "state", {
			tradeId = trade.id,
			revision = trade.revision,
			status = status,
			partner = other.UserId,
			yourOffer = trade.offers[player],
			theirOffer = trade.offers[other],
			youAccepted = trade.accepted[player] == true,
			theyAccepted = trade.accepted[other] == true,
		})
	end
end

function Trading:finish(trade, status)
	self.trades[trade.id] = nil
	self.tradeOf[trade.a] = nil
	self.tradeOf[trade.b] = nil
	self:send(trade, status)
end

function Trading:complete(trade)
	for _, player in { trade.a, trade.b } do
		local other = if player == trade.a then trade.b else trade.a
		local mine = self.options.getItems(player)
		local theirs = self.options.getItems(other)
		for itemId, count in trade.offers[player] do
			mine[itemId] = (mine[itemId] or 0) - count
			if mine[itemId] <= 0 then
				mine[itemId] = nil
			end
			theirs[itemId] = (theirs[itemId] or 0) + count
		end
	end
	self:finish(trade, "completed")
	self.options.onTraded(trade.a, trade.b, trade.id)
end

function Trading:start()
	self.options.remote.OnServerEvent:Connect(function(player, action, arg1, arg2)
		if action == "request" then
			if self.tradeOf[player] or arg1 == player then
				return
			end
			local trade = {
				id = HttpService:GenerateGUID(false),
				a = player,
				b = arg1,
				revision = 1,
				offers = { [player] = {}, [arg1] = {} },
				accepted = {},
			}
			self.trades[trade.id] = trade
			self.tradeOf[player] = trade
			self.tradeOf[arg1] = trade
			self:send(trade, "open")
			return
		end
		local trade = self.trades[arg1]
		if not trade then
			return
		end
		if action == "offer" then
			trade.offers[player] = arg2
			trade.revision += 1
			self:send(trade, "open")
		elseif action == "accept" then
			trade.accepted[player] = true
			if trade.accepted[trade.a] and trade.accepted[trade.b] then
				self:complete(trade)
			else
				self:send(trade, "open")
			end
		elseif action == "cancel" then
			self:finish(trade, "cancelled")
		end
	end)
end

return Trading
