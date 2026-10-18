--!nocheck
-- Approximate GUI layout for tests: absolute rectangles of GuiObjects at a
-- given viewport. Supports Size/Position/AnchorPoint, UIPadding,
-- UIListLayout, UIGridLayout, UISizeConstraint, UIAspectRatioConstraint,
-- UIScale, ScrollingFrame canvases, list alignment and accumulated
-- Rotation. It does not render text, apply AutomaticSize to non-canvas
-- objects, or model every engine rule; treat results as a check of declared
-- layout intent, not a screenshot.

local Layout = {}

local TOP_INSET = 58

local function resolve(udim2, width, height, scale)
	return udim2.X.Scale * width + udim2.X.Offset * scale, udim2.Y.Scale * height + udim2.Y.Offset * scale
end

local function child(object, className)
	return object:FindFirstChildOfClass(className)
end

-- Layout order: LayoutOrder, then Name, then child order. The docs do not
-- define ties; captured Studio layouts with identical names and orders
-- follow child order.
local function guiChildren(object)
	local list = {}
	local position = {}
	for index, item in object:GetChildren() do
		if item:IsA("GuiObject") then
			table.insert(list, item)
			position[item] = index
		end
	end
	table.sort(list, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		if a.Name ~= b.Name then
			return a.Name < b.Name
		end
		return position[a] < position[b]
	end)
	return list
end

local function constrain(object, width, height)
	local sizeConstraint = child(object, "UISizeConstraint")
	if sizeConstraint then
		width = math.clamp(width, sizeConstraint.MinSize.X, sizeConstraint.MaxSize.X)
		height = math.clamp(height, sizeConstraint.MinSize.Y, sizeConstraint.MaxSize.Y)
	end
	local aspect = child(object, "UIAspectRatioConstraint")
	if aspect and aspect.AspectRatio > 0 then
		local ratio = aspect.AspectRatio
		local aspectType = aspect.AspectType and aspect.AspectType.Name or "FitWithinMaxSize"
		local dominant = aspect.DominantAxis and aspect.DominantAxis.Name or "Width"
		if aspectType == "ScaleWithParentSize" then
			if dominant == "Width" then
				height = width / ratio
			else
				width = height * ratio
			end
		elseif height > 0 and width / height > ratio then
			width = height * ratio
		else
			height = width / ratio
		end
	end
	return width, height
end

local ALIGN = { Left = 0, Top = 0, Center = 0.5, Right = 1, Bottom = 1 }

-- Alignment fraction of an enum property that may be unset in the harness.
local function align(value): number
	return if value then ALIGN[value.Name] or 0 else 0
end

-- Returns { [GuiObject] = { x, y, width, height, rotation, visible, scroller } }.
-- `options.topInset` overrides the core UI inset applied when
-- IgnoreGuiInset is false (Studio edit-mode captures have none).
function Layout.compute(screenGui, viewport, options)
	local rects = {}
	local inset = if options and options.topInset ~= nil then options.topInset else TOP_INSET
	local top = if screenGui.IgnoreGuiInset then 0 else inset
	local screen =
		{ x = 0, y = top, width = viewport.X, height = viewport.Y - top, rotation = 0, visible = screenGui.Enabled }
	rects[screenGui] = screen

	-- Positions for the children of a UIListLayout, including Wraps: a line
	-- breaks when the next item would overflow, and lines are separated by
	-- Padding resolved against the cross axis.
	-- `padArea` is the size list Padding resolves against (see the
	-- ScrollingFrame note below); it defaults to the content area.
	local function listPlacements(parent, list, x, y, width, height, scale, padArea)
		local horizontal = list.FillDirection.Name == "Horizontal"
		local mainLength = if horizontal then width else height
		local crossLength = if horizontal then height else width
		local padW = if padArea then padArea.width else width
		local padH = if padArea then padArea.height else height
		local gap = list.Padding.Scale * (if horizontal then padW else padH) + list.Padding.Offset * scale
		local lineGap = list.Padding.Scale * (if horizontal then padH else padW) + list.Padding.Offset * scale
		local wraps = list.Wraps == true
		local lines = { { items = {}, main = 0, cross = 0 } }
		for _, item in guiChildren(parent) do
			local itemScale = scale
			local uiScale = child(item, "UIScale")
			if uiScale then
				itemScale *= uiScale.Scale
			end
			local w, h = resolve(item.Size, width, height, itemScale)
			w, h = constrain(item, w, h)
			local main = if horizontal then w else h
			local line = lines[#lines]
			if item.Visible and wraps and #line.items > 0 and line.main + gap + main > mainLength + 0.01 then
				line = { items = {}, main = 0, cross = 0 }
				table.insert(lines, line)
			end
			if item.Visible then
				line.main += (if #line.items > 0 then gap else 0) + main
				line.cross = math.max(line.cross, if horizontal then h else w)
			end
			table.insert(line.items, { item = item, w = w, h = h, visible = item.Visible })
		end
		local placements = {}
		local mainAlign = if horizontal then align(list.HorizontalAlignment) else align(list.VerticalAlignment)
		local crossAlign = if horizontal then align(list.VerticalAlignment) else align(list.HorizontalAlignment)
		local crossTotal = 0
		for index, line in lines do
			crossTotal += line.cross + (if index > 1 then lineGap else 0)
		end
		local crossCursor = if #lines > 1 then (crossLength - crossTotal) * crossAlign else 0
		for _, line in lines do
			local cursor = (mainLength - line.main) * mainAlign
			local lineCross = if #lines > 1 then line.cross else crossLength
			for _, entry in line.items do
				local main = if horizontal then entry.w else entry.h
				local cross = if horizontal then entry.h else entry.w
				local offset = crossCursor + (lineCross - cross) * crossAlign
				if horizontal then
					placements[entry.item] = { x + cursor, y + offset }
				else
					placements[entry.item] = { x + offset, y + cursor }
				end
				if entry.visible then
					cursor += main + gap
				end
			end
			crossCursor += line.cross + lineGap
		end
		return placements
	end

	local function place(parent, area, scale, visible, scroller)
		local padding = child(parent, "UIPadding")
		local x, y, width, height = area.x, area.y, area.width, area.height
		if padding then
			local left = padding.PaddingLeft.Scale * width + padding.PaddingLeft.Offset * scale
			local right = padding.PaddingRight.Scale * width + padding.PaddingRight.Offset * scale
			local up = padding.PaddingTop.Scale * height + padding.PaddingTop.Offset * scale
			local down = padding.PaddingBottom.Scale * height + padding.PaddingBottom.Offset * scale
			x, y, width, height = x + left, y + up, width - left - right, height - up - down
		end
		local grid = child(parent, "UIGridLayout")
		local list = child(parent, "UIListLayout")
		local placements = if list and not grid
			then listPlacements(parent, list, x, y, width, height, scale, area.padding)
			else nil
		local index = 0
		for _, item in guiChildren(parent) do
			local itemScale = scale
			local uiScale = child(item, "UIScale")
			if uiScale then
				itemScale *= uiScale.Scale
			end
			local w, h, px, py
			if grid then
				local cellW, cellH = resolve(grid.CellSize, width, height, scale)
				local padX, padY = resolve(grid.CellPadding, width, height, scale)
				local columns = math.max(1, math.floor((width + padX) / math.max(cellW + padX, 1)))
				w, h = constrain(item, cellW, cellH)
				px = x + (index % columns) * (cellW + padX)
				py = y + math.floor(index / columns) * (cellH + padY)
			elseif list then
				w, h = resolve(item.Size, width, height, itemScale)
				w, h = constrain(item, w, h)
				-- Invisible items take no space in a list.
				px, py = placements[item][1], placements[item][2]
			else
				w, h = resolve(item.Size, width, height, itemScale)
				w, h = constrain(item, w, h)
				local ox, oy = resolve(item.Position, width, height, scale)
				px = x + ox - item.AnchorPoint.X * w
				py = y + oy - item.AnchorPoint.Y * h
			end
			if item.Visible then
				index += 1
			end
			local rect = {
				x = px,
				y = py,
				width = w,
				height = h,
				rotation = area.rotation + item.Rotation,
				visible = visible and item.Visible,
				scroller = scroller,
			}
			rects[item] = rect
			if item:IsA("ScrollingFrame") then
				local canvasW, canvasH = resolve(item.CanvasSize, w, h, itemScale)
				local automatic = item.AutomaticCanvasSize and item.AutomaticCanvasSize.Name or "None"
				-- Child sizes resolve against the canvas, which is never smaller
				-- than the window. List Padding resolves against the canvas too,
				-- except on an AutomaticCanvasSize axis, where it resolves against
				-- the window. Derived from captured Studio layouts (shop: fixed
				-- canvas; trade: automatic Y with wrapping); the captures cannot
				-- rule out that wrapped-line gaps always use the window instead.
				local autoX = automatic == "X" or automatic == "XY"
				local autoY = automatic == "Y" or automatic == "XY"
				local canvasWidth, canvasHeight = math.max(canvasW, w), math.max(canvasH, h)
				local canvas = {
					x = px,
					y = py,
					rotation = rect.rotation,
					width = canvasWidth,
					height = canvasHeight,
					padding = {
						width = if autoX then w else canvasWidth,
						height = if autoY then h else canvasHeight,
					},
				}
				place(item, canvas, itemScale, rect.visible, item)
				local contentBottom = py
				for _, descendant in item:GetChildren() do
					local childRect = rects[descendant]
					if childRect then
						contentBottom = math.max(contentBottom, childRect.y + childRect.height)
					end
				end
				rect.canvasHeight = canvas.height
				rect.contentHeight = contentBottom - py
				rect.canScrollToContent = (automatic == "Y" or automatic == "XY")
					or canvas.height + 0.5 >= rect.contentHeight
			else
				place(item, rect, itemScale, rect.visible, scroller)
			end
		end
	end

	place(screenGui, screen, 1, screen.visible, nil)
	return rects
end

function Layout.inside(inner, outer, tolerance: number?)
	local t = tolerance or 0.5
	return inner.x >= outer.x - t
		and inner.y >= outer.y - t
		and inner.x + inner.width <= outer.x + outer.width + t
		and inner.y + inner.height <= outer.y + outer.height + t
end

return Layout
