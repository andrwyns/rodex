--!strict
local GuiService = game:GetService("GuiService")

export type LayoutOptions = {
	width: number,
	count: number,
	minCellWidth: number,
	cellHeight: number?,
	aspect: number?,
	gap: number?,
	rowGap: number?,
	padding: number?,
	maxColumns: number?,
}

export type Grid = {
	count: number,
	columns: number,
	rows: number,
	cellWidth: number,
	cellHeight: number,
	gap: number,
	rowGap: number,
	padding: number,
	canvasHeight: number,
}

export type Direction = "Up" | "Down" | "Left" | "Right"

export type BindOptions = {
	count: number,
	minCellWidth: number,
	cellHeight: number?,
	aspect: number?,
	gap: number?,
	rowGap: number?,
	padding: number?,
	maxColumns: number?,
	overscan: number?,
	bindCell: (cell: GuiObject, index: number) -> (),
	unbindCell: ((cell: GuiObject, index: number) -> ())?,
}

export type Binding = {
	reload: (self: Binding, count: number?) -> (),
	refresh: (self: Binding) -> (),
	reveal: (self: Binding, index: number) -> GuiObject?,
	cellAt: (self: Binding, index: number) -> GuiObject?,
	indexOf: (self: Binding, cell: Instance?) -> number?,
	grid: (self: Binding) -> Grid,
	cellCount: (self: Binding) -> number,
	destroy: (self: Binding) -> (),
}

local VirtualGrid = {}

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function nonNegative(value: number, name: string): number
	assert(type(value) == "number" and finite(value) and value >= 0, name .. " must be a finite non-negative number")
	return value
end

function VirtualGrid.layout(options: LayoutOptions): Grid
	local width = nonNegative(options.width, "width")
	local count = nonNegative(options.count, "count")
	assert(count == math.floor(count), "count must be a whole number")
	local minCellWidth = nonNegative(options.minCellWidth, "minCellWidth")
	assert(minCellWidth > 0, "minCellWidth must be positive")
	local gap = nonNegative(options.gap or 0, "gap")
	local rowGap = nonNegative(options.rowGap or gap, "rowGap")
	local padding = nonNegative(options.padding or 0, "padding")
	local inner = math.max(0, width - padding * 2)
	local columns = math.max(1, math.floor((inner + gap) / (minCellWidth + gap)))
	if options.maxColumns then
		assert(options.maxColumns >= 1, "maxColumns must be at least 1")
		columns = math.min(columns, math.floor(options.maxColumns))
	end
	local cellWidth = math.max(0, (inner - gap * (columns - 1)) / columns)
	local cellHeight
	if options.cellHeight then
		cellHeight = nonNegative(options.cellHeight, "cellHeight")
	else
		local aspect = options.aspect
		assert(aspect and finite(aspect) and aspect > 0, "give cellHeight or a positive aspect")
		cellHeight = cellWidth / aspect
	end
	local rows = math.ceil(count / columns)
	return {
		count = count,
		columns = columns,
		rows = rows,
		cellWidth = cellWidth,
		cellHeight = cellHeight,
		gap = gap,
		rowGap = rowGap,
		padding = padding,
		canvasHeight = padding * 2 + rows * cellHeight + math.max(rows - 1, 0) * rowGap,
	}
end

function VirtualGrid.position(grid: Grid, index: number): (number, number)
	assert(index >= 1 and index <= grid.count and index == math.floor(index), "index out of range")
	local row = (index - 1) // grid.columns
	local column = (index - 1) % grid.columns
	return grid.padding + column * (grid.cellWidth + grid.gap), grid.padding + row * (grid.cellHeight + grid.rowGap)
end

function VirtualGrid.range(grid: Grid, scrollY: number, viewHeight: number, overscan: number?): (number, number)
	if grid.count == 0 or viewHeight <= 0 then
		return 1, 0
	end
	local stride = grid.cellHeight + grid.rowGap
	local top = scrollY - grid.padding
	local bottom = scrollY + viewHeight - grid.padding
	local firstRow, lastRow
	if stride <= 0 then
		firstRow, lastRow = 0, grid.rows - 1
	else
		firstRow = math.floor((top - grid.cellHeight) / stride) + 1
		lastRow = math.ceil(bottom / stride) - 1
	end
	local extra = math.max(0, math.floor(overscan or 0))
	firstRow = math.max(0, firstRow - extra)
	lastRow = math.min(grid.rows - 1, lastRow + extra)
	if lastRow < firstRow then
		return 1, 0
	end
	return firstRow * grid.columns + 1, math.min(grid.count, (lastRow + 1) * grid.columns)
end

function VirtualGrid.clampScroll(grid: Grid, scrollY: number, viewHeight: number): number
	return math.clamp(scrollY, 0, math.max(0, grid.canvasHeight - viewHeight))
end

function VirtualGrid.reveal(grid: Grid, index: number, scrollY: number, viewHeight: number): number
	local _, y = VirtualGrid.position(grid, index)
	local target = scrollY
	if y + grid.cellHeight > scrollY + viewHeight then
		target = y + grid.cellHeight - viewHeight
	end
	if y < target then
		target = y
	end
	return VirtualGrid.clampScroll(grid, target, viewHeight)
end

function VirtualGrid.step(grid: Grid, index: number, direction: Direction): number?
	assert(index >= 1 and index <= grid.count, "index out of range")
	local column = (index - 1) % grid.columns
	local row = (index - 1) // grid.columns
	if direction == "Left" then
		return if column > 0 then index - 1 else nil
	elseif direction == "Right" then
		return if column < grid.columns - 1 and index < grid.count then index + 1 else nil
	elseif direction == "Up" then
		return if row > 0 then index - grid.columns else nil
	elseif direction == "Down" then
		if index + grid.columns <= grid.count then
			return index + grid.columns
		end
		return if row < grid.rows - 1 then grid.count else nil
	end
	error("unknown direction " .. tostring(direction))
end

function VirtualGrid.bind(scroller: ScrollingFrame, template: GuiObject, options: BindOptions): Binding
	assert(not template:IsDescendantOf(scroller), "keep the cell template outside the scrolling frame")
	for _, child in scroller:GetChildren() do
		assert(
			not (child:IsA("UIGridLayout") or child:IsA("UIListLayout") or child:IsA("UIPadding")),
			"a virtual grid positions its own cells; remove " .. child.ClassName .. " from the scrolling frame"
		)
	end
	local overscan = math.max(0, math.floor(options.overscan or 1))
	local count = options.count
	local active: { [number]: GuiObject } = {}
	local spare: { GuiObject } = {}
	local owned: { [GuiObject]: boolean } = {}
	local current: Grid
	local destroyed = false
	local refreshing = false
	local again = false
	local connections: { RBXScriptConnection } = {}

	local function measure(): Grid
		return VirtualGrid.layout({
			width = scroller.AbsoluteWindowSize.X,
			count = count,
			minCellWidth = options.minCellWidth,
			cellHeight = options.cellHeight,
			aspect = options.aspect,
			gap = options.gap,
			rowGap = options.rowGap,
			padding = options.padding,
			maxColumns = options.maxColumns,
		})
	end

	local function release(index: number)
		local cell = active[index]
		active[index] = nil
		local unbind = options.unbindCell
		if unbind then
			unbind(cell, index)
		end
		cell.Visible = false
		table.insert(spare, cell)
	end

	local function update()
		current = measure()
		scroller.CanvasSize = UDim2.fromOffset(0, math.ceil(current.canvasHeight))
		local view = scroller.AbsoluteWindowSize.Y
		local position = scroller.CanvasPosition
		local scroll = VirtualGrid.clampScroll(current, position.Y, view)
		if scroll ~= position.Y then
			scroller.CanvasPosition = Vector2.new(position.X, scroll)
		end
		local first, last = VirtualGrid.range(current, scroll, view, overscan)
		local selected = GuiService.SelectedObject
		for index, cell in active do
			if index > count or ((index < first or index > last) and cell ~= selected) then
				release(index)
			end
		end
		for index = first, last do
			if not active[index] then
				local cell = table.remove(spare)
				if not cell then
					local clone = template:Clone() :: GuiObject
					owned[clone] = true
					cell = clone
				end
				assert(cell, "template could not be cloned")
				cell.Visible = true
				cell.Parent = scroller
				active[index] = cell
				options.bindCell(cell, index)
			end
		end
		for index, cell in active do
			local x, y = VirtualGrid.position(current, index)
			local left, top = math.round(x), math.round(y)
			cell.Position = UDim2.fromOffset(left, top)
			cell.Size =
				UDim2.fromOffset(math.round(x + current.cellWidth) - left, math.round(y + current.cellHeight) - top)
		end
	end

	local function refresh()
		if destroyed then
			return
		end
		if refreshing then
			again = true
			return
		end
		refreshing = true
		local passes = 0
		repeat
			again = false
			passes += 1
			local ok, problem = pcall(update :: any)
			if not ok then
				refreshing = false
				error(problem, 0)
			end
		until not again or passes >= 3
		refreshing = false
	end

	local binding = {} :: Binding

	function binding.reload(_self: Binding, newCount: number?)
		if destroyed then
			return
		end
		if newCount ~= nil then
			assert(newCount >= 0 and newCount == math.floor(newCount), "count must be a whole number")
			count = newCount
		end
		for index in active do
			release(index)
		end
		refresh()
	end

	function binding.refresh(_self: Binding)
		refresh()
	end

	function binding.reveal(_self: Binding, index: number): GuiObject?
		if destroyed or index < 1 or index > count then
			return nil
		end
		current = measure()
		local position = scroller.CanvasPosition
		local view = scroller.AbsoluteWindowSize.Y
		scroller.CanvasPosition = Vector2.new(position.X, VirtualGrid.reveal(current, index, position.Y, view))
		refresh()
		return active[index]
	end

	function binding.cellAt(_self: Binding, index: number): GuiObject?
		return active[index]
	end

	function binding.indexOf(_self: Binding, cell: Instance?): number?
		for index, candidate in active do
			if candidate == cell then
				return index
			end
		end
		return nil
	end

	function binding.grid(_self: Binding): Grid
		return current
	end

	function binding.cellCount(_self: Binding): number
		local total = 0
		for _ in owned do
			total += 1
		end
		return total
	end

	function binding.destroy(_self: Binding)
		if destroyed then
			return
		end
		destroyed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		local unbind = options.unbindCell
		for index, cell in active do
			active[index] = nil
			if unbind then
				unbind(cell, index)
			end
		end
		for cell in owned do
			cell:Destroy()
		end
		table.clear(owned)
		table.clear(spare)
	end

	connections = {
		scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(refresh),
		scroller:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(refresh),
		scroller.Destroying:Connect(function()
			binding:destroy()
		end),
	}
	refresh()
	return binding
end

return VirtualGrid
