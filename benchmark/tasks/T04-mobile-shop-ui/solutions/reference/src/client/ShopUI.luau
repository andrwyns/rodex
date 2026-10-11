--!strict
-- Responsive shop window: scale-based layout clamped by size constraints,
-- a scrolling grid of item cards, explicit pending state per purchase and
-- one place that releases every connection and bound action.
local ContextActionService = game:GetService("ContextActionService")

type Item = { id: string, name: string, price: number }
type Options = { items: { Item }, onPurchase: (itemId: string) -> () }

local CLOSE_ACTION = "ShopUI_Close"
local MIN_TOUCH = 44

local ShopUI = {}

local function label(name: string, text: string, parent: Instance): TextLabel
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = name
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextScaled = true
	textLabel.TextTruncate = Enum.TextTruncate.AtEnd
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextColor3 = Color3.new(1, 1, 1)
	textLabel.Parent = parent
	return textLabel
end

function ShopUI.mount(playerGui: Instance, options: Options)
	local connections: { RBXScriptConnection } = {}
	local buttons: { [string]: TextButton } = {}
	local pending: { [string]: boolean } = {}

	local screen = Instance.new("ScreenGui")
	screen.Name = "Shop"
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.92, 0.88)
	window.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	window.Parent = screen
	local limits = Instance.new("UISizeConstraint")
	limits.MinSize = Vector2.new(280, 220)
	limits.MaxSize = Vector2.new(900, 720)
	limits.Parent = window
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 10)
	end
	padding.Parent = window

	local balance = label("Balance", "Coins: 0", window)
	balance:SetAttribute("Role", "Balance")
	balance.Size = UDim2.new(1, -(MIN_TOUCH + 8), 0, MIN_TOUCH)
	balance.TextXAlignment = Enum.TextXAlignment.Left

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close:SetAttribute("Role", "Close")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(MIN_TOUCH, MIN_TOUCH)
	close.Text = "X"
	close.Parent = window

	local list = Instance.new("ScrollingFrame")
	list.Name = "Items"
	list.Position = UDim2.fromOffset(0, MIN_TOUCH + 8)
	list.Size = UDim2.new(1, 0, 1, -(MIN_TOUCH + 8))
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.BackgroundTransparency = 1
	list.Parent = window
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -6, 0, 112)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	for index, item in options.items do
		local card = Instance.new("Frame")
		card.Name = "Item_" .. item.id
		card.LayoutOrder = index
		card.BackgroundColor3 = Color3.fromRGB(44, 47, 60)
		card.Parent = list
		local name = label("ItemName", item.name, card)
		name:SetAttribute("Role", "ItemName")
		name.Position = UDim2.fromOffset(8, 6)
		name.Size = UDim2.new(1, -16, 0, 28)
		local price = label("Price", tostring(item.price) .. " coins", card)
		price.Position = UDim2.fromOffset(8, 34)
		price.Size = UDim2.new(1, -16, 0, 20)
		local buy = Instance.new("TextButton")
		buy.Name = "Buy"
		buy:SetAttribute("ItemId", item.id)
		buy.AnchorPoint = Vector2.new(0, 1)
		buy.Position = UDim2.new(0, 8, 1, -6)
		buy.Size = UDim2.new(1, -16, 0, MIN_TOUCH)
		buy.Text = "Buy"
		buy.Parent = card
		buttons[item.id] = buy
		table.insert(
			connections,
			(buy.Activated:Connect(function()
				if pending[item.id] then
					return
				end
				pending[item.id] = true
				buy.Active = false
				buy.AutoButtonColor = false
				buy.Text = "..."
				options.onPurchase(item.id)
			end))
		)
	end

	local handle = {}

	function handle.setOpen(isOpen: boolean)
		screen.Enabled = isOpen
		if isOpen then
			ContextActionService:BindAction(CLOSE_ACTION, function(_, state: Enum.UserInputState)
				if state == Enum.UserInputState.Begin then
					handle.setOpen(false)
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
		else
			ContextActionService:UnbindAction(CLOSE_ACTION)
		end
	end

	function handle.setBalance(coins: number)
		balance.Text = "Coins: " .. tostring(coins)
	end

	function handle.purchaseFinished(itemId: string)
		local button = buttons[itemId]
		pending[itemId] = nil
		if button then
			button.Active = true
			button.AutoButtonColor = true
			button.Text = "Buy"
		end
	end

	function handle.destroy()
		ContextActionService:UnbindAction(CLOSE_ACTION)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		screen:Destroy()
	end

	table.insert(connections, (close.Activated:Connect(function()
		handle.setOpen(false)
	end)))
	screen.Parent = playerGui
	handle.setOpen(true)
	return handle
end

return ShopUI
