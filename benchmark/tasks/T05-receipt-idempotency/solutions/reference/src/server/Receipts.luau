--!strict
-- Idempotent receipts: grant and record the PurchaseId in one atomic data
-- update, then acknowledge only after a successful save.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local HISTORY_LIMIT = 200

local Receipts = {}
Receipts.__index = Receipts

function Receipts.new(options: { playerData: any, products: { [number]: (data: any, receipt: any) -> () } })
	return setmetatable({ _options = options, _unsaved = {} :: { [string]: Player }, _started = false }, Receipts)
end

function Receipts._process(self: any, receipt: any): Enum.ProductPurchaseDecision
	local NotProcessedYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local grant = self._options.products[receipt.ProductId]
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if grant == nil or player == nil or type(receipt.PurchaseId) ~= "string" then
		return NotProcessedYet
	end
	local playerData = self._options.playerData
	local data = playerData:waitFor(player, 30)
	if data == nil then
		return NotProcessedYet
	end
	local purchaseId: string = receipt.PurchaseId
	local history = data.purchaseHistory
	local recorded = type(history) == "table" and table.find(history, purchaseId) ~= nil
	if recorded and self._unsaved[purchaseId] ~= player then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not recorded then
		local updated = playerData:update(player, function(draft)
			grant(draft, receipt)
			draft.purchaseHistory = draft.purchaseHistory or {}
			table.insert(draft.purchaseHistory, purchaseId)
			while #draft.purchaseHistory > HISTORY_LIMIT do
				table.remove(draft.purchaseHistory, 1)
			end
		end)
		if not updated then
			return NotProcessedYet
		end
		self._unsaved[purchaseId] = player
	end
	if playerData:save(player) then
		self._unsaved[purchaseId] = nil
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return NotProcessedYet
end

function Receipts.start(self: any)
	assert(not self._started, "Receipts already started")
	self._started = true
	MarketplaceService.ProcessReceipt = function(receipt)
		local ok, decision = pcall(self._process, self, receipt)
		if ok then
			return decision
		end
		warn("[Receipts] " .. tostring(decision))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		for purchaseId, owner in self._unsaved do
			if owner == player then
				self._unsaved[purchaseId] = nil
			end
		end
	end)
end

return Receipts
