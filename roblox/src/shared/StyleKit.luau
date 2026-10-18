--!strict
--[[
	StyleKit: builds Roblox 2D UI from a declarative spec, and serializes UI
	back to Rodexbot's capture format so it can be previewed and compared
	with a reference image offline.

		local StyleKit = require(ReplicatedStorage.Shared.StyleKit)
		local kit = StyleKit.new({
			tokens = { color = { gold = "#ffc800", ink = "#1d1d1d" } },
			styles = { chip = { corner = 0.25, stroke = { color = "$color.ink", thickness = 0.06, sizing = "scaled" } } },
		})
		local gui, warnings = kit:build({
			class = "ScreenGui", name = "Shop",
			children = {
				{ class = "Frame", name = "Header", style = "chip",
				  Size = { 0.5, 0, 0.1, 0 }, BackgroundColor3 = "$color.gold" },
			},
		}, playerGui)

	A node is a table with `class`, optional `name`, Roblox properties under
	capitalised keys (or a `props` table), and StyleKit fields in lowercase:

	  style       style name or list; styles are node fragments merged in order
	  corner      UICorner: scale number, {scale, offset}, or {topLeft=..., ...}
	  stroke(s)   UIStroke: {color, thickness, sizing="scaled"|"fixed",
	              position="outer"|"inner"|"center", mode="border"|"contextual",
	              transparency, join, zIndex, offset={s,o}, gradient}
	  gradient    UIGradient: {color, transparency, rotation, offset={x,y}}
	  padding     UIPadding: offset number, or {top, right, bottom, left}
	  aspect      UIAspectRatioConstraint: ratio, or {ratio, type, axis}
	  sizeLimit   UISizeConstraint {min={x,y}, max={x,y}}
	  textLimit   UITextSizeConstraint {min, max}
	  uiScale     UIScale number
	  list, grid  UIListLayout / UIGridLayout settings
	  flex        UIFlexItem {mode, grow, shrink}
	  shadow      UIShadow {color, transparency, offset, blur, spread, zIndex}
	  attributes  table passed to SetAttribute
	  recipe      name in StyleKit.recipes; expands to one or more nodes
	  children    list of nodes

	Values: colours as "#rrggbb" or {r, g, b} 0-255; UDim2 as {xs, xo, ys, yo};
	UDim as {scale, offset}; Vector2 as {x, y}; Rect as {x0, y0, x1, y1};
	ColorSequence as a colour or {{time, colour}, ...}; NumberSequence as a
	number or {{time, value}, ...}; Font as "FredokaOne", "FredokaOne:Bold" or
	{family, weight, style}; enums by item name; images as an asset id number
	or "rbxassetid://..." string. "$group.name" strings refer to theme tokens
	("$15000" is plain text; "$$" escapes a leading "$").
	Roblox datatypes are also accepted as-is when the spec is written in Luau.

	Property names and types come from StyleKitTypes (generated from Roblox's
	reflection data), so a misspelt property fails the build. Newer properties
	that a client or Studio version may not support (UIStroke sizing/position,
	UIGradient type/scale/tile, per-corner radii, UIShadow) are applied in
	pcall; failures are returned as warnings instead of aborting the build.
]]

local Types = require(script.Parent.StyleKitTypes)

export type Node = { [string]: any }
export type Theme = {
	tokens: { [string]: any }?,
	styles: { [string]: Node }?,
}
export type AbsoluteRect = { x: number, y: number, width: number, height: number, rotation: number? }

local StyleKit = {}
StyleKit.__index = StyleKit

export type Kit = typeof(setmetatable(
	{} :: {
		tokens: { [string]: any },
		styles: { [string]: Node },
		warnings: { string },
	},
	StyleKit
))

-- Properties added to Roblox recently enough that some Studio or client
-- versions reject them; set in pcall and reported as warnings.
local NEWER = {
	UIStroke = { StrokeSizingMode = true, BorderOffset = true, BorderStrokePosition = true, ZIndex = true },
	UIGradient = { Type = true, Scale = true, TileMode = true },
	UICorner = { TopLeftRadius = true, TopRightRadius = true, BottomRightRadius = true, BottomLeftRadius = true },
}
local NEWER_CLASSES = { UIShadow = true }

local NODE_FIELDS = {
	class = true,
	name = true,
	style = true,
	props = true,
	corner = true,
	stroke = true,
	strokes = true,
	gradient = true,
	padding = true,
	aspect = true,
	sizeLimit = true,
	textLimit = true,
	uiScale = true,
	list = true,
	grid = true,
	flex = true,
	shadow = true,
	attributes = true,
	recipe = true,
	children = true,
	extends = true,
	params = true,
}

local ALIASES = {
	scaled = "ScaledSize",
	fixed = "FixedSize",
	outer = "Outer",
	inner = "Inner",
	center = "Center",
	border = "Border",
	contextual = "Contextual",
	round = "Round",
	bevel = "Bevel",
	miter = "Miter",
	horizontal = "Horizontal",
	vertical = "Vertical",
	left = "Left",
	right = "Right",
	top = "Top",
	bottom = "Bottom",
	layoutOrder = "LayoutOrder",
	name = "Name",
}

-- ------------------------------------------------------------------ values

local function propertyType(className: string, property: string): string?
	local current: string? = className
	while current do
		local properties = Types.properties[current]
		if properties and properties[property] then
			return properties[property]
		end
		current = Types.superclass[current]
	end
	return nil
end
StyleKit.propertyType = propertyType

local function isDatatype(value: any): boolean
	local kind = typeof(value)
	return kind ~= "table" and kind ~= "string" and kind ~= "number" and kind ~= "boolean" and kind ~= "nil"
end

local function parseColor(value: any): Color3
	if typeof(value) == "Color3" then
		return value
	end
	if type(value) == "string" then
		local text: string = value
		local hex = text:gsub("^#", "")
		assert(#hex == 6 and hex:match("^%x+$"), "colour must be #rrggbb, got " .. text)
		return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
	end
	if type(value) == "table" and #value == 3 then
		return Color3.fromRGB(value[1], value[2], value[3])
	end
	error("cannot read a colour from " .. typeof(value))
end
StyleKit.color = parseColor

local function parseUDim(value: any): UDim
	if typeof(value) == "UDim" then
		return value
	end
	assert(type(value) == "table" and #value == 2, "UDim must be {scale, offset}")
	return UDim.new(value[1], value[2])
end

local function parseUDim2(value: any): UDim2
	if typeof(value) == "UDim2" then
		return value
	end
	assert(type(value) == "table", "UDim2 must be {xs, xo, ys, yo}")
	if value.scale or value.offset then
		local scale = value.scale or { 0, 0 }
		local offset = value.offset or { 0, 0 }
		return UDim2.new(scale[1], offset[1], scale[2], offset[2])
	end
	assert(#value == 4, "UDim2 must be {xs, xo, ys, yo}")
	return UDim2.new(value[1], value[2], value[3], value[4])
end

local function parseVector2(value: any): Vector2
	if typeof(value) == "Vector2" then
		return value
	end
	assert(type(value) == "table" and #value == 2, "Vector2 must be {x, y}")
	return Vector2.new(value[1], value[2])
end

local function checkTimes(points: { any }, what: string)
	assert(#points >= 2 and #points <= 20, what .. " needs 2 to 20 keypoints")
	assert(points[1][1] == 0 and points[#points][1] == 1, what .. " must start at time 0 and end at time 1")
	for index = 2, #points do
		assert(points[index][1] >= points[index - 1][1], what .. " keypoint times must not decrease")
	end
end

local function parseColorSequence(value: any): ColorSequence
	if typeof(value) == "ColorSequence" then
		return value
	end
	if
		type(value) == "string"
		or typeof(value) == "Color3"
		or (type(value) == "table" and type(value[1]) == "number")
	then
		return ColorSequence.new(parseColor(value))
	end
	checkTimes(value, "ColorSequence")
	local keypoints: { any } = {}
	for _, point in value do
		local keypoint: any = ColorSequenceKeypoint.new(point[1], parseColor(point[2]))
		table.insert(keypoints, keypoint)
	end
	return ColorSequence.new(keypoints)
end

local function parseNumberSequence(value: any): NumberSequence
	if typeof(value) == "NumberSequence" then
		return value
	end
	if type(value) == "number" then
		return NumberSequence.new(value)
	end
	checkTimes(value, "NumberSequence")
	local keypoints: { any } = {}
	for _, point in value do
		local keypoint: any = NumberSequenceKeypoint.new(point[1], point[2])
		table.insert(keypoints, keypoint)
	end
	return NumberSequence.new(keypoints)
end

local function parseFont(value: any): Font
	if typeof(value) == "Font" then
		return value
	end
	local family: any, weight: any, style: any = value, "Regular", "Normal"
	if type(value) == "table" then
		family, weight, style = value.family or value[1], value.weight or "Regular", value.style or "Normal"
	elseif type(value) == "string" and string.find(value, ":") then
		family, weight = string.match(value, "^([^:]+):(.+)$")
	end
	assert(type(family) == "string", "font needs a family")
	if not string.find(family, "://") then
		family = "rbxasset://fonts/families/" .. family .. ".json"
	end
	local fontWeight = (Enum.FontWeight :: any)[weight]
	local fontStyle = (Enum.FontStyle :: any)[style]
	assert(fontWeight and fontStyle, "unknown font weight or style: " .. tostring(weight) .. ", " .. tostring(style))
	return Font.new(family, fontWeight, fontStyle)
end
StyleKit.font = parseFont

local function parseEnum(enumName: string, value: any): EnumItem
	if typeof(value) == "EnumItem" then
		return value
	end
	assert(type(value) == "string", "expected an Enum." .. enumName .. " item name")
	local text: string = value
	local itemName = string.match(text, "^Enum%.[%w_]+%.([%w_]+)$") or ALIASES[text] or text
	local ok, item = pcall(function()
		return (Enum :: any)[enumName][itemName]
	end)
	if not ok or item == nil then
		error(string.format("%q is not an Enum.%s item", text, enumName))
	end
	return item
end

-- Converts a spec value to the Roblox value for a property type.
function StyleKit.decode(typeName: string, value: any): any
	if isDatatype(value) and typeName:sub(1, 5) ~= "Enum." then
		return value
	end
	if typeName == "Bool" then
		assert(type(value) == "boolean", "expected boolean")
		return value
	elseif typeName == "Float32" or typeName == "Float64" or typeName == "Int32" or typeName == "Int64" then
		assert(type(value) == "number", "expected number")
		return value
	elseif typeName == "String" then
		return tostring(value)
	elseif typeName == "ContentId" then
		if type(value) == "number" then
			return "rbxassetid://" .. string.format("%d", value)
		end
		return tostring(value)
	elseif typeName == "Color3" then
		return parseColor(value)
	elseif typeName == "UDim" then
		return parseUDim(value)
	elseif typeName == "UDim2" then
		return parseUDim2(value)
	elseif typeName == "Vector2" then
		return parseVector2(value)
	elseif typeName == "Rect" then
		if typeof(value) == "Rect" then
			return value
		end
		return Rect.new(value[1], value[2], value[3], value[4])
	elseif typeName == "ColorSequence" then
		return parseColorSequence(value)
	elseif typeName == "NumberSequence" then
		return parseNumberSequence(value)
	elseif typeName == "Font" then
		return parseFont(value)
	elseif typeName:sub(1, 5) == "Enum." then
		return parseEnum(typeName:sub(6), value)
	end
	error("StyleKit cannot decode " .. typeName .. " values from a spec; pass a Roblox value")
end

-- ------------------------------------------------------------------ theme

function StyleKit.new(theme: Theme?): Kit
	local source: Theme = theme or {}
	return setmetatable({
		tokens = source.tokens or {},
		styles = source.styles or {},
		warnings = {},
	}, StyleKit)
end

local TOKEN = "^%$[%a_][%w_]*%.[%a_][%w_%.]*$"

-- Resolves "$group.name" token references, recursively, in plain tables.
-- Only "$" followed by a dotted identifier path is a reference, so text such
-- as "$15000" stays literal; write "$$" for a literal leading "$" otherwise.
function StyleKit.resolve(self: Kit, value: any, depth: number?): any
	local level = depth or 0
	assert(level < 32, "token reference cycle")
	if type(value) == "string" and string.sub(value, 1, 2) == "$$" then
		return string.sub(value, 2)
	elseif type(value) == "string" and string.match(value, TOKEN) then
		local current: any = self.tokens
		for part in string.gmatch(string.sub(value, 2), "[^%.]+") do
			current = if type(current) == "table" then current[part] else nil
		end
		if current == nil then
			error("unknown token " .. value)
		end
		return self:resolve(current, level + 1)
	elseif type(value) == "table" then
		local copy = {}
		for key, item in value do
			copy[key] = self:resolve(item, level + 1)
		end
		return copy
	end
	return value
end

local function merge(base: Node, extra: Node): Node
	local result = table.clone(base)
	for key, value in extra do
		if (key == "props" or key == "attributes" or key == "params") and type(result[key]) == "table" then
			local combined = table.clone(result[key])
			for k, v in value do
				combined[k] = v
			end
			result[key] = combined
		elseif key == "children" and type(result.children) == "table" then
			local combined: { any } = table.clone(result.children :: { any })
			for _, child in value do
				table.insert(combined, child)
			end
			result.children = combined
		else
			result[key] = value
		end
	end
	return result
end

function StyleKit._applyStyles(self: Kit, node: Node, seen: { [string]: boolean }?): Node
	local names = node.style
	if names == nil then
		return node
	end
	if type(names) == "string" then
		names = { names }
	end
	local visited = seen or {}
	local result: Node = {}
	for _, name in names do
		assert(not visited[name], "style cycle at " .. name)
		local style = self.styles[name]
		assert(style, "unknown style " .. tostring(name))
		visited[name] = true
		result = merge(result, self:_applyStyles(style, visited))
		visited[name] = nil
	end
	local own = table.clone(node)
	own.style = nil
	return merge(result, own)
end

-- ------------------------------------------------------------------ build

function StyleKit._set(self: Kit, instance: Instance, property: string, value: any, where: string)
	local className = instance.ClassName
	local typeName = propertyType(className, property)
	local resolved = self:resolve(value)
	local decoded
	if typeName then
		local ok, result = pcall(StyleKit.decode, typeName, resolved)
		if not ok then
			error(string.format("%s.%s: %s", where, property, tostring(result)), 0)
		end
		decoded = result
	elseif isDatatype(resolved) then
		-- A Roblox value for a property newer than StyleKitTypes: try it.
		decoded = resolved
	else
		error(
			string.format(
				"%s: %s is not a known %s property (StyleKitTypes %s); check the spelling or pass a Roblox value",
				tostring(where),
				tostring(property),
				tostring(className),
				tostring(Types.version)
			),
			0
		)
	end
	local newer = (NEWER[className] and NEWER[className][property]) or NEWER_CLASSES[className]
	if newer or typeName == nil then
		local ok, problem = pcall(function()
			(instance :: any)[property] = decoded
		end)
		if not ok then
			table.insert(self.warnings, string.format("%s.%s not applied: %s", where, property, tostring(problem)))
		end
	else
		(instance :: any)[property] = decoded
	end
end

local function strokeProps(spec: { [string]: any }): Node
	local node: Node = { class = "UIStroke", name = spec.name, props = {} }
	local props = node.props
	props.Color = spec.color
	props.Thickness = spec.thickness
	props.Transparency = spec.transparency
	props.StrokeSizingMode = spec.sizing
	props.BorderStrokePosition = spec.position
	props.ApplyStrokeMode = spec.mode
	props.LineJoinMode = spec.join
	props.ZIndex = spec.zIndex
	props.BorderOffset = spec.offset
	props.Enabled = spec.enabled
	if spec.gradient then
		node.gradient = spec.gradient
	end
	return node
end

local function gradientNode(spec: { [string]: any }): Node
	return {
		class = "UIGradient",
		name = spec.name,
		props = {
			Color = spec.color,
			Transparency = spec.transparency,
			Rotation = spec.rotation,
			Offset = spec.offset,
			Type = spec.type,
			Scale = spec.scale,
			TileMode = spec.tile,
			Enabled = spec.enabled,
		},
	}
end

local function udimOf(value: any, scaleByDefault: boolean): any
	if type(value) == "number" then
		return if scaleByDefault then { value, 0 } else { 0, value }
	end
	return value
end

-- Turns lowercase modifier fields into child nodes.
local function modifierNodes(node: Node): { Node }
	local out: { any } = {}
	local corner = node.corner
	if corner ~= nil then
		if
			type(corner) == "table" and (corner.topLeft or corner.topRight or corner.bottomLeft or corner.bottomRight)
		then
			local base = corner.radius
			table.insert(out, {
				class = "UICorner",
				props = {
					CornerRadius = if base ~= nil then udimOf(base, true) else nil,
					TopLeftRadius = udimOf(corner.topLeft or base or 0, true),
					TopRightRadius = udimOf(corner.topRight or base or 0, true),
					BottomRightRadius = udimOf(corner.bottomRight or base or 0, true),
					BottomLeftRadius = udimOf(corner.bottomLeft or base or 0, true),
				},
			})
		else
			table.insert(out, { class = "UICorner", props = { CornerRadius = udimOf(corner, true) } })
		end
	end
	if node.stroke then
		table.insert(out, strokeProps(node.stroke))
	end
	for _, stroke in node.strokes or {} do
		table.insert(out, strokeProps(stroke))
	end
	if node.gradient then
		table.insert(out, gradientNode(node.gradient))
	end
	local padding = node.padding
	if padding ~= nil then
		local each = if type(padding) == "number" then { padding, padding, padding, padding } else padding
		local top = each.top or each[1] or 0
		local right = each.right or each[2] or top
		local bottom = each.bottom or each[3] or top
		local left = each.left or each[4] or right
		table.insert(out, {
			class = "UIPadding",
			props = {
				PaddingTop = udimOf(top, false),
				PaddingRight = udimOf(right, false),
				PaddingBottom = udimOf(bottom, false),
				PaddingLeft = udimOf(left, false),
			},
		})
	end
	local aspect = node.aspect
	if aspect ~= nil then
		local spec = if type(aspect) == "number" then { ratio = aspect } else aspect
		table.insert(out, {
			class = "UIAspectRatioConstraint",
			props = { AspectRatio = spec.ratio, AspectType = spec.type, DominantAxis = spec.axis },
		})
	end
	if node.sizeLimit then
		table.insert(out, {
			class = "UISizeConstraint",
			props = { MinSize = node.sizeLimit.min, MaxSize = node.sizeLimit.max },
		})
	end
	if node.textLimit then
		table.insert(out, {
			class = "UITextSizeConstraint",
			props = { MinTextSize = node.textLimit.min, MaxTextSize = node.textLimit.max },
		})
	end
	if node.uiScale ~= nil then
		table.insert(out, { class = "UIScale", props = { Scale = node.uiScale } })
	end
	local list = node.list
	if list then
		table.insert(out, {
			class = "UIListLayout",
			props = {
				FillDirection = list.direction,
				Padding = list.padding and udimOf(list.padding, false),
				HorizontalAlignment = list.halign,
				VerticalAlignment = list.valign,
				SortOrder = list.sort or "LayoutOrder",
				Wraps = list.wraps,
				HorizontalFlex = list.hflex,
				VerticalFlex = list.vflex,
			},
		})
	end
	local grid = node.grid
	if grid then
		table.insert(out, {
			class = "UIGridLayout",
			props = {
				CellSize = grid.cell,
				CellPadding = grid.padding,
				FillDirection = grid.direction,
				FillDirectionMaxCells = grid.maxCells,
				HorizontalAlignment = grid.halign,
				VerticalAlignment = grid.valign,
				SortOrder = grid.sort or "LayoutOrder",
			},
		})
	end
	if node.flex then
		table.insert(out, {
			class = "UIFlexItem",
			props = { FlexMode = node.flex.mode, GrowRatio = node.flex.grow, ShrinkRatio = node.flex.shrink },
		})
	end
	local shadow = node.shadow
	if shadow then
		table.insert(out, {
			class = "UIShadow",
			props = {
				Color = shadow.color,
				Transparency = shadow.transparency,
				Offset = shadow.offset,
				BlurRadius = shadow.blur and udimOf(shadow.blur, false),
				Spread = shadow.spread,
				ZIndex = shadow.zIndex,
			},
		})
	end
	return out
end

function StyleKit._expand(self: Kit, node: Node): { Node }
	local styled = self:_applyStyles(node)
	local recipeName = styled.recipe
	if recipeName == nil then
		return { styled }
	end
	local recipe = StyleKit.recipes[recipeName]
	assert(recipe, "unknown recipe " .. tostring(recipeName))
	local params = table.clone(styled)
	params.recipe = nil
	local produced = recipe(self:resolve(params), self)
	local nodes = if produced.class or produced.recipe then { produced } else produced
	local expanded = {}
	for _, item in nodes do
		for _, child in self:_expand(item) do
			table.insert(expanded, child)
		end
	end
	return expanded
end

function StyleKit._buildOne(self: Kit, node: Node, parent: Instance?, where: string): Instance
	local className = node.class
	assert(type(className) == "string", where .. ": node needs a class")
	for key in node do
		if type(key) == "string" and key:sub(1, 1):lower() == key:sub(1, 1) and not NODE_FIELDS[key] then
			error(string.format("%s: unknown StyleKit field %q", where, key), 0)
		end
	end
	local ok, created = pcall(Instance.new, className)
	if not ok then
		if NEWER_CLASSES[className] then
			table.insert(
				self.warnings,
				string.format("%s: %s not created: %s", tostring(where), tostring(className), tostring(created))
			)
			return nil :: any
		end
		error(created, 0)
	end
	local instance: Instance = created
	local name = node.name or className
	instance.Name = name
	local here = where .. "." .. name

	local properties: { [string]: any } = {}
	for key, value in node do
		if type(key) == "string" and key:sub(1, 1):upper() == key:sub(1, 1) then
			properties[key] = value
		end
	end
	for key, value in node.props or {} do
		properties[key] = value
	end
	local names: { string } = {}
	for key, value in properties do
		if value ~= nil and key ~= "Parent" and key ~= "Name" then
			table.insert(names, key :: string)
		end
	end
	table.sort(names)
	for _, key in names do
		self:_set(instance, key, properties[key], here)
	end
	for key, value in self:resolve(node.attributes or {}) do
		instance:SetAttribute(key, value)
	end
	local modifiers: Node = {}
	for key, value in node do
		if NODE_FIELDS[key] and key ~= "children" and key ~= "props" and key ~= "attributes" then
			modifiers[key] = self:resolve(value)
		end
	end
	for _, modifier in modifierNodes(modifiers) do
		self:_buildOne(modifier, instance, here)
	end
	for index, child in node.children or {} do
		for _, expanded in self:_expand(child) do
			self:_buildOne(expanded, instance, here .. "[" .. index .. "]")
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

-- Builds `spec` (a node, or a recipe that expands to exactly one node) under
-- `parent`. Returns the root instance and any warnings.
function StyleKit.build(self: Kit, spec: Node, parent: Instance?): (Instance, { string })
	table.clear(self.warnings)
	local nodes = self:_expand(spec)
	assert(#nodes == 1, "the root spec must expand to one node")
	local root = self:_buildOne(nodes[1], parent, "spec")
	return root, table.clone(self.warnings)
end

-- ------------------------------------------------------------------ recipes

local function band(center: number, width: number, opacity: number): { { number } }
	local low = math.clamp(center - width / 2, 0, 1)
	local high = math.clamp(center + width / 2, 0, 1)
	return { { low, 1 }, { low, 1 - opacity }, { high, 1 - opacity }, { high, 1 } }
end

StyleKit.recipes = {} :: { [string]: (params: Node, kit: Kit) -> any }

-- A diagonal highlight strip: a white Frame whose UIGradient transparency is
-- opaque only inside hard-edged bands. Matches the captured simulator shine
-- (bands 0.4034-0.5966, rotation -63..-73, BackgroundTransparency 0.7).
StyleKit.recipes.shine = function(params: Node)
	local bands = params.bands or { { params.center or 0.5, params.width or 0.193, 1 } }
	local points: { { number } } = { { 0, 1 } }
	for _, item in bands do
		for _, point in band(item[1], item[2], item[3] or 1) do
			table.insert(points, point)
		end
	end
	table.insert(points, { 1, 1 })
	return {
		class = "Frame",
		name = params.name or "Shine",
		props = {
			Size = params.Size or { 1, 0, 1, 0 },
			Position = params.Position,
			AnchorPoint = params.AnchorPoint,
			BackgroundColor3 = params.color or "#ffffff",
			BackgroundTransparency = params.transparency or 0.7,
			BorderSizePixel = 0,
			ZIndex = params.ZIndex,
		},
		corner = params.corner,
		gradient = { transparency = points, rotation = params.rotation or -66 },
	}
end

-- A repeating texture (studs, stripes, dots) over the parent.
StyleKit.recipes.pattern = function(params: Node)
	return {
		class = "ImageLabel",
		name = params.name or "Pattern",
		props = {
			Size = params.Size or { 1, 0, 1, 0 },
			Position = params.Position,
			AnchorPoint = params.AnchorPoint,
			BackgroundTransparency = 1,
			Image = params.image,
			ImageColor3 = params.color,
			ImageTransparency = params.transparency or 0.5,
			ScaleType = "Tile",
			TileSize = params.tile or { 0.12, 0, 1, 0 },
			ZIndex = params.ZIndex,
		},
		corner = params.corner,
		gradient = params.gradient,
	}
end

-- Cartoon text: a front TextLabel with a contextual outline, plus copies
-- behind it for extra outline rings and an optional offset drop. Each ring
-- is {color, thickness} with thickness as a fraction of font size; rings
-- accumulate outward. Returns sibling nodes (copies first, front last).
StyleKit.recipes.outlinedText = function(params: Node)
	local name = params.name or "Text"
	local rings: { any } = params.rings or { { "#1d1d1d", 0.07 } :: { any } }
	local z = params.ZIndex or 3
	local function label(suffix: string, zIndex: number, color: any, stroke: any, position: any): Node
		return {
			class = "TextLabel",
			name = name .. suffix,
			props = {
				Text = params.Text or "",
				FontFace = params.FontFace or "FredokaOne",
				TextColor3 = color,
				TextScaled = if params.TextScaled == nil then true else params.TextScaled,
				TextSize = params.TextSize,
				TextXAlignment = params.TextXAlignment,
				TextYAlignment = params.TextYAlignment,
				TextTransparency = params.TextTransparency,
				Size = params.Size or { 1, 0, 1, 0 },
				Position = position,
				AnchorPoint = params.AnchorPoint,
				Rotation = params.Rotation,
				BackgroundTransparency = 1,
				ZIndex = zIndex,
				LayoutOrder = params.LayoutOrder,
			},
			stroke = stroke,
			textLimit = params.textLimit,
			gradient = if suffix == "" then params.gradient else nil,
		}
	end
	local nodes: { Node } = {}
	local total = 0
	local thicknesses = {}
	for index, ring in rings do
		total += ring[2]
		thicknesses[index] = total
	end
	local drop = params.drop
	if drop then
		local position = StyleKit.decode("UDim2", params.Position or { 0, 0, 0, 0 })
		local offset = drop.offset or { 0, 3 }
		local shifted =
			UDim2.new(position.X.Scale, position.X.Offset + offset[1], position.Y.Scale, position.Y.Offset + offset[2])
		table.insert(
			nodes,
			label("Drop", z - #rings - 1, drop.color or "#000000", {
				color = drop.color or "#000000",
				thickness = total,
				sizing = "scaled",
				mode = "contextual",
				transparency = drop.transparency,
			}, shifted)
		)
	end
	for index = #rings, 2, -1 do
		local ring = rings[index]
		table.insert(
			nodes,
			label(
				"Outline" .. index,
				z - index + 1,
				ring[1],
				{ color = ring[1], thickness = thicknesses[index], sizing = "scaled", mode = "contextual" },
				params.Position
			)
		)
	end
	table.insert(
		nodes,
		label("", z, params.TextColor3 or "#ffffff", {
			color = rings[1][1],
			thickness = thicknesses[1],
			sizing = "scaled",
			mode = "contextual",
		}, params.Position)
	)
	return nodes
end

-- A shadow made from a darker copy of the shape behind it, for places where
-- UIShadow is unavailable. Returns {shadow, shape}.
StyleKit.recipes.dropShadow = function(params: Node)
	local shape = table.clone(params.shape)
	local position =
		StyleKit.decode("UDim2", shape.Position or (shape.props and shape.props.Position) or { 0, 0, 0, 0 })
	local offset = params.offset or { 0, 4 }
	local z = shape.ZIndex or (shape.props and shape.props.ZIndex) or 1
	return {
		{
			class = "Frame",
			name = (shape.name or "Shape") .. "Shadow",
			props = {
				Size = shape.Size or (shape.props and shape.props.Size),
				AnchorPoint = shape.AnchorPoint or (shape.props and shape.props.AnchorPoint),
				Position = UDim2.new(
					position.X.Scale,
					position.X.Offset + offset[1],
					position.Y.Scale,
					position.Y.Offset + offset[2]
				),
				BackgroundColor3 = params.color or "#000000",
				BackgroundTransparency = params.transparency or 0.6,
				BorderSizePixel = 0,
				ZIndex = z - 1,
				LayoutOrder = shape.LayoutOrder,
			},
			corner = shape.corner,
		},
		shape,
	}
end

-- --------------------------------------------------------------- serialize

local function hex(color: Color3): string
	return string.format(
		"%02x%02x%02x",
		math.round(color.R * 255),
		math.round(color.G * 255),
		math.round(color.B * 255)
	)
end

local function encode(value: any): any
	local kind = typeof(value)
	if kind == "boolean" or kind == "number" or kind == "string" then
		return value
	elseif kind == "Color3" then
		return { type = "Color3", hex = hex(value), r = value.R, g = value.G, b = value.B }
	elseif kind == "UDim" then
		return { type = "UDim", scale = value.Scale, offset = value.Offset }
	elseif kind == "UDim2" then
		return { type = "UDim2", x = { value.X.Scale, value.X.Offset }, y = { value.Y.Scale, value.Y.Offset } }
	elseif kind == "Vector2" then
		return { type = "Vector2", x = value.X, y = value.Y }
	elseif kind == "Rect" then
		return {
			type = "Rect",
			min = { type = "Vector2", x = value.Min.X, y = value.Min.Y },
			max = { type = "Vector2", x = value.Max.X, y = value.Max.Y },
		}
	elseif kind == "EnumItem" then
		return { type = "EnumItem", value = tostring(value) }
	elseif kind == "ColorSequence" then
		local points = {}
		for _, point in value.Keypoints do
			table.insert(points, { time = point.Time, value = encode(point.Value) })
		end
		return { type = "ColorSequence", keypoints = points }
	elseif kind == "NumberSequence" then
		local points = {}
		for _, point in value.Keypoints do
			table.insert(points, { time = point.Time, value = point.Value, envelope = point.Envelope })
		end
		return { type = "NumberSequence", keypoints = points }
	elseif kind == "Font" then
		return { type = "Font", family = value.Family, weight = tostring(value.Weight), style = tostring(value.Style) }
	end
	return nil
end
StyleKit.encode = encode

local function propertyNames(className: string): { string }
	local names = {}
	local current: string? = className
	while current do
		for name in Types.properties[current] or {} do
			table.insert(names, name)
		end
		current = Types.superclass[current]
	end
	table.sort(names)
	return names
end

-- Serializes `root` and its descendants in the capture format read by
-- `skills/rodexbot-ui/scripts/uitool.py`. `rects` supplies absolute
-- rectangles when the engine has not laid the UI out (tests); in Studio the
-- instances' own AbsolutePosition/AbsoluteSize/AbsoluteRotation are used.
function StyleKit.serialize(root: Instance, rects: ((Instance) -> AbsoluteRect?)?): { [string]: any }
	local nodes = {}
	local function visit(instance: Instance, id: string, parentId: string?, path: string)
		local properties: { [string]: any } = {}
		for _, name in propertyNames(instance.ClassName) do
			local ok, value = pcall(function()
				return (instance :: any)[name]
			end)
			if ok then
				local encoded = encode(value)
				if encoded ~= nil then
					properties[name] = encoded
				end
			end
		end
		if instance:IsA("GuiBase2d") then
			local rect = if rects then rects(instance) else nil
			if rect then
				properties.AbsolutePosition = { type = "Vector2", x = rect.x, y = rect.y }
				properties.AbsoluteSize = { type = "Vector2", x = rect.width, y = rect.height }
				properties.AbsoluteRotation = rect.rotation or 0
			elseif rects == nil then
				local gui = instance :: any
				properties.AbsolutePosition = encode(gui.AbsolutePosition)
				properties.AbsoluteSize = encode(gui.AbsoluteSize)
				properties.AbsoluteRotation = gui.AbsoluteRotation
			end
		end
		table.insert(nodes, {
			id = id,
			parent = parentId,
			class = instance.ClassName,
			name = instance.Name,
			path = path,
			properties = properties,
		})
		for index, child in instance:GetChildren() do
			visit(child, id .. "/" .. index, id, path .. "." .. child.Name)
		end
	end
	visit(root, "1", nil, root.Name)
	return { schemaVersion = 1, generator = "StyleKit", nodes = nodes }
end

return StyleKit
