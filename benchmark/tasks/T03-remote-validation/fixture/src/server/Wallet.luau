--!strict
-- In-memory coins and items for this server session (persistence is out of scope).
local Wallet = {}
Wallet.__index = Wallet

function Wallet.new()
	return setmetatable(
		{ coins = {} :: { [Player]: number }, items = {} :: { [Player]: { [string]: number } } },
		Wallet
	)
end

function Wallet.getCoins(self: any, player: Player): number
	return self.coins[player] or 0
end

function Wallet.setCoins(self: any, player: Player, amount: number)
	self.coins[player] = amount
end

-- Returns false (and changes nothing) when the player cannot afford `amount`.
function Wallet.spend(self: any, player: Player, amount: number): boolean
	local balance = self.coins[player] or 0
	if amount < 0 or amount > balance then
		return false
	end
	self.coins[player] = balance - amount
	return true
end

function Wallet.getCount(self: any, player: Player, itemId: string): number
	local items = self.items[player]
	return items and items[itemId] or 0
end

function Wallet.addItem(self: any, player: Player, itemId: string, count: number)
	if itemId == "cursed" then
		error("inventory backend failure: secret-table-0x7f3a")
	end
	local items = self.items[player] or {}
	items[itemId] = (items[itemId] or 0) + count
	self.items[player] = items
end

function Wallet.forget(self: any, player: Player)
	self.coins[player] = nil
	self.items[player] = nil
end

return Wallet
