--!strict
-- Run in a LocalScript with ShopCardEffects under ReplicatedStorage.Shared.
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local effects = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ShopCardEffects"))

local gui = Instance.new("ScreenGui")
gui.Name = "ShopCardDemo"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "InspectSpecimen"
button.AnchorPoint = Vector2.new(0.5, 0.5)
button.Position = UDim2.fromScale(0.5, 0.5)
button.Size = UDim2.fromOffset(224, 206)
button.Text = ""
button.BackgroundTransparency = 1
button.Selectable = true
button.Parent = gui

local card = Instance.new("Frame")
card.Name = "Visual"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromScale(1, 1)
card.BackgroundColor3 = Color3.fromRGB(21, 39, 43)
card.BorderSizePixel = 0
card.Parent = button
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

local halo, tintHalo = effects.createItemGlow()
halo.Position = UDim2.fromScale(0.5, 0.38)
halo.Size = UDim2.fromOffset(146, 146)
halo.ZIndex = 1
halo.Parent = card

local crystal = Instance.new("Frame")
crystal.ZIndex = 2
crystal.Name = "Crystal"
crystal.AnchorPoint = Vector2.new(0.5, 0.5)
crystal.Position = UDim2.fromScale(0.5, 0.38)
crystal.Size = UDim2.fromOffset(60, 60)
crystal.Rotation = 45
crystal.BackgroundColor3 = Color3.new(1, 1, 1)
crystal.BorderSizePixel = 0
crystal.Parent = card

local facets = Instance.new("UIGradient")
facets.Rotation = -16
facets.Parent = crystal

local function label(name: string, y: number, size: number, color: Color3)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(1, -20, 0, 30)
	text.Position = UDim2.new(0, 10, 0, y)
	text.Font = Enum.Font.GothamBold
	text.TextSize = size
	text.TextColor3 = color
	text.Parent = card
	return text
end

local name = label("Specimen", 124, 23, Color3.fromRGB(245, 249, 245))
label("Action", 158, 14, Color3.fromRGB(184, 210, 202)).Text = "Preview next specimen"
local samples = {
	{ name = "Tide quartz", dark = Color3.fromRGB(43, 138, 143), light = Color3.fromRGB(157, 252, 215) },
	{ name = "Ember quartz", dark = Color3.fromRGB(191, 91, 55), light = Color3.fromRGB(255, 207, 151) },
}
local effect = effects.bind(button, card, Color3.fromRGB(193, 239, 219))
local index = 1

local function showSpecimen()
	local item = samples[index]
	name.Text = item.name
	tintHalo(item.light)
	facets.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, item.light),
		ColorSequenceKeypoint.new(0.46, item.light),
		ColorSequenceKeypoint.new(0.47, item.dark),
		ColorSequenceKeypoint.new(1, item.light),
	})
	effect:reveal()
end

button.Activated:Connect(function()
	index = index % #samples + 1
	showSpecimen()
end)
showSpecimen()
