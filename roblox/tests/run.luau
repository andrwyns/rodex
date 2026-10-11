--!nocheck
-- Lune test runner for pure-Luau specs that use the simulated DataModel.
--
--   lune run roblox/tests/run                       -- every spec under roblox/tests/unit
--   lune run roblox/tests/run -- --filter Purchase  -- names containing "Purchase"
--   lune run roblox/tests/run -- --json out.json --dir path/to/specs
--
-- Exit status: 0 when every selected test passes, 1 otherwise.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")

local Test = require("@harness/Test")

local here = debug.info(1, "s"):match("^(.*)[/\\]")

local function absolute(path: string): string
	if path:sub(1, 1) == "/" or path:match("^%a:[/\\]") then
		return path
	end
	return process.cwd .. path
end

local function relativeFrom(fromDir: string, target: string): string
	local fromParts, targetParts = {}, {}
	for part in fromDir:gmatch("[^/]+") do
		table.insert(fromParts, part)
	end
	for part in target:gmatch("[^/]+") do
		table.insert(targetParts, part)
	end
	local common = 0
	while common < #fromParts and common < #targetParts and fromParts[common + 1] == targetParts[common + 1] do
		common += 1
	end
	local pieces = {}
	for _ = common + 1, #fromParts do
		table.insert(pieces, "..")
	end
	for index = common + 1, #targetParts do
		table.insert(pieces, targetParts[index])
	end
	local joined = table.concat(pieces, "/")
	if joined:sub(1, 2) ~= ".." then
		joined = "./" .. joined
	end
	return joined
end

local function collect(dir: string, into: { string })
	for _, entry in fs.readDir(dir) do
		local full = dir .. "/" .. entry
		if fs.isDir(full) then
			collect(full, into)
		elseif entry:match("%.spec%.luau$") then
			table.insert(into, full)
		end
	end
	return into
end

local args = process.args
local filterText, jsonPath = nil, nil
local dirs = {}
local index = 1
while index <= #args do
	local arg = args[index]
	if arg == "--filter" then
		filterText = args[index + 1]
		index += 1
	elseif arg == "--json" then
		jsonPath = args[index + 1]
		index += 1
	elseif arg == "--dir" then
		table.insert(dirs, absolute(args[index + 1]))
		index += 1
	end
	index += 1
end
if #dirs == 0 then
	table.insert(dirs, here .. "/unit")
end

local specs = {}
for _, dir in dirs do
	collect((dir:gsub("/+$", "")), specs)
end
table.sort(specs)

local loadErrors = {}
for _, spec in specs do
	local modulePath = relativeFrom(here, (spec:gsub("%.luau$", "")))
	local ok, err = pcall(require, modulePath)
	if not ok then
		table.insert(loadErrors, { name = spec, status = "error", message = "spec failed to load: " .. tostring(err) })
	end
end

local results = Test.run({
	filter = if filterText
		then function(name)
			return name:find(filterText, 1, true) ~= nil
		end
		else nil,
	classify = function(message)
		if message:find("HARNESS_UNSUPPORTED", 1, true) then
			return "unsupported"
		end
		return nil
	end,
})
for _, item in loadErrors do
	table.insert(results, item)
end

local counts = { pass = 0, fail = 0, error = 0, unsupported = 0 }
for _, result in results do
	counts[result.status] = (counts[result.status] or 0) + 1
	local color = if result.status == "pass" then "green" elseif result.status == "unsupported" then "yellow" else "red"
	stdio.write(
		stdio.color(color) .. string.upper(result.status) .. stdio.color("reset") .. "  " .. result.name .. "\n"
	)
	if result.status ~= "pass" and result.message then
		stdio.write("      " .. result.message:gsub("\n", "\n      ") .. "\n")
	end
end
stdio.write(
	string.format(
		"\n%d passed, %d failed, %d errors, %d unsupported (%d specs)\n",
		counts.pass,
		counts.fail,
		counts.error,
		counts.unsupported,
		#specs
	)
)

if jsonPath then
	fs.writeFile(jsonPath, serde.encode("json", { results = results, counts = counts }, true))
end

process.exit(if counts.fail + counts.error == 0 and #results > 0 then 0 else 1)
