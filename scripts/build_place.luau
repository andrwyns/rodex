--!nocheck
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local mount = require("../roblox/tests/harness/MountProject")

local root, output, option = table.unpack(process.args)
assert(
	root and output and (option == nil or option == "--tests"),
	"Usage: build_place <project> <output.rbxl> [--tests]"
)
local game = roblox.Instance.new("DataModel")
mount(game, root, roblox.Instance.new, function(item, source)
	item.Source = source
end, option == "--tests")
fs.writeFile(output, roblox.serializePlace(game))
