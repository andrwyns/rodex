--!strict
--[[
	PurchaseService: idempotent developer-product fulfillment.

	Roblox calls MarketplaceService.ProcessReceipt for every unresolved
	purchase when it completes, when the buyer joins a server, and when the
	buyer starts another purchase. There is no time-based retry after
	NotProcessedYet. The same receipt can arrive several times and, briefly,
	on two servers, and a PurchaseGranted decision can still fail to be
	recorded by Roblox, leaving the receipt unresolved. This service returns
	PurchaseGranted only after a data store write that contains both the
	granted item and the receipt's PurchaseId has succeeded under the buyer's
	session lock:

	  1. Unknown product, absent player, or profile not loaded -> NotProcessedYet.
	  2. PurchaseId already recorded and saved -> PurchaseGranted (no second grant).
	  3. Otherwise grant and record the PurchaseId in one profile update, then
	     save. Saved -> PurchaseGranted. Not saved -> NotProcessedYet; the grant
	     stays in memory and is retried, never applied twice.

	If the server crashes before the save, nothing was persisted and the
	receipt is redelivered later. Session locking (PlayerDataStore) prevents a
	second server from granting from stale data at the same time.

	Grant functions receive a mutable copy of the player's data and must be
	pure and non-yielding:

		PurchaseService.new({
			playerData = playerData,
			products = {
				[1234567] = function(data) data.coins += 100 end,
			},
		}):start()

	Roblox also documents MarketplaceService:BindReceiptHandler as a newer
	alternative with different return values (Enum.ReceiptDecision). Do not
	mix the two contracts for the same products.
]]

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
	-- Optional capacity. New receipts stay unresolved when full so existing IDs remain durable.
	historyLimit: number?,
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
		-- Recorded by an earlier session of this player on this server.
		pending = nil
		self._pending[purchaseId] = nil
	end

	if hasPurchase(profile.Data, purchaseId) then
		if pending == nil then
			-- Recorded in data that was loaded from or saved to the store.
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
		self._pending[purchaseId] = nil
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return NotProcessedYet
end

-- Installs the ProcessReceipt callback. Roblox supports exactly one callback
-- per server, so call this once from one server Script.
function PurchaseService.start(self: PurchaseService)
	assert(not self._started, "PurchaseService already started")
	self._started = true
	MarketplaceService.ProcessReceipt = function(receipt)
		return self:processReceipt(receipt)
	end
	-- Drop bookkeeping for players who leave; their data is released and any
	-- unsaved purchase is redelivered by Roblox.
	Players.PlayerRemoving:Connect(function(player: Player)
		for purchaseId, pending in self._pending do
			if pending.profile.Player == player then
				self._pending[purchaseId] = nil
			end
		end
	end)
end

return PurchaseService
