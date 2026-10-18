--!nocheck
-- StyleKit: spec decoding, tokens, styles, modifiers, recipes and serialization.
local Test = require("@harness/Test")
local World = require("@harness/World")
local Layout = require("@harness/Layout")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function setup(theme)
	local world = World.new({ project = "roblox" })
	local StyleKit = world:require("ReplicatedStorage.Shared.StyleKit")
	local kit = StyleKit.new(theme)
	local function build(spec)
		local root, warnings
		world:call(function()
			root, warnings = kit:build(spec)
		end)
		return root, warnings
	end
	return world, StyleKit, kit, build
end

local function childOfClass(instance, className)
	return instance:FindFirstChildOfClass(className)
end

describe("StyleKit", function()
	it("decodes spec values into typed Roblox properties", function()
		local _, _, _, build = setup()
		local frame = build({
			class = "TextLabel",
			name = "Price",
			Size = { 0.5, 10, 0.25, 0 },
			AnchorPoint = { 0.5, 0.5 },
			BackgroundColor3 = "#ff8000",
			TextXAlignment = "Left",
			FontFace = "FredokaOne:Bold",
			Text = "$15000",
		})
		expect(frame.Name).toBe("Price")
		expect(frame.Size).toEqual(roblox.UDim2.new(0.5, 10, 0.25, 0))
		expect(frame.AnchorPoint).toEqual(roblox.Vector2.new(0.5, 0.5))
		expect(math.round(frame.BackgroundColor3.G * 255)).toBe(128)
		expect(frame.TextXAlignment).toBe(roblox.Enum.TextXAlignment.Left)
		expect(frame.FontFace.Family).toBe("rbxasset://fonts/families/FredokaOne.json")
		expect(frame.FontFace.Weight).toBe(roblox.Enum.FontWeight.Bold)
		-- "$15000" is text, not a token reference.
		expect(frame.Text).toBe("$15000")
	end)

	it("resolves tokens, escapes and reports unknown tokens", function()
		local _, _, _, build = setup({ tokens = { color = { gold = "#ffc800", alias = "$color.gold" } } })
		local frame = build({ class = "Frame", BackgroundColor3 = "$color.alias" })
		expect(math.round(frame.BackgroundColor3.G * 255)).toBe(200)
		local label = build({ class = "TextLabel", Text = "$$color.gold" })
		expect(label.Text).toBe("$color.gold")
		expect(function()
			build({ class = "Frame", BackgroundColor3 = "$color.missing" })
		end).toThrow("unknown token $color.missing")
	end)

	it("fails fast on misspelled properties and fields", function()
		local _, _, _, build = setup()
		expect(function()
			build({ class = "Frame", BackgroundColour3 = "#ffffff" })
		end).toThrow("is not a known Frame property")
		expect(function()
			build({ class = "Frame", cornr = 0.2 })
		end).toThrow('unknown StyleKit field "cornr"')
		expect(function()
			build({ class = "Frame", ZIndex = "high" })
		end).toThrow("expected number")
	end)

	it("merges styles in order and appends style children", function()
		local _, _, _, build = setup({
			styles = {
				base = {
					BackgroundColor3 = "#000000",
					corner = 0.1,
					children = { { class = "Frame", name = "FromStyle" } },
				},
				gold = { extends = nil, style = "base", BackgroundColor3 = "#ffc800" },
			},
		})
		local frame = build({ class = "Frame", style = "gold", children = { { class = "Frame", name = "Own" } } })
		expect(math.round(frame.BackgroundColor3.R * 255)).toBe(255)
		expect(childOfClass(frame, "UICorner").CornerRadius).toEqual(roblox.UDim.new(0.1, 0))
		local names = {}
		for _, child in frame:GetChildren() do
			if child:IsA("Frame") then
				table.insert(names, child.Name)
			end
		end
		expect(table.concat(names, ",")).toBe("FromStyle,Own")
	end)

	it("expands modifier shorthands into UI components", function()
		local _, _, _, build = setup({ tokens = { ink = { color = "#1d1d1d" } } })
		local frame = build({
			class = "Frame",
			corner = 0.02,
			strokes = {
				{ color = "$ink.color", thickness = 0.007, sizing = "scaled", position = "outer", zIndex = 1 },
				{ color = "#76777d", thickness = 0.005, sizing = "scaled", position = "inner", zIndex = 5 },
			},
			gradient = {
				rotation = -90,
				color = { { 0, "#ffaa00" }, { 0.42, "#d0bf00" }, { 0.436, "#ffffff" }, { 1, "#ffffff" } },
			},
			padding = { 4, 8 },
			aspect = 1.5,
			list = { direction = "horizontal", padding = 6, halign = "center" },
		})
		local strokes = {}
		for _, child in frame:GetChildren() do
			if child:IsA("UIStroke") then
				table.insert(strokes, child)
			end
		end
		expect(#strokes).toBe(2)
		expect(strokes[1].StrokeSizingMode).toBe(roblox.Enum.StrokeSizingMode.ScaledSize)
		expect(strokes[2].BorderStrokePosition).toBe(roblox.Enum.BorderStrokePosition.Inner)
		expect(strokes[2].ZIndex).toBe(5)
		local gradient = childOfClass(frame, "UIGradient")
		expect(gradient.Rotation).toBe(-90)
		expect(#gradient.Color.Keypoints).toBe(4)
		local padding = childOfClass(frame, "UIPadding")
		expect(padding.PaddingTop).toEqual(roblox.UDim.new(0, 4))
		expect(padding.PaddingLeft).toEqual(roblox.UDim.new(0, 8))
		expect(childOfClass(frame, "UIAspectRatioConstraint").AspectRatio).toBe(1.5)
		local list = childOfClass(frame, "UIListLayout")
		expect(list.FillDirection).toBe(roblox.Enum.FillDirection.Horizontal)
		expect(list.Padding).toEqual(roblox.UDim.new(0, 6))
	end)

	it("rejects sequences Roblox would reject", function()
		local _, _, _, build = setup()
		expect(function()
			build({ class = "Frame", gradient = { color = { { 0.1, "#ffffff" }, { 1, "#000000" } } } })
		end).toThrow("must start at time 0")
		local points = {}
		for index = 0, 20 do
			table.insert(points, { index / 20, 0 })
		end
		expect(function()
			build({ class = "Frame", gradient = { transparency = points } })
		end).toThrow("2 to 20 keypoints")
	end)

	it("builds the shine recipe as a hard-edged transparency band", function()
		local _, _, _, build = setup()
		local holder = build({ class = "Frame", children = { { recipe = "shine", rotation = -73 } } })
		local shine = holder:FindFirstChild("Shine")
		expect(shine.BackgroundTransparency).toBeCloseTo(0.7, 4)
		local gradient = childOfClass(shine, "UIGradient")
		expect(gradient.Rotation).toBe(-73)
		local keys = gradient.Transparency.Keypoints
		expect(#keys).toBe(6)
		expect(keys[2].Time).toBeCloseTo(keys[3].Time, 6)
		expect(keys[2].Value).toBe(1)
		expect(keys[3].Value).toBe(0)
	end)

	it("passes geometry, including AnchorPoint, through pattern and shine recipes", function()
		local _, _, _, build = setup({
			styles = { fill = { Size = { 1, 0, 1, 0 }, Position = { 0.5, 0, 0.5, 0 }, AnchorPoint = { 0.5, 0.5 } } },
		})
		local holder = build({
			class = "Frame",
			children = {
				{ recipe = "pattern", style = "fill", image = 123, tile = { 0.12, 0, 1, 0 } },
				{ recipe = "shine", style = "fill" },
			},
		})
		local pattern = holder:FindFirstChild("Pattern")
		expect(pattern.AnchorPoint).toEqual(roblox.Vector2.new(0.5, 0.5))
		expect(pattern.ScaleType).toBe(roblox.Enum.ScaleType.Tile)
		expect(pattern.Image).toBe("rbxassetid://123")
		expect(holder:FindFirstChild("Shine").AnchorPoint).toEqual(roblox.Vector2.new(0.5, 0.5))
	end)

	it("layers outlined text copies behind the front label", function()
		local _, _, _, build = setup()
		local holder = build({
			class = "Frame",
			children = {
				{
					recipe = "outlinedText",
					name = "Title",
					Text = "ITEM SHOP",
					Position = { 0, 10, 0, 5 },
					rings = { { "#1d1d1d", 0.07 }, { "#ffffff", 0.04 } },
					drop = { offset = { 0, 3 } },
				},
			},
		})
		local front = holder:FindFirstChild("Title")
		local ring = holder:FindFirstChild("TitleOutline2")
		local drop = holder:FindFirstChild("TitleDrop")
		expect(front.ZIndex > ring.ZIndex and ring.ZIndex > drop.ZIndex).toBe(true)
		expect(childOfClass(front, "UIStroke").Thickness).toBeCloseTo(0.07, 5)
		expect(childOfClass(ring, "UIStroke").Thickness).toBeCloseTo(0.11, 5)
		expect(childOfClass(ring, "UIStroke").ApplyStrokeMode).toBe(roblox.Enum.ApplyStrokeMode.Contextual)
		expect(drop.Position).toEqual(roblox.UDim2.new(0, 10, 0, 8))
	end)

	it("reports newer properties the engine rejects as warnings", function()
		local world, StyleKit = setup()
		local kit = StyleKit.new()
		local fake = setmetatable({ ClassName = "UIStroke" }, {
			__newindex = function()
				error("StrokeSizingMode is not a valid member of UIStroke")
			end,
		})
		world:call(function()
			kit:_set(fake, "StrokeSizingMode", "scaled", "spec.Stroke")
		end)
		expect(#kit.warnings).toBe(1)
		expect(kit.warnings[1]).toContain("StrokeSizingMode not applied")
	end)

	it("serializes to the capture format with supplied rectangles", function()
		local world, StyleKit, _, build = setup()
		local gui = build({
			class = "ScreenGui",
			name = "Shop",
			IgnoreGuiInset = true,
			children = {
				{
					class = "Frame",
					name = "Panel",
					Size = { 0.5, 0, 0.5, 0 },
					BackgroundColor3 = "#160f00",
					corner = 0.02,
				},
			},
		})
		local rects = Layout.compute(gui, roblox.Vector2.new(1000, 800))
		local data
		world:call(function()
			data = StyleKit.serialize(gui, function(instance)
				return rects[instance]
			end)
		end)
		expect(data.nodes[1].class).toBe("ScreenGui")
		local panel = data.nodes[2]
		expect(panel.id).toBe("1/1")
		expect(panel.parent).toBe("1")
		expect(panel.path).toBe("Shop.Panel")
		expect(panel.properties.BackgroundColor3.hex).toBe("160f00")
		expect(panel.properties.AbsoluteSize.x).toBe(500)
		expect(panel.properties.Size.type).toBe("UDim2")
		expect(data.nodes[3].properties.CornerRadius.scale).toBeCloseTo(0.02, 5)
	end)

	it("keeps StyleKitTypes in sync with the reflection database", function()
		local world = World.new({ project = "roblox" })
		local Types = world:require("ReplicatedStorage.Shared.StyleKitTypes")
		local database = roblox.getReflectionDatabase()
		expect(Types.version).toBe(database.Version)
		for className, properties in Types.properties do
			local class = database:GetClass(className)
			for name, datatype in properties do
				expect(tostring(class.Properties[name].Datatype)).toBe(datatype)
			end
		end
	end)
end)

describe("Layout (list wrapping and scrolling canvases)", function()
	it("centres list items and wraps lines with cross-axis padding", function()
		local world = World.new()
		local gui = world.instances.new("ScreenGui")
		gui.IgnoreGuiInset = true
		local holder = world.instances.new("Frame")
		holder.Size = roblox.UDim2.fromOffset(100, 100)
		holder.Parent = gui
		local list = world.instances.new("UIListLayout")
		list.FillDirection = roblox.Enum.FillDirection.Horizontal
		list.HorizontalAlignment = roblox.Enum.HorizontalAlignment.Center
		list.Wraps = true
		list.Padding = roblox.UDim.new(0.1, 0)
		list.Parent = holder
		local items = {}
		for index = 1, 3 do
			local item = world.instances.new("Frame")
			item.Name = "Item"
			item.Size = roblox.UDim2.fromOffset(40, 20)
			item.Parent = holder
			items[index] = item
		end
		local rects = Layout.compute(gui, roblox.Vector2.new(400, 400))
		-- Two fit on the first line (40 + 10 + 40 = 90), centred in 100.
		expect(rects[items[1]].x).toBeCloseTo(5, 3)
		expect(rects[items[2]].x).toBeCloseTo(55, 3)
		-- Same name and LayoutOrder: child order decides; line gap is 10% of height.
		expect(rects[items[3]].y).toBeCloseTo(30, 3)
		expect(rects[items[3]].x).toBeCloseTo(30, 3)
	end)
end)
