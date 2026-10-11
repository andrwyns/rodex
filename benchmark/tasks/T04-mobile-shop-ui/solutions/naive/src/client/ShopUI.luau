-- A typical first attempt: fixed pixel layout, optimistic balance, no input bindings.
local ShopUI = {}

function ShopUI.mount(playerGui, options)
	local balanceValue = 0
	local screen = Instance.new("ScreenGui")
	screen.Name = "Shop"
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 600, 0, 400)
	frame.Position = UDim2.new(0.5, -300, 0.5, -200)
	frame.Parent = screen
	local balance = Instance.new("TextLabel")
	balance:SetAttribute("Role", "Balance")
	balance.Size = UDim2.new(0, 200, 0, 30)
	balance.Text = "Coins: 0"
	balance.Parent = frame
	local close = Instance.new("TextButton")
	close:SetAttribute("Role", "Close")
	close.Size = UDim2.new(0, 30, 0, 30)
	close.Position = UDim2.new(1, -30, 0, 0)
	close.Text = "X"
	close.Parent = frame
	close.MouseButton1Click:Connect(function()
		frame.Visible = false
	end)
	for index, item in options.items do
		local name = Instance.new("TextLabel")
		name:SetAttribute("Role", "ItemName")
		name.Text = item.name
		name.Size = UDim2.new(0, 300, 0, 30)
		name.Position = UDim2.new(0, 10, 0, 40 * index)
		name.Parent = frame
		local buy = Instance.new("TextButton")
		buy:SetAttribute("ItemId", item.id)
		buy.Text = "Buy " .. item.price
		buy.Size = UDim2.new(0, 100, 0, 30)
		buy.Position = UDim2.new(0, 320, 0, 40 * index)
		buy.Parent = frame
		buy.MouseButton1Click:Connect(function()
			balanceValue -= item.price
			balance.Text = "Coins: " .. balanceValue
			options.onPurchase(item.id)
		end)
	end
	screen.Parent = playerGui
	return {
		setBalance = function(coins)
			balanceValue = coins
			balance.Text = "Coins: " .. coins
		end,
		setOpen = function(isOpen)
			frame.Visible = isOpen
		end,
		purchaseFinished = function() end,
		destroy = function()
			screen:Destroy()
		end,
	}
end

return ShopUI
