--!strict
--[[
	Remotes: the single list of client-server endpoints.

	The server creates every remote at startup (`Remotes.create()`); clients
	wait for them (`Remotes.get(name)`). Keeping names in one module avoids
	string typos on either side. Nothing here is secret: clients can read
	every ModuleScript in ReplicatedStorage.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local Remotes = {}

Remotes.definitions = {
	EquipItem = "RemoteEvent",
	GetProfileSummary = "RemoteFunction",
} :: { [string]: string }

function Remotes.create(): Folder
	assert(RunService:IsServer(), "Remotes.create runs on the server")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME) :: Folder?
	if folder == nil then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		folder = created
	end
	assert(folder ~= nil, "Remotes folder")
	for name, className in Remotes.definitions do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new(className)
			remote.Name = name
			remote.Parent = folder
		end
	end
	return folder
end

function Remotes.get(name: string, timeout: number?): Instance
	assert(Remotes.definitions[name], "unknown remote " .. name)
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, timeout or 10)
	assert(folder, "Remotes folder missing")
	local remote = folder:WaitForChild(name, timeout or 10)
	assert(remote, "remote missing: " .. name)
	return remote
end

return Remotes
