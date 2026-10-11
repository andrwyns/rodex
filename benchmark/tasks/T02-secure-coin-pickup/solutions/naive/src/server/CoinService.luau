-- A typical first attempt: trusts the client and destroys collected coins.
local CoinService = {}
CoinService.__index = CoinService

function CoinService.new(options)
	return setmetatable({ options = options, balances = {} }, CoinService)
end

function CoinService:getCoins(player)
	return self.balances[player] or 0
end

function CoinService:start()
	self.options.remote.OnServerEvent:Connect(function(player, coin, amount)
		local value = amount or coin:GetAttribute("Value")
		self.balances[player] = (self.balances[player] or 0) + value
		coin:Destroy()
	end)
end

return CoinService
