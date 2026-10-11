--!nocheck
-- Inspects a place file built by Rojo and checks script placement rules.
--   rojo build roblox -o build/place.rbxl && lune run roblox/tests/check_place build/place.rbxl [--require-script]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = process.args[1] or "build/place.rbxl"
local requireScript = table.find(process.args, "--require-script") ~= nil
local game = roblox.deserializePlace(fs.readFile(path))

local failures = {}
local function fail(message)
	table.insert(failures, message)
end

local SERVER_ONLY_APIS =
	{ "DataStoreService", "MarketplaceService.ProcessReceipt", "ProcessReceipt", "MessagingService" }

local counts = { Script = 0, LocalScript = 0, ModuleScript = 0 }
for _, item in game:GetDescendants() do
	local className = item.ClassName
	if counts[className] then
		counts[className] += 1
		local fullName = item:GetFullName()
		local service = fullName:match("^([^%.]+)")
		if className == "Script" and service ~= "ServerScriptService" and service ~= "Workspace" then
			fail(fullName .. ": server Script outside ServerScriptService")
		end
		if
			className == "LocalScript"
			and service ~= "StarterPlayer"
			and service ~= "StarterGui"
			and service ~= "ReplicatedFirst"
		then
			fail(fullName .. ": LocalScript outside a client container")
		end
		if
			service == "ReplicatedStorage"
			or service == "ReplicatedFirst"
			or service == "StarterPlayer"
			or service == "StarterGui"
		then
			for _, api in SERVER_ONLY_APIS do
				if item.Source:find(api, 1, true) then
					fail(fullName .. ": replicated code mentions server-only API " .. api)
				end
			end
		end
	end
end

if requireScript and counts.Script == 0 then
	fail("no server Script found")
end

print(
	string.format(
		"Scripts: %d, LocalScripts: %d, ModuleScripts: %d",
		counts.Script,
		counts.LocalScript,
		counts.ModuleScript
	)
)
for _, message in failures do
	print("FAIL  " .. message)
end
process.exit(if #failures == 0 then 0 else 1)
