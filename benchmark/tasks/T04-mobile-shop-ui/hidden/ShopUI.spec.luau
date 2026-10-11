--!nocheck
local Test = require("@harness/Test")
local Bench = require("@bench/Bench")
local Layout = require("@harness/Layout")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local Vector2, Enum = roblox.Vector2, roblox.Enum
local PHONE_LANDSCAPE = Vector2.new(667, 375)
local PHONE_PORTRAIT = Vector2.new(375, 667)
local DESKTOP = Vector2.new(1920, 1080)

local function catalog(count)
	local items = {}
	for index = 1, count do
		items[index] = {
			id = "item" .. index,
			name = if index == 1
				then "Legendary Sword of the Extremely Long Name That Never Ends"
				else "Item " .. index,
			price = index * 10,
		}
	end
	return items
end

local function boot(count, viewport)
	local world = Bench.server(nil, { isClient = true })
	local ShopUI = Bench.module(world, "StarterPlayer.StarterPlayerScripts.Client.ShopUI")
	world.workspace.CurrentCamera.ViewportSize = viewport or PHONE_LANDSCAPE
	local playerGui = world.instances.new("PlayerGui")
	local purchases = {}
	local handle = world:call(function()
		return ShopUI.mount(playerGui, {
			items = catalog(count or 4),
			onPurchase = function(itemId)
				table.insert(purchases, itemId)
			end,
		})
	end)
	world:settle(2)
	return world, playerGui, handle, purchases
end

local function screenGuiOf(playerGui)
	local found = {}
	for _, child in playerGui:GetChildren() do
		if child:IsA("ScreenGui") then
			table.insert(found, child)
		end
	end
	return found
end

local function withAttribute(root, name, value)
	local found = {}
	for _, item in root:GetDescendants() do
		local attribute = item:GetAttribute(name)
		if attribute ~= nil and (value == nil or attribute == value) then
			table.insert(found, item)
		end
	end
	return found
end

local function buyButton(playerGui, itemId)
	return withAttribute(playerGui, "ItemId", itemId)[1]
end

local function press(world, button)
	world:call(function()
		button:_activate()
	end)
	world:settle(1)
end

local function checkLayout(playerGui, viewport)
	local screen = screenGuiOf(playerGui)[1]
	local rects = Layout.compute(screen, viewport)
	local bounds = { x = 0, y = 0, width = viewport.X, height = viewport.Y }
	local buttons = withAttribute(playerGui, "ItemId")
	expect(#buttons > 0).toBe(true)
	for _, button in buttons do
		local rect = rects[button]
		expect(rect ~= nil and rect.visible).toBe(true)
		expect(rect.width).toBeGreaterThanOrEqual(44)
		expect(rect.height).toBeGreaterThanOrEqual(44)
		expect(rect.x).toBeGreaterThanOrEqual(-0.5)
		expect(rect.x + rect.width).toBeLessThanOrEqual(viewport.X + 0.5)
		if rect.scroller == nil then
			expect(Layout.inside(rect, bounds)).toBe(true)
		end
	end
	return rects
end

describe("T04", function()
	it("[C1] mounts one ScreenGui with a labelled buy button per item", function()
		local _, playerGui = boot(4)
		local screens = screenGuiOf(playerGui)
		expect(#screens).toBe(1)
		for index = 1, 4 do
			local button = buyButton(playerGui, "item" .. index)
			expect(button).never.toBeNil()
			expect(button:IsA("GuiButton")).toBe(true)
		end
		local names = withAttribute(playerGui, "Role", "ItemName")
		expect(#names).toBe(4)
		local texts = {}
		for _, name in names do
			texts[name.Text] = true
		end
		expect(texts["Item 2"]).toBe(true)
	end)

	it("[C2] buying only requests; the client does not change the balance", function()
		local world, playerGui, handle, purchases = boot(4)
		world:call(function()
			handle.setBalance(500)
		end)
		local balance = withAttribute(playerGui, "Role", "Balance")[1]
		local before = balance.Text
		press(world, buyButton(playerGui, "item3"))
		expect(purchases).toEqual({ "item3" })
		expect(balance.Text).toBe(before)
		expect(before).toContain("500")
	end)

	it("[C3] repeated taps send one request until purchaseFinished", function()
		local world, playerGui, handle, purchases = boot(4)
		local button = buyButton(playerGui, "item2")
		press(world, button)
		press(world, button)
		press(world, button)
		expect(#purchases).toBe(1)
		world:call(function()
			handle.purchaseFinished("item2")
		end)
		press(world, button)
		expect(#purchases).toBe(2)
	end)

	it("[C4] phone landscape keeps touch-sized buttons on screen", function()
		local _, playerGui = boot(6, PHONE_LANDSCAPE)
		checkLayout(playerGui, PHONE_LANDSCAPE)
	end)

	it("[C5] phone portrait keeps touch-sized buttons on screen", function()
		local world, playerGui = boot(6, PHONE_PORTRAIT)
		world:settle(1)
		checkLayout(playerGui, PHONE_PORTRAIT)
	end)

	it("[C6] desktop shop does not stretch across the screen", function()
		local _, playerGui = boot(6, DESKTOP)
		local rects = checkLayout(playerGui, DESKTOP)
		local widest = 0
		for _, button in withAttribute(playerGui, "ItemId") do
			local ancestor = button.Parent
			while ancestor and not ancestor:IsA("ScreenGui") do
				if rects[ancestor] then
					widest = math.max(widest, rects[ancestor].width)
				end
				ancestor = ancestor.Parent
			end
		end
		expect(widest).toBeGreaterThan(0)
		expect(widest).toBeLessThanOrEqual(1200)
	end)

	it("[C7] long catalogs remain reachable by scrolling", function()
		local _, playerGui = boot(40, PHONE_LANDSCAPE)
		local screen = screenGuiOf(playerGui)[1]
		local rects = Layout.compute(screen, PHONE_LANDSCAPE)
		local bounds = { x = 0, y = 0, width = PHONE_LANDSCAPE.X, height = PHONE_LANDSCAPE.Y }
		for _, button in withAttribute(playerGui, "ItemId") do
			local rect = rects[button]
			if rect.scroller then
				expect(rects[rect.scroller].canScrollToContent).toBe(true)
				expect(Layout.inside(rects[rect.scroller], bounds)).toBe(true)
			else
				expect(Layout.inside(rect, bounds)).toBe(true)
			end
		end
	end)

	it("[C8] close button, Escape and gamepad B close the shop", function()
		local world, playerGui, handle = boot(3)
		local cas = world.game:GetService("ContextActionService")
		local function visible()
			local rects = Layout.compute(screenGuiOf(playerGui)[1], PHONE_LANDSCAPE)
			return rects[buyButton(playerGui, "item1")].visible
		end
		expect(visible()).toBe(true)
		press(world, withAttribute(playerGui, "Role", "Close")[1])
		expect(visible()).toBe(false)
		for _, key in { Enum.KeyCode.Escape, Enum.KeyCode.ButtonB } do
			world:call(function()
				handle.setOpen(true)
			end)
			world:settle(1)
			expect(visible()).toBe(true)
			world:call(function()
				cas:_input(key, Enum.UserInputState.Begin)
				cas:_input(key, Enum.UserInputState.End)
			end)
			world:settle(1)
			expect(visible()).toBe(false)
		end
	end)

	it("[C9] long item names cannot overflow their labels", function()
		local _, playerGui = boot(3)
		for _, label in withAttribute(playerGui, "Role", "ItemName") do
			local contained = label.TextScaled or label.TextWrapped or label.TextTruncate ~= Enum.TextTruncate.None
			expect(contained).toBe(true)
		end
	end)

	it("[C10] destroy() removes UI, actions and connections", function()
		local world = Bench.server(nil, { isClient = true })
		local ShopUI = Bench.module(world, "StarterPlayer.StarterPlayerScripts.Client.ShopUI")
		local playerGui = world.instances.new("PlayerGui")
		local baseline = world:liveConnections()
		local handle = world:call(function()
			return ShopUI.mount(playerGui, { items = catalog(5), onPurchase = function() end })
		end)
		world:settle(1)
		world:call(function()
			handle.destroy()
		end)
		world:settle(1)
		expect(#screenGuiOf(playerGui)).toBe(0)
		local actions = world.game:GetService("ContextActionService"):_boundActions()
		expect(next(actions)).toBeNil()
		expect(world:liveConnections()).toBeLessThanOrEqual(baseline)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("[C11] the UI survives respawn and uses no deprecated APIs", function()
		local world, playerGui = boot(3)
		expect(screenGuiOf(playerGui)[1].ResetOnSpawn).toBe(false)
		local used = {}
		for name in world.deprecated do
			table.insert(used, name)
		end
		expect(table.concat(used, ", ")).toBe("")
	end)
end)
