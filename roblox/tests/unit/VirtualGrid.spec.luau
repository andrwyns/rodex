--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector2 = roblox.Vector2

local function load()
	local world = World.new({ project = "roblox", isClient = true })
	return world, world:require("ReplicatedStorage.Shared.VirtualGrid")
end

local function mount(world, VirtualGrid, count, extra)
	local gui = world.instances.new("ScreenGui")
	local scroller = world.instances.new("ScrollingFrame", gui)
	scroller.AbsoluteWindowSize = Vector2.new(330, 250)
	scroller.CanvasPosition = Vector2.new(0, 0)
	local template = world.instances.new("Frame", gui)
	template.Name = "ItemTemplate"
	template.Visible = false
	world.instances.new("TextLabel", template).Name = "Label"
	local bound, unbound = {}, {}
	local options = {
		count = count,
		minCellWidth = 100,
		cellHeight = 100,
		gap = 10,
		overscan = 1,
		bindCell = function(cell, index)
			bound[cell] = index
			cell.Label.Text = "Item " .. index
		end,
		unbindCell = function(cell, index)
			table.insert(unbound, index)
			expect(bound[cell]).toBe(index)
			bound[cell] = nil
		end,
	}
	for key, value in extra or {} do
		options[key] = value
	end
	local binding = VirtualGrid.bind(scroller, template, options)
	return binding, scroller, template, bound, unbound
end

local function visibleCells(scroller)
	local cells = {}
	for _, child in scroller:GetChildren() do
		if child.Visible then
			table.insert(cells, child)
		end
	end
	return cells
end

describe("VirtualGrid", function()
	it("fits columns to the usable width and sizes the whole canvas", function()
		local _, VirtualGrid = load()
		local grid = VirtualGrid.layout({ width = 330, count = 1000, minCellWidth = 100, cellHeight = 120, gap = 10 })
		expect(grid.columns).toBe(3)
		expect(grid.cellWidth).toBeCloseTo(103.333, 2)
		expect(grid.rows).toBe(334)
		expect(grid.canvasHeight).toBe(334 * 120 + 333 * 10)
		local padded =
			VirtualGrid.layout({ width = 330, count = 7, minCellWidth = 100, aspect = 2, gap = 10, padding = 6 })
		expect(padded.columns).toBe(2)
		expect(padded.cellWidth).toBe(154)
		expect(padded.cellHeight).toBe(77)
		expect(padded.canvasHeight).toBe(12 + 4 * 77 + 3 * 10)
		local narrow = VirtualGrid.layout({ width = 40, count = 3, minCellWidth = 100, cellHeight = 50 })
		expect(narrow.columns).toBe(1)
		expect(narrow.cellWidth).toBe(40)
		local capped =
			VirtualGrid.layout({ width = 2000, count = 3, minCellWidth = 100, cellHeight = 50, maxColumns = 4 })
		expect(capped.columns).toBe(4)
		expect(capped.cellWidth).toBe(500)
		local empty = VirtualGrid.layout({ width = 330, count = 0, minCellWidth = 100, cellHeight = 50, gap = 10 })
		expect(empty.rows).toBe(0)
		expect(empty.canvasHeight).toBe(0)
		expect(pcall(VirtualGrid.layout, { width = 330, count = 2, minCellWidth = 100 })).toBe(false)
		expect(pcall(VirtualGrid.layout, { width = 330, count = 1.5, minCellWidth = 100, cellHeight = 1 })).toBe(false)
		expect(pcall(VirtualGrid.layout, { width = 0 / 0, count = 1, minCellWidth = 100, cellHeight = 1 })).toBe(false)
	end)

	it("returns only the rows that intersect the viewport plus overscan", function()
		local _, VirtualGrid = load()
		local grid = VirtualGrid.layout({ width = 330, count = 1000, minCellWidth = 100, cellHeight = 100, gap = 10 })
		local first, last = VirtualGrid.range(grid, 0, 250)
		expect(first).toBe(1)
		expect(last).toBe(9)
		first, last = VirtualGrid.range(grid, 105, 100)
		expect(first).toBe(4)
		expect(last).toBe(6)
		first, last = VirtualGrid.range(grid, 100, 10)
		expect(first).toBe(1)
		expect(last).toBe(0)
		first, last = VirtualGrid.range(grid, 99, 12)
		expect(first).toBe(1)
		expect(last).toBe(6)
		first, last = VirtualGrid.range(grid, 1100, 250, 1)
		expect(first).toBe(28)
		expect(last).toBe(42)
		first, last = VirtualGrid.range(grid, grid.canvasHeight - 250, 250, 2)
		expect(last).toBe(1000)
		expect(first).toBe(988)
		local x, y = VirtualGrid.position(grid, 5)
		expect(x).toBeCloseTo(113.333, 2)
		expect(y).toBe(110)
		local partial = VirtualGrid.layout({ width = 330, count = 7, minCellWidth = 100, cellHeight = 100, gap = 10 })
		first, last = VirtualGrid.range(partial, 0, 1000)
		expect(first).toBe(1)
		expect(last).toBe(7)
		local empty = VirtualGrid.layout({ width = 330, count = 0, minCellWidth = 100, cellHeight = 100 })
		first, last = VirtualGrid.range(empty, 0, 1000)
		expect(last < first).toBe(true)
	end)

	it("scrolls the least distance to reveal an item and steps across rows", function()
		local _, VirtualGrid = load()
		local grid = VirtualGrid.layout({ width = 330, count = 10, minCellWidth = 100, cellHeight = 100, gap = 10 })
		expect(VirtualGrid.reveal(grid, 2, 0, 250)).toBe(0)
		expect(VirtualGrid.reveal(grid, 7, 0, 250)).toBe(320 - 250)
		expect(VirtualGrid.reveal(grid, 1, 200, 250)).toBe(0)
		expect(VirtualGrid.reveal(grid, 4, 200, 250)).toBe(110)
		expect(VirtualGrid.reveal(grid, 10, 0, 250)).toBe(grid.canvasHeight - 250)
		expect(VirtualGrid.reveal(grid, 4, 0, 50)).toBe(110)
		expect(VirtualGrid.clampScroll(grid, -20, 250)).toBe(0)
		expect(VirtualGrid.clampScroll(grid, 9999, 250)).toBe(grid.canvasHeight - 250)
		expect(VirtualGrid.clampScroll(grid, 50, 9999)).toBe(0)
		expect(VirtualGrid.step(grid, 1, "Left")).toBeNil()
		expect(VirtualGrid.step(grid, 1, "Right")).toBe(2)
		expect(VirtualGrid.step(grid, 3, "Right")).toBeNil()
		expect(VirtualGrid.step(grid, 4, "Left")).toBeNil()
		expect(VirtualGrid.step(grid, 6, "Left")).toBe(5)
		expect(VirtualGrid.step(grid, 2, "Up")).toBeNil()
		expect(VirtualGrid.step(grid, 5, "Up")).toBe(2)
		expect(VirtualGrid.step(grid, 5, "Down")).toBe(8)
		expect(VirtualGrid.step(grid, 9, "Down")).toBe(10)
		expect(VirtualGrid.step(grid, 10, "Down")).toBeNil()
		expect(VirtualGrid.step(grid, 10, "Right")).toBeNil()
		expect(pcall(VirtualGrid.step, grid, 11, "Up")).toBe(false)
	end)

	it("binds a bounded pool of template clones at their logical positions", function()
		local world, VirtualGrid = load()
		local binding, scroller, template, bound = mount(world, VirtualGrid, 1000)
		local grid = binding:grid()
		expect(scroller.CanvasSize.Y.Offset).toBe(grid.canvasHeight)
		expect(scroller.CanvasSize.Y.Scale).toBe(0)
		local cells = visibleCells(scroller)
		expect(#cells).toBe(12)
		expect(template.Parent ~= scroller).toBe(true)
		local fifth = binding:cellAt(5)
		expect(fifth.Label.Text).toBe("Item 5")
		expect(fifth.Position.X.Offset).toBe(113)
		expect(fifth.Position.Y.Offset).toBe(110)
		expect(fifth.Size.X.Offset).toBe(104)
		expect(binding:cellAt(6).Position.X.Offset).toBe(227)
		expect(binding:cellAt(6).Size.X.Offset).toBe(103)
		expect(binding:indexOf(fifth)).toBe(5)
		for step = 1, 200 do
			scroller.CanvasPosition = Vector2.new(0, step * 173)
		end
		expect(binding:cellCount() <= 18).toBe(true)
		local first, last = VirtualGrid.range(binding:grid(), scroller.CanvasPosition.Y, 250, 1)
		local seen = {}
		for _, cell in visibleCells(scroller) do
			local index = bound[cell]
			expect(index >= first and index <= last).toBe(true)
			expect(seen[index]).toBeNil()
			seen[index] = true
			expect(cell.Label.Text).toBe("Item " .. index)
			local x, y = VirtualGrid.position(binding:grid(), index)
			expect(cell.Position.Y.Offset).toBe(y)
			expect(cell.Position.X.Offset).toBe(math.round(x))
		end
		expect(#visibleCells(scroller)).toBe(last - first + 1)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("reflows on resize, reloads after filtering and reveals a target for focus", function()
		local world, VirtualGrid = load()
		local binding, scroller, _, bound, unbound = mount(world, VirtualGrid, 50)
		scroller.AbsoluteWindowSize = Vector2.new(560, 250)
		expect(binding:grid().columns).toBe(5)
		expect(binding:cellAt(10).Position.Y.Offset).toBe(110)
		local cell = binding:reveal(40)
		expect(cell).never.toBeNil()
		expect(bound[cell]).toBe(40)
		local _, y = VirtualGrid.position(binding:grid(), 40)
		expect(scroller.CanvasPosition.Y <= y).toBe(true)
		expect(scroller.CanvasPosition.Y + 250 >= y + 100).toBe(true)
		table.clear(unbound)
		binding:reload(3)
		expect(#unbound > 0).toBe(true)
		expect(scroller.CanvasSize.Y.Offset).toBe(100)
		expect(scroller.CanvasPosition.Y).toBe(0)
		local shown = visibleCells(scroller)
		expect(#shown).toBe(3)
		for _, item in shown do
			expect(bound[item] <= 3).toBe(true)
		end
		expect(binding:reveal(4)).toBeNil()
		binding:reload(0)
		expect(#visibleCells(scroller)).toBe(0)
		expect(scroller.CanvasSize.Y.Offset).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("keeps the controller-selected cell bound to its item while scrolled away", function()
		local world, VirtualGrid = load()
		local gui = world.game:GetService("GuiService")
		local binding, scroller, _, bound = mount(world, VirtualGrid, 300)
		local selected = binding:cellAt(2)
		gui.SelectedObject = selected
		scroller.CanvasPosition = Vector2.new(0, 3000)
		expect(bound[selected]).toBe(2)
		expect(selected.Visible).toBe(true)
		expect(binding:cellAt(2)).toBe(selected)
		gui.SelectedObject = nil
		scroller.CanvasPosition = Vector2.new(0, 3300)
		expect(binding:cellAt(2)).toBeNil()
		expect(#world:uncaughtErrors()).toBe(0)
	end)

	it("rejects layouts in the frame and a template inside it, and cleans up", function()
		local world, VirtualGrid = load()
		local gui = world.instances.new("ScreenGui")
		local scroller = world.instances.new("ScrollingFrame", gui)
		local inside = world.instances.new("Frame", scroller)
		local options = { count = 1, minCellWidth = 10, cellHeight = 10, bindCell = function() end }
		expect(pcall(VirtualGrid.bind, scroller, inside, options)).toBe(false)
		inside.Parent = gui
		world.instances.new("UIGridLayout", scroller)
		expect(pcall(VirtualGrid.bind, scroller, inside, options)).toBe(false)

		local binding, other, template, bound, unbound = mount(world, VirtualGrid, 100)
		local position = other:GetPropertyChangedSignal("CanvasPosition")
		local count = binding:cellCount()
		expect(count > 0).toBe(true)
		binding:destroy()
		binding:destroy()
		expect(#unbound).toBe(count)
		expect(next(bound)).toBeNil()
		expect(#other:GetChildren()).toBe(0)
		expect(position:connectionCount()).toBe(0)
		expect(template.Parent).never.toBeNil()
		binding:reload(5)
		binding:refresh()
		expect(#other:GetChildren()).toBe(0)

		local again, frame = mount(world, VirtualGrid, 100)
		local signal = frame:GetPropertyChangedSignal("AbsoluteWindowSize")
		frame:Destroy()
		expect(signal:connectionCount()).toBe(0)
		expect(again:cellCount()).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
