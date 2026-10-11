--!nocheck
-- Approximate GUI layout for tests: absolute rectangles of GuiObjects at a
-- given viewport. Supports Size/Position/AnchorPoint, UIPadding,
-- UIListLayout, UIGridLayout, UISizeConstraint, UIAspectRatioConstraint,
-- UIScale and ScrollingFrame canvases. It does not render text, apply
-- AutomaticSize to non-canvas objects, or model every engine rule; treat
-- results as a check of declared layout intent, not a screenshot.

local Layout = {}

local TOP_INSET = 58

local function resolve(udim2, width, height, scale)
	return udim2.X.Scale * width + udim2.X.Offset * scale, udim2.Y.Scale * height + udim2.Y.Offset * scale
end

local function child(object, className)
	return object:FindFirstChildOfClass(className)
end

local function guiChildren(object)
	local list = {}
	for _, item in object:GetChildren() do
		if item:IsA("GuiObject") then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return a.Name < b.Name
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

-- Returns { [GuiObject] = { x, y, width, height, visible, scroller } }.
function Layout.compute(screenGui, viewport)
	local rects = {}
	local top = if screenGui.IgnoreGuiInset then 0 else TOP_INSET
	local screen = { x = 0, y = top, width = viewport.X, height = viewport.Y - top, visible = screenGui.Enabled }
	rects[screenGui] = screen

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
		local cursor = 0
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
				local horizontal = list.FillDirection.Name == "Horizontal"
				local gap = if horizontal
					then list.Padding.Scale * width + list.Padding.Offset * scale
					else list.Padding.Scale * height + list.Padding.Offset * scale
				if horizontal then
					px, py = x + cursor, y
					cursor += w + gap
				else
					px, py = x, y + cursor
					cursor += h + gap
				end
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
			local rect =
				{ x = px, y = py, width = w, height = h, visible = visible and item.Visible, scroller = scroller }
			rects[item] = rect
			if item:IsA("ScrollingFrame") then
				local canvasW, canvasH = resolve(item.CanvasSize, w, h, itemScale)
				local automatic = item.AutomaticCanvasSize and item.AutomaticCanvasSize.Name or "None"
				local canvas = {
					x = px,
					y = py,
					width = math.max(canvasW, if automatic ~= "None" then w else 0),
					height = math.max(canvasH, if automatic ~= "None" then h else 0),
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
