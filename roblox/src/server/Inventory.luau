--!strict

export type Definition = { maxStack: number? }
export type Offer = { price: number, currency: string }
export type Items = { [string]: number }

export type Options = {
	definitions: { [string]: Definition },
	catalog: { [string]: Offer }?,
	maxDistinct: number?,
}

local MAX_COUNT = 2 ^ 31 - 1
local MAX_BALANCE = 2 ^ 53

local Inventory = {}
Inventory.__index = Inventory

export type Inventory = typeof(setmetatable(
	{} :: {
		_definitions: { [string]: Definition },
		_catalog: { [string]: Offer },
		_maxDistinct: number,
	},
	Inventory
))

local function isCount(value: any): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and value >= 1 and value <= MAX_COUNT
end

function Inventory.new(options: Options): Inventory
	local catalog: { [string]: Offer } = options.catalog or {}
	for itemId, offer in catalog do
		assert(options.definitions[itemId], "catalog item " .. itemId .. " has no definition")
		assert(isCount(offer.price) or offer.price == 0, "catalog price for " .. itemId .. " must be a whole number")
	end
	return setmetatable({
		_definitions = options.definitions,
		_catalog = catalog,
		_maxDistinct = options.maxDistinct or math.huge,
	}, Inventory)
end

function Inventory.count(_self: Inventory, items: Items, itemId: string): number
	return items[itemId] or 0
end

function Inventory.canAdd(self: Inventory, items: Items, itemId: string, amount: number): (boolean, string?)
	local definition = self._definitions[itemId]
	if definition == nil then
		return false, "unknown item"
	end
	if not isCount(amount) then
		return false, "invalid amount"
	end
	local current = items[itemId] or 0
	if current == 0 then
		local distinct = 0
		for _ in items do
			distinct += 1
		end
		if distinct >= self._maxDistinct then
			return false, "inventory full"
		end
	end
	if current + amount > math.min(definition.maxStack or MAX_COUNT, MAX_COUNT) then
		return false, "stack full"
	end
	return true, nil
end

function Inventory.add(self: Inventory, items: Items, itemId: string, amount: number): (boolean, string?)
	local ok, reason = self:canAdd(items, itemId, amount)
	if not ok then
		return false, reason
	end
	items[itemId] = (items[itemId] or 0) + amount
	return true, nil
end

function Inventory.remove(_self: Inventory, items: Items, itemId: string, amount: number): (boolean, string?)
	if not isCount(amount) then
		return false, "invalid amount"
	end
	local current = items[itemId] or 0
	if current < amount then
		return false, "not enough"
	end
	local remaining = current - amount
	if remaining > 0 then
		items[itemId] = remaining
	else
		items[itemId] = nil
	end
	return true, nil
end

function Inventory.buy(
	self: Inventory,
	wallet: { [string]: any },
	items: Items,
	itemId: string,
	amount: number
): (boolean, string?)
	local offer = self._catalog[itemId]
	if offer == nil then
		return false, "not for sale"
	end
	local ok, reason = self:canAdd(items, itemId, amount)
	if not ok then
		return false, reason
	end
	local cost = offer.price * amount
	local balance = wallet[offer.currency]
	if type(balance) ~= "number" or balance ~= balance or cost > MAX_BALANCE then
		return false, "invalid balance"
	end
	if balance < cost then
		return false, "not enough " .. offer.currency
	end
	wallet[offer.currency] = balance - cost
	items[itemId] = (items[itemId] or 0) + amount
	return true, nil
end

function Inventory.snapshot(_self: Inventory, items: Items): Items
	return table.clone(items)
end

return Inventory
