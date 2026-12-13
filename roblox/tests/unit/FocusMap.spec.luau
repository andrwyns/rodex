--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector2 = roblox.Vector2

local function load()
	local world = World.new({ project = "roblox", isClient = true })
	return world, world:require("ReplicatedStorage.Shared.FocusMap")
end

local function grid(count, columns)
	local entries = {}
	for index = 1, count do
		local column = (index - 1) % columns
		local row = (index - 1) // columns
		table.insert(entries, { id = "i" .. index, x = column * 110, y = row * 110, width = 100, height = 100 })
	end
	return entries
end

describe("FocusMap", function()
	it("links each grid cell to its row and column neighbours and stops at edges", function()
		local _, FocusMap = load()
		local links = FocusMap.neighbors(grid(7, 3))
		expect(links.i1.right).toBe("i2")
		expect(links.i1.down).toBe("i4")
		expect(links.i1.left).toBeNil()
		expect(links.i1.up).toBeNil()
		expect(links.i5.up).toBe("i2")
		expect(links.i5.left).toBe("i4")
		expect(links.i5.right).toBe("i6")
		expect(links.i5.down).toBeNil()
		expect(links.i3.right).toBeNil()
		expect(links.i6.down).toBeNil()
		expect(links.i4.down).toBe("i7")
		expect(links.i7.up).toBe("i4")
		expect(links.i7.right).toBeNil()
	end)

	it("prefers the aligned control over a nearer diagonal one", function()
		local _, FocusMap = load()
		local entries = {
			{ id = "tab", x = 0, y = 0, width = 100, height = 40 },
			{ id = "diagonal", x = 120, y = 60, width = 100, height = 40 },
			{ id = "aligned", x = 300, y = 0, width = 100, height = 40 },
			{ id = "close", x = 340, y = 70, width = 44, height = 44 },
			{ id = "wide", x = 0, y = 200, width = 400, height = 60 },
		}
		local links = FocusMap.neighbors(entries)
		expect(links.tab.right).toBe("aligned")
		expect(links.tab.down).toBe("wide")
		expect(links.aligned.down).toBe("close")
		expect(links.close.down).toBe("wide")
		expect(links.wide.up).toBe("close")
		expect(links.diagonal.left).toBeNil()
		expect(links.close.left).toBe("diagonal")
		local row = FocusMap.neighbors({
			{ id = "from", x = 0, y = 0, width = 100, height = 40 },
			{ id = "far", x = 400, y = 0, width = 100, height = 40 },
			{ id = "offset", x = 120, y = 50, width = 100, height = 40 },
		})
		expect(row.from.right).toBe("far")
		expect(row.offset.left).toBe("from")
	end)

	it("wraps rows and columns only when asked and finds a fallback after removal", function()
		local _, FocusMap = load()
		local links = FocusMap.neighbors(grid(6, 3), { wrap = true })
		expect(links.i3.right).toBe("i1")
		expect(links.i1.left).toBe("i3")
		expect(links.i4.up).toBe("i1")
		expect(links.i2.up).toBe("i5")
		expect(links.i5.down).toBe("i2")
		local single = FocusMap.neighbors({ { id = "only", x = 0, y = 0, width = 10, height = 10 } }, { wrap = true })
		expect(single.only.right).toBeNil()
		local remaining = grid(6, 3)
		table.remove(remaining, 5)
		expect(FocusMap.closest(remaining, 150, 160)).toBe("i4")
		expect(FocusMap.closest(remaining, 250, 150)).toBe("i6")
		expect(FocusMap.closest({}, 0, 0)).toBeNil()
		expect(pcall(FocusMap.neighbors, {
			{ id = "a", x = 0, y = 0, width = 1, height = 1 },
			{
				id = "a",
				x = 5,
				y = 0,
				width = 1,
				height = 1,
			},
		})).toBe(false)
	end)

	it("writes NextSelection properties for visible selectable controls only", function()
		local world, FocusMap = load()
		local gui = world.instances.new("ScreenGui")
		local buttons = {}
		for index = 1, 4 do
			local button = world.instances.new("TextButton", gui)
			button.Name = "B" .. index
			button.Selectable = true
			button.Visible = true
			button.AbsolutePosition = Vector2.new(((index - 1) % 2) * 120, ((index - 1) // 2) * 60)
			button.AbsoluteSize = Vector2.new(100, 50)
			buttons[index] = button
		end
		local label = world.instances.new("TextLabel", gui)
		label.Selectable = false
		label.AbsolutePosition = Vector2.new(60, 0)
		label.AbsoluteSize = Vector2.new(10, 10)
		buttons[4].Visible = false
		buttons[2].NextSelectionDown = buttons[4]
		local included = FocusMap.apply({ buttons[1], buttons[2], label, buttons[3], buttons[4] })
		expect(#included).toBe(3)
		expect(buttons[1].NextSelectionRight).toBe(buttons[2])
		expect(buttons[1].NextSelectionDown).toBe(buttons[3])
		expect(buttons[2].NextSelectionLeft).toBe(buttons[1])
		expect(buttons[2].NextSelectionDown).toBeNil()
		expect(buttons[3].NextSelectionUp).toBe(buttons[1])
		expect(buttons[3].NextSelectionRight).toBeNil()
		expect(buttons[1].NextSelectionUp).toBeNil()
	end)
end)
