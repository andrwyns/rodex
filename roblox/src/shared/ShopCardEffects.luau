--!strict
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local ShopCardEffects = {}

function ShopCardEffects.createItemGlow()
	local halo = Instance.new("Frame")
	halo.Name = "ItemGlow"
	halo.BackgroundTransparency = 1
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.fromScale(1, 1)
	halo.Active = false
	halo.Interactable = false

	local layers: { Frame } = {}
	for layer = 0, 8 do
		local diameter = 1 - layer * 0.08
		local disc = Instance.new("Frame")
		disc.Name = "Falloff" .. tostring(layer + 1)
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.5)
		disc.Size = UDim2.fromScale(diameter, diameter)
		disc.BackgroundColor3 = Color3.new(1, 1, 1)
		disc.BackgroundTransparency = 0.977 - layer * 0.014
		disc.BorderSizePixel = 0
		disc.Active = false
		disc.Interactable = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		disc.Parent = halo
		table.insert(layers, disc)
	end

	local function tint(color: Color3)
		for _, disc in layers do
			disc.BackgroundColor3 = color
		end
	end
	return halo, tint
end

function ShopCardEffects.bind(button: ImageButton | TextButton, visual: Frame, accent: Color3)
	assert(visual:IsDescendantOf(button), "expected a visual frame inside the card button")
	assert(not visual:FindFirstChild("ShopCardSheen"), "card visual is already bound")

	local authoredScale = visual:FindFirstChildOfClass("UIScale")
	local scale = authoredScale or Instance.new("UIScale")
	if not authoredScale then
		scale.Scale = 1
		scale.Parent = visual
	end
	local baseScale = scale.Scale

	local sheen = Instance.new("Frame")
	sheen.Name = "ShopCardSheen"
	sheen.Size = UDim2.fromScale(1, 1)
	sheen.ZIndex = visual.ZIndex + 1
	sheen.Active = false
	sheen.Interactable = false
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BorderSizePixel = 0
	local corner = visual:FindFirstChildOfClass("UICorner")
	if corner and corner.Archivable then
		corner:Clone().Parent = sheen
	end
	local glow = Instance.new("UIStroke")
	glow.Color = accent
	glow.Thickness = 2
	glow.Transparency = 1
	glow.Parent = sheen
	local sweep = Instance.new("UIGradient")
	sweep.Rotation = 15
	sweep.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.33, 1),
		NumberSequenceKeypoint.new(0.49, 0.72),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	local sweepEnd = Vector2.new(1.2, 0)
	sweep.Offset = sweepEnd
	sweep.Parent = sheen
	sheen.Parent = visual

	local focused = GuiService.SelectedObject == button
	local destroyed = false
	local tweens: { [Instance]: Tween } = {}
	local connections: { RBXScriptConnection } = {}

	local function stop(target: Instance)
		local tween = tweens[target]
		if tween then
			tweens[target] = nil
			tween:Cancel()
			tween:Destroy()
		end
	end

	local function play(target: Instance, duration: number, goals: { [string]: any })
		stop(target)
		local tween =
			TweenService:Create(target, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
		tweens[target] = tween
		tween:Play()
	end

	local function update(animate: boolean)
		local state = button.GuiState
		local pressed = state == Enum.GuiState.Press
		local highlighted = state ~= Enum.GuiState.NonInteractable and (focused or state == Enum.GuiState.Hover)
		local transparency = if pressed then 0 elseif highlighted then 0.16 else 1
		local factor = if pressed then 0.96 elseif highlighted then 1.035 else 1
		if GuiService.ReducedMotionEnabled or not animate then
			stop(scale)
			stop(glow)
			stop(sweep)
			sweep.Offset = sweepEnd
			scale.Scale = if GuiService.ReducedMotionEnabled then baseScale else baseScale * factor
			glow.Transparency = transparency
		else
			play(scale, if pressed then 0.08 else 0.16, { Scale = baseScale * factor })
			play(glow, 0.12, { Transparency = transparency })
		end
	end

	local function destroy(_self: unknown?)
		if destroyed then
			return
		end
		destroyed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		for target in tweens do
			stop(target)
		end
		sheen:Destroy()
		if authoredScale then
			authoredScale.Scale = baseScale
		else
			scale:Destroy()
		end
	end

	connections = {
		button:GetPropertyChangedSignal("GuiState"):Connect(function()
			update(true)
		end),
		button.SelectionGained:Connect(function()
			focused = true
			update(true)
		end),
		button.SelectionLost:Connect(function()
			focused = false
			update(true)
		end),
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
			update(false)
		end),
		button.Destroying:Connect(destroy),
		visual.Destroying:Connect(destroy),
	}
	update(false)

	return {
		reveal = function(_self: unknown)
			if destroyed or GuiService.ReducedMotionEnabled then
				return
			end
			stop(scale)
			stop(sweep)
			scale.Scale = baseScale * 0.89
			sweep.Offset = Vector2.new(-1.2, 0)
			update(true)
			play(sweep, 0.48, { Offset = sweepEnd })
		end,
		destroy = destroy,
	}
end

return ShopCardEffects
