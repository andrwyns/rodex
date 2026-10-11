-- A typical first attempt: straight-line MoveTo, no cap, no cleanup.
local Spawner = {}
Spawner.__index = Spawner

function Spawner.new(options)
	return setmetatable({ options = options, npcs = {} }, Spawner)
end

function Spawner:spawnAt(cframe)
	local npc = self.options.template:Clone()
	npc:PivotTo(cframe)
	npc.Parent = self.options.folder
	table.insert(self.npcs, npc)
	return npc
end

function Spawner:moveTo(npc, position)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	humanoid:MoveTo(position)
	return humanoid.MoveToFinished:Wait()
end

function Spawner:count()
	return #self.npcs
end

function Spawner:destroyAll()
	for _, npc in self.npcs do
		npc:Destroy()
	end
	self.npcs = {}
end

return Spawner
