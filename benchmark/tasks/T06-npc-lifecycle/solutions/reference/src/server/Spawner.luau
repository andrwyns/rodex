--!strict
-- Benchmark contract adapter over the reference NpcService.
local NpcService = require(script.Parent.NpcService)

local Spawner = {}
Spawner.__index = Spawner

function Spawner.new(options: { template: Model, folder: Instance, maxAlive: number?, despawnDelay: number? })
	local service = NpcService.new({
		template = options.template,
		parent = options.folder,
		maxNpcs = options.maxAlive,
		despawnDelay = options.despawnDelay,
	})
	return setmetatable({ _service = service, _byModel = setmetatable({}, { __mode = "k" }) :: any }, Spawner)
end

function Spawner.spawnAt(self: any, at: CFrame): Model?
	local npc = self._service:spawn(at)
	if npc == nil then
		return nil
	end
	self._byModel[npc.Model] = npc
	return npc.Model
end

function Spawner.moveTo(self: any, model: Model, position: Vector3): boolean
	local npc = self._byModel[model]
	return npc ~= nil and npc:walkTo(position)
end

function Spawner.count(self: any): number
	return self._service:count()
end

function Spawner.destroyAll(self: any)
	self._service:destroyAll()
end

return Spawner
