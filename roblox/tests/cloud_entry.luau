--!nocheck

local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local folder = ServerStorage:WaitForChild("RodexTests", 30)
assert(folder, "ServerStorage.RodexTests is missing; use the exported engine test place")
local Test = require(folder.Test)
for _, child in folder:GetChildren() do
	if child:IsA("ModuleScript") and child.Name:match("%.spec$") then
		require(child)
	end
end

local results = Test.run()
local passed = 0
for _, result in results do
	if result.status == "pass" then
		passed += 1
	end
	print(
		string.format(
			"%s  %s%s",
			string.upper(result.status),
			result.name,
			result.message and ("\n    " .. result.message) or ""
		)
	)
end
print(string.format("%d/%d engine tests passed", passed, #results))
return HttpService:JSONEncode({ results = results, passed = passed, total = #results })
