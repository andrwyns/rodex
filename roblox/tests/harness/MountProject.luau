--!nocheck
local fs = require("@lune/fs")

local suffixes = {
	{ ".server.luau", "Script" },
	{ ".server.lua", "Script" },
	{ ".client.luau", "LocalScript" },
	{ ".client.lua", "LocalScript" },
	{ ".luau", "ModuleScript" },
	{ ".lua", "ModuleScript" },
}

return function(game, root, newInstance, setSource, includeTests)
	local function create(class, name, parent)
		assert(not parent:FindFirstChild(name), "Duplicate project object: " .. name)
		local item = newInstance(class)
		item.Name = name
		item.Parent = parent
		return item
	end

	local function mount(path, name, parent)
		local entries = fs.readDir(path)
		table.sort(entries)
		local container, init
		for _, suffix in suffixes do
			local file = "init" .. suffix[1]
			if fs.isFile(path .. "/" .. file) then
				assert(not init, "Multiple init scripts in " .. path)
				init = file
				container = create(suffix[2], name, parent)
				setSource(container, fs.readFile(path .. "/" .. file), path .. "/" .. file)
			end
		end
		container = container or create("Folder", name, parent)
		for _, file in entries do
			if file ~= init and file:sub(1, 1) ~= "." then
				local full = path .. "/" .. file
				if fs.isDir(full) then
					mount(full, file, container)
				else
					for _, suffix in suffixes do
						if file:sub(-#suffix[1]) == suffix[1] then
							local item = create(suffix[2], file:sub(1, -#suffix[1] - 1), container)
							setSource(item, fs.readFile(full), full)
							break
						end
					end
				end
			end
		end
		return container
	end

	local starter = game:GetService("StarterPlayer")
	local scripts = starter:FindFirstChild("StarterPlayerScripts")
		or create("StarterPlayerScripts", "StarterPlayerScripts", starter)
	mount(root .. "/src/server", "Server", game:GetService("ServerScriptService"))
	mount(root .. "/src/shared", "Shared", game:GetService("ReplicatedStorage"))
	mount(root .. "/src/client", "Client", scripts)
	if includeTests then
		local tests = mount(root .. "/tests/engine", "RodexTests", game:GetService("ServerStorage"))
		local path = root .. "/tests/harness/Test.luau"
		setSource(create("ModuleScript", "Test", tests), fs.readFile(path), path)
	end
end
