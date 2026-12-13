--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

export type Receipt = {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number?,
	PlaceIdWherePurchased: number?,
}

export type Options = {
	playerData: any,
	products: { [number]: (data: { [string]: any }, receipt: Receipt) -> () },
	profileTimeout: number?,
	historyLimit: number?,
	onGranted: ((player: Player, receipt: Receipt) -> ())?,
}

local PurchaseService = {}
PurchaseService.__index = PurchaseService

export type PurchaseService = typeof(setmetatable(
	{} :: {
		_options: Options,
		_pending: { [string]: { profile: any, version: number } },
		_started: boolean,
	},
	PurchaseService
))

function PurchaseService.new(options: Options): PurchaseService
	assert(options.playerData ~= nil, "playerData is required")
	assert(type(options.products) == "table", "products is required")
	if options.historyLimit ~= nil then
		assert(options.historyLimit >= 1 and options.historyLimit % 1 == 0, "historyLimit must be a positive integer")
	end
	return setmetatable({
		_options = options,
		_pending = {},
		_started = false,
	}, PurchaseService)
end

local function hasPurchase(data: { [string]: any }, purchaseId: string): boolean
	local history = data.purchaseHistory
	return type(history) == "table" and table.find(history, purchaseId) ~= nil
end

function PurchaseService.processReceipt(self: PurchaseService, receipt: Receipt): Enum.ProductPurchaseDecision
	local ok, decision = pcall(function()
		return self:_process(receipt)
	end)
	if not ok then
		warn("[PurchaseService] receipt processing failed: " .. tostring(decision))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

function PurchaseService._process(self: PurchaseService, receipt: Receipt): Enum.ProductPurchaseDecision
	local NotProcessedYet = Enum.ProductPurchaseDecision.NotProcessedYet
	if type(receipt) ~= "table" or type(receipt.PurchaseId) ~= "string" or type(receipt.PlayerId) ~= "number" then
		return NotProcessedYet
	end
	local grant = self._options.products[receipt.ProductId]
	if grant == nil then
		warn(
			string.format(
				"[PurchaseService] no handler for product %s; leaving receipt unresolved",
				tostring(receipt.ProductId)
			)
		)
		return NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil then
		return NotProcessedYet
	end
	local profile = self._options.playerData:waitForProfile(player, self._options.profileTimeout or 30)
	if profile == nil then
		return NotProcessedYet
	end

	local purchaseId = receipt.PurchaseId
	local pending: { profile: any, version: number }? = self._pending[purchaseId]
	if pending and pending.profile ~= profile then
		pending = nil
		self._pending[purchaseId] = nil
	end

	if hasPurchase(profile.Data, purchaseId) then
		if pending == nil then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	else
		local limit = self._options.historyLimit
		if limit and type(profile.Data.purchaseHistory) == "table" and #profile.Data.purchaseHistory >= limit then
			warn("[PurchaseService] receipt history full for player " .. tostring(player.UserId))
			return NotProcessedYet
		end
		local version = profile:update(function(data)
			grant(data, receipt)
			local history = data.purchaseHistory
			if type(history) ~= "table" then
				history = {}
				data.purchaseHistory = history
			end
			table.insert(history, purchaseId)
		end)
		if version == nil then
			return NotProcessedYet
		end
		local created = { profile = profile, version = version }
		self._pending[purchaseId] = created
		pending = created
	end

	assert(pending ~= nil, "pending purchase expected")
	local version = pending.version
	if profile:isSaved(version) or profile:saveAsync() and profile:isSaved(version) then
		local first = self._pending[purchaseId] == pending
		self._pending[purchaseId] = nil
		local onGranted = self._options.onGranted
		if first and onGranted then
			task.spawn(function()
				local ok, err = pcall(function()
					onGranted(player, receipt)
				end)
				if not ok then
					warn("[PurchaseService] onGranted failed: " .. tostring(err))
				end
			end)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return NotProcessedYet
end

function PurchaseService.start(self: PurchaseService)
	assert(not self._started, "PurchaseService already started")
	self._started = true
	MarketplaceService.ProcessReceipt = function(receipt)
		return self:processReceipt(receipt)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		for purchaseId, pending in self._pending do
			if pending.profile.Player == player then
				self._pending[purchaseId] = nil
			end
		end
	end)
end

return PurchaseService
