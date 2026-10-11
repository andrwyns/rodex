-- A typical first attempt: grants on every callback and acknowledges immediately.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Receipts = {}
Receipts.__index = Receipts

function Receipts.new(options)
	return setmetatable({ options = options }, Receipts)
end

function Receipts:start()
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local grant = self.options.products[receipt.ProductId]
		if player and grant then
			self.options.playerData:update(player, grant)
			self.options.playerData:save(player)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Receipts
