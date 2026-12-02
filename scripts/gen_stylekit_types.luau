--!nocheck




local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local OUTPUT = "roblox/src/shared/StyleKitTypes.luau"
local LEAVES = {
	"Folder",
	"ScreenGui",
	"SurfaceGui",
	"BillboardGui",
	"Frame",
	"TextLabel",
	"TextButton",
	"TextBox",
	"ImageLabel",
	"ImageButton",
	"ScrollingFrame",
	"CanvasGroup",
	"ViewportFrame",
	"UIStroke",
	"UIGradient",
	"UICorner",
	"UIPadding",
	"UIScale",
	"UIAspectRatioConstraint",
	"UISizeConstraint",
	"UITextSizeConstraint",
	"UIListLayout",
	"UIGridLayout",
	"UIPageLayout",
	"UIFlexItem",
	"UIShadow",
}

local database = roblox.getReflectionDatabase()
local classes, order = {}, {}

local function visit(name: string)
	if classes[name] or name == "<<<ROOT>>>" then
		return
	end
	local class = database:GetClass(name)
	assert(class, "class missing from reflection database: " .. name)
	local properties = {}
	for propertyName, property in class.Properties do
		local tags = property.Tags or {}
		local skip = property.Scriptability ~= "ReadWrite"
			or table.find(tags, "Deprecated")
			or table.find(tags, "Hidden")
			or table.find(tags, "NotScriptable")
			or table.find(tags, "ReadOnly")
		if not skip then
			properties[propertyName] = tostring(property.Datatype)
		end
	end
	classes[name] = { superclass = class.Superclass, properties = properties }
	if class.Superclass then
		visit(class.Superclass)
	end
	table.insert(order, name)
end

for _, leaf in LEAVES do
	visit(leaf)
end
table.sort(order)

local lines = {
	"--!strict",
	"",
	"return {",
	string.format("\tversion = %q,", database.Version),
	"\tsuperclass = {",
}
for _, name in order do
	local superclass = classes[name].superclass
	if superclass and superclass ~= "<<<ROOT>>>" then
		table.insert(lines, string.format("\t\t%s = %q,", name, superclass))
	end
end
table.insert(lines, "\t},")
table.insert(lines, "\tproperties = {")
for _, name in order do
	local names = {}
	for propertyName in classes[name].properties do
		table.insert(names, propertyName)
	end
	table.sort(names)
	if #names > 0 then
		table.insert(lines, string.format("\t\t%s = {", name))
		for _, propertyName in names do
			table.insert(lines, string.format("\t\t\t%s = %q,", propertyName, classes[name].properties[propertyName]))
		end
		table.insert(lines, "\t\t},")
	end
end
table.insert(lines, "\t},")
table.insert(lines, "}")
local text = table.concat(lines, "\n") .. "\n"

if table.find(process.args, "--check") then
	local current = if fs.isFile(OUTPUT) then fs.readFile(OUTPUT) else ""
	if current ~= text then
		print(OUTPUT .. " is out of date; run `lune run scripts/gen_stylekit_types`")
		process.exit(1)
	end
	print(OUTPUT .. " is current")
else
	fs.writeFile(OUTPUT, text)
	print("wrote " .. OUTPUT .. " (" .. #order .. " classes)")
end
