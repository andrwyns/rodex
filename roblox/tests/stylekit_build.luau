--!nocheck
-- Builds a StyleKit spec in the simulated DataModel, lays it out and writes
-- the result in capture format, so `uitool.py render/compare` can preview it
-- without Studio.
--
--   lune run roblox/tests/stylekit_build <spec.json> <out.json> [--viewport 1058x789] [--inset 0]
--
-- Spec file: { "tokens": {...}, "styles": {...}, "root": <node> }. The root
-- should be a ScreenGui; any other node is wrapped in one. `--inset` is the
-- core-UI top inset for ScreenGuis with IgnoreGuiInset = false (0 matches
-- Studio edit-mode captures; 58 matches play mode with the current top bar).
-- Layout is the harness approximation (roblox/tests/harness/Layout.luau).

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local World = require("@harness/World")
local Layout = require("@harness/Layout")

local args = process.args
local specPath, outPath = args[1], args[2]
if not specPath or not outPath then
	print("usage: lune run roblox/tests/stylekit_build <spec.json> <out.json> [--viewport WxH] [--inset N]")
	process.exit(2)
end
local width, height, inset = 1058, 789, 0
for index, value in args do
	if value == "--viewport" then
		local w, h = args[index + 1]:match("^(%d+)x(%d+)$")
		assert(w, "--viewport must look like 1058x789")
		width, height = tonumber(w), tonumber(h)
	elseif value == "--inset" then
		inset = tonumber(args[index + 1])
	end
end

local spec = serde.decode("json", fs.readFile(specPath))
assert(type(spec.root) == "table", "spec needs a root node")

local world = World.new({ project = "roblox" })
local StyleKit = world:require("ReplicatedStorage.Shared.StyleKit")
local root, warnings
world:call(function()
	local kit = StyleKit.new({ tokens = spec.tokens, styles = spec.styles })
	local node = spec.root
	if node.class ~= "ScreenGui" then
		node = { class = "ScreenGui", name = "Preview", IgnoreGuiInset = true, children = { node } }
	end
	root, warnings = kit:build(node)
end)

local rects = Layout.compute(root, roblox.Vector2.new(width, height), { topInset = inset })
local data
world:call(function()
	data = StyleKit.serialize(root, function(instance)
		if instance == root then
			return { x = 0, y = 0, width = width, height = height, rotation = 0 }
		end
		return rects[instance]
	end)
end)
data.viewport = { width, height }
data.warnings = warnings
fs.writeFile(outPath, serde.encode("json", data, true))
print(string.format("wrote %s: %d nodes, %d warnings", outPath, #data.nodes, #warnings))
for _, warning in warnings do
	print("  warning: " .. warning)
end
