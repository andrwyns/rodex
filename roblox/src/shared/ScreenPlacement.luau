--!strict

export type Box = { x: number, y: number, width: number, height: number }
export type Side = "Top" | "Bottom" | "Left" | "Right"
export type Align = "Start" | "Center" | "End"

export type PlaceOptions = {
	side: Side?,
	align: Align?,
	gap: number?,
	margin: number?,
}

export type Step = { name: string, minWidth: number }

local ScreenPlacement = {}

local OPPOSITE: { [Side]: Side } = { Top = "Bottom", Bottom = "Top", Left = "Right", Right = "Left" }
local ACROSS: { [Side]: { Side } } = {
	Top = { "Right", "Left" },
	Bottom = { "Right", "Left" },
	Left = { "Bottom", "Top" },
	Right = { "Bottom", "Top" },
}

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

function ScreenPlacement.box(x: number, y: number, width: number, height: number): Box
	assert(finite(x) and finite(y) and finite(width) and finite(height), "box values must be finite")
	return { x = x, y = y, width = math.max(0, width), height = math.max(0, height) }
end

function ScreenPlacement.fromRect(rect: Rect): Box
	return ScreenPlacement.box(rect.Min.X, rect.Min.Y, rect.Max.X - rect.Min.X, rect.Max.Y - rect.Min.Y)
end

function ScreenPlacement.fromGui(object: GuiObject | ScreenGui): Box
	local position, size = object.AbsolutePosition, object.AbsoluteSize
	return ScreenPlacement.box(position.X, position.Y, size.X, size.Y)
end

function ScreenPlacement.inset(box: Box, left: number, top: number, right: number?, bottom: number?): Box
	local r = if right == nil then left else right
	local b = if bottom == nil then top else bottom
	return ScreenPlacement.box(box.x + left, box.y + top, box.width - left - r, box.height - top - b)
end

function ScreenPlacement.contains(outer: Box, inner: Box, tolerance: number?): boolean
	local t = tolerance or 0
	return inner.x >= outer.x - t
		and inner.y >= outer.y - t
		and inner.x + inner.width <= outer.x + outer.width + t
		and inner.y + inner.height <= outer.y + outer.height + t
end

local function room(anchor: Box, area: Box, side: Side, gap: number): number
	if side == "Top" then
		return anchor.y - gap - area.y
	elseif side == "Bottom" then
		return area.y + area.height - (anchor.y + anchor.height + gap)
	elseif side == "Left" then
		return anchor.x - gap - area.x
	end
	return area.x + area.width - (anchor.x + anchor.width + gap)
end

function ScreenPlacement.place(
	anchor: Box,
	width: number,
	height: number,
	bounds: Box,
	options: PlaceOptions?
): (number, number, Side)
	assert(finite(width) and finite(height) and width >= 0 and height >= 0, "size must be finite and non-negative")
	local settings: PlaceOptions = options or {}
	local preferred: Side = settings.side or "Top"
	assert(OPPOSITE[preferred], "side must be Top, Bottom, Left or Right")
	local gap = settings.gap or 8
	local margin = settings.margin or 8
	local area = ScreenPlacement.inset(bounds, margin, margin)
	local order: { Side } = { preferred, OPPOSITE[preferred], ACROSS[preferred][1], ACROSS[preferred][2] }
	local chosen: Side? = nil
	local best: Side = preferred
	local bestRoom = -math.huge
	for _, side: Side in order do
		local need = if side == "Top" or side == "Bottom" then height else width
		local available = room(anchor, area, side, gap)
		if available >= need then
			chosen = side :: Side
			break
		end
		if available - need > bestRoom then
			best, bestRoom = side :: Side, available - need
		end
	end
	local side: Side = chosen or best
	local align = settings.align or "Center"
	local x, y
	if side == "Top" or side == "Bottom" then
		y = if side == "Top" then anchor.y - gap - height else anchor.y + anchor.height + gap
		x = if align == "Start"
			then anchor.x
			elseif align == "End" then anchor.x + anchor.width - width
			else anchor.x + (anchor.width - width) / 2
	else
		x = if side == "Left" then anchor.x - gap - width else anchor.x + anchor.width + gap
		y = if align == "Start"
			then anchor.y
			elseif align == "End" then anchor.y + anchor.height - height
			else anchor.y + (anchor.height - height) / 2
	end
	x = math.clamp(x, area.x, math.max(area.x, area.x + area.width - width))
	y = math.clamp(y, area.y, math.max(area.y, area.y + area.height - height))
	return x, y, side
end

function ScreenPlacement.attach(popup: GuiObject, anchor: GuiObject, bounds: Box, options: PlaceOptions?): Side
	local parent = popup.Parent
	assert(parent and parent:IsA("GuiBase2d"), "popup must be parented to a GUI container")
	local size = popup.AbsoluteSize
	local x, y, side = ScreenPlacement.place(ScreenPlacement.fromGui(anchor), size.X, size.Y, bounds, options)
	local origin = (parent :: any).AbsolutePosition :: Vector2
	popup.Position =
		UDim2.fromOffset(x - origin.X + popup.AnchorPoint.X * size.X, y - origin.Y + popup.AnchorPoint.Y * size.Y)
	return side :: Side
end

function ScreenPlacement.hitSize(width: number, height: number, minimum: number): (number, number)
	assert(finite(minimum) and minimum >= 0, "minimum must be finite and non-negative")
	return math.max(width, minimum), math.max(height, minimum)
end

function ScreenPlacement.breakpoint(width: number, steps: { Step }, current: string?, hysteresis: number?): string
	assert(#steps > 0, "give at least one step")
	local target = 1
	local currentIndex: number? = nil
	for index, step in steps do
		assert(index == 1 or step.minWidth > steps[index - 1].minWidth, "steps must ascend by minWidth")
		if width >= step.minWidth then
			target = index
		end
		if step.name == current then
			currentIndex = index
		end
	end
	local band = hysteresis or 0
	if currentIndex and target > currentIndex then
		local raised = currentIndex
		for index = currentIndex + 1, target do
			if width >= steps[index].minWidth + band then
				raised = index
			end
		end
		target = raised
	elseif currentIndex and target < currentIndex and width >= steps[currentIndex].minWidth - band then
		target = currentIndex
	end
	return steps[target].name
end

return ScreenPlacement
