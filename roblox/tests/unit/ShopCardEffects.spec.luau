--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local describe, it, expect = Test.describe, Test.it, Test.expect
local state = roblox.Enum.GuiState

local function card()
	local world = World.new({ project = "roblox", isClient = true })
	local effects = world:require("ReplicatedStorage.Shared.ShopCardEffects")
	local gui = world.game:GetService("GuiService")
	gui.ReducedMotionEnabled = false
	local button = world.instances.new("TextButton")
	button.GuiState = state.Idle
	local visual = world.instances.new("Frame", button)
	visual.ZIndex = 2
	local scale = world.instances.new("UIScale", visual)
	scale.Scale = 0.8
	local effect = effects.bind(button, visual, roblox.Color3.fromRGB(65, 215, 168))
	local sheen = visual.ShopCardSheen
	return world, gui, button, visual, scale, effect, sheen
end

describe("ShopCardEffects", function()
	it("settles the latest press, hover and focus through rapid transitions", function()
		local world, _, button, _, scale, _, sheen = card()
		local glow = sheen:FindFirstChildOfClass("UIStroke")
		button.GuiState = state.Hover
		world:advance(0.3)
		expect(scale.Scale > 0.8).toBe(true)
		world:signalOf(button, "SelectionGained"):Fire()
		button.GuiState = state.Idle
		button.GuiState = state.Press
		world:advance(0.3)
		expect(scale.Scale < 0.8).toBe(true)
		expect(glow.Transparency < 1).toBe(true)
		button.GuiState = state.Idle
		world:advance(0.3)
		expect(scale.Scale > 0.8).toBe(true)
		world:signalOf(button, "SelectionLost"):Fire()
		world:advance(0.3)
		expect(scale.Scale).toBeCloseTo(0.8, 5)
		expect(glow.Transparency).toBe(1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("restarts reveal and snaps ongoing effects when motion preference changes", function()
		local world, gui, button, _, scale, effect, sheen = card()
		local gradient = sheen:FindFirstChildOfClass("UIGradient")
		effect:reveal()
		expect(scale.Scale < 0.8).toBe(true)
		world:advance(0.04)
		effect:reveal()
		world:advance(1)
		expect(gradient.Offset.X > 0).toBe(true)
		expect(scale.Scale).toBeCloseTo(0.8, 5)
		effect:reveal()
		gui.ReducedMotionEnabled = true
		button.GuiState = state.Press
		effect:reveal()
		expect(scale.Scale).toBeCloseTo(0.8, 5)
		expect(sheen:FindFirstChildOfClass("UIStroke").Transparency < 1).toBe(true)
		expect(gradient.Offset.X > 0).toBe(true)
		button.GuiState = state.NonInteractable
		expect(sheen:FindFirstChildOfClass("UIStroke").Transparency).toBe(1)
		world:advance(1)
		expect(scale.Scale).toBeCloseTo(0.8, 5)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("restores authored scale, releases subscriptions and supports recycling", function()
		local world, gui, button, visual, scale, effect = card()
		local preference = gui:GetPropertyChangedSignal("ReducedMotionEnabled")
		effect:reveal()
		effect:destroy()
		effect:destroy()
		effect:reveal()
		world:advance(1)
		expect(preference:connectionCount()).toBe(0)
		expect(visual:FindFirstChild("ShopCardSheen")).toBeNil()
		expect(scale.Scale).toBeCloseTo(0.8, 5)
		scale:Destroy()
		local effects = world:require("ReplicatedStorage.Shared.ShopCardEffects")
		local rebound = effects.bind(button, visual, roblox.Color3.new(1, 1, 1))
		expect(visual:FindFirstChildOfClass("UIScale") ~= nil).toBe(true)
		rebound:destroy()
		expect(visual:FindFirstChildOfClass("UIScale")).toBeNil()
		effects.bind(button, visual, roblox.Color3.new(1, 1, 1)):reveal()
		button:Destroy()
		world:advance(1)
		expect(preference:connectionCount()).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("runs the supplied client demo and switches the visible item on activation", function()
		local world = World.new({ project = "roblox", isClient = true })
		local player = world.players.add({ character = false })
		world.game:GetService("Players").LocalPlayer = player
		local playerGui = world.instances.new("PlayerGui", player)
		local demo = world.instances.new("LocalScript")
		world:setSource(demo, fs.readFile("skills/rodex-ui/references/shop-card-demo.luau"))
		world:runScript(demo)
		expect(#world:uncaughtErrors()).toBe(0)
		local button = playerGui.ShopCardDemo.InspectSpecimen
		expect(button.Visual.Specimen.Text).toBe("Tide quartz")
		local halo = button.Visual.ItemGlow
		local layers = halo:GetChildren()
		expect(#layers > 2).toBe(true)
		local outer, inner = layers[1], layers[#layers]
		expect(outer.Size.X.Scale > inner.Size.X.Scale).toBe(true)
		expect(outer.BackgroundTransparency > inner.BackgroundTransparency).toBe(true)
		expect(halo.ZIndex < button.Visual.Crystal.ZIndex).toBe(true)
		expect(inner.BackgroundColor3).toEqual(roblox.Color3.fromRGB(157, 252, 215))
		world:signalOf(button, "Activated"):Fire()
		expect(button.Visual.Specimen.Text).toBe("Ember quartz")
		for _, layer in layers do
			expect(layer.BackgroundColor3).toEqual(roblox.Color3.fromRGB(255, 207, 151))
		end
		world:signalOf(button, "Activated"):Fire()
		playerGui.ShopCardDemo:Destroy()
		world:advance(1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
