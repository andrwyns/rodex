--!strict

export type Options = {
	template: Instance?,
	create: (() -> Instance)?,
	capacity: number,
	prewarm: number?,
	container: Instance?,
	parkAt: CFrame?,
	reset: ((Instance) -> ())?,
}

export type Stats = { idle: number, active: number, capacity: number }

type State = "idle" | "active"

local ObjectPool = {}
ObjectPool.__index = ObjectPool

export type ObjectPool = typeof(setmetatable(
	{} :: {
		_create: () -> Instance,
		_capacity: number,
		_container: Instance,
		_ownsContainer: boolean,
		_parkAt: CFrame?,
		_reset: ((Instance) -> ())?,
		_idle: { Instance },
		_state: { [Instance]: State },
		_leases: { [Instance]: number },
		_gone: { [Instance]: boolean },
		_nextLease: number,
		_total: number,
		_destroyed: boolean,
	},
	ObjectPool
))

function ObjectPool.new(options: Options): ObjectPool
	assert(options.capacity >= 1 and options.capacity % 1 == 0, "capacity must be a positive integer")
	assert((options.template == nil) ~= (options.create == nil), "pass exactly one of template or create")
	local template = options.template
	local create: () -> Instance = options.create or function()
		return (template :: Instance):Clone()
	end
	local container = options.container
	local ownsContainer = container == nil
	if container == nil then
		local folder = Instance.new("Folder")
		folder.Name = "ObjectPool"
		container = folder
	end
	local self = setmetatable({
		_create = create,
		_capacity = options.capacity,
		_container = container :: Instance,
		_ownsContainer = ownsContainer,
		_parkAt = options.parkAt,
		_reset = options.reset,
		_idle = table.create(options.capacity),
		_state = {},
		_leases = {},
		_gone = setmetatable({}, { __mode = "k" }) :: any,
		_nextLease = 0,
		_total = 0,
		_destroyed = false,
	}, ObjectPool)
	if options.prewarm then
		self:prewarm(options.prewarm)
	end
	return self
end

local function park(self: ObjectPool, item: Instance)
	local target = self._parkAt
	if target ~= nil then
		if item:IsA("BasePart") then
			item.CFrame = target
		elseif item:IsA("Model") then
			item:PivotTo(target)
		end
	end
	if item.Parent ~= self._container then
		item.Parent = self._container
	end
end

local function forget(self: ObjectPool, item: Instance)
	if self._state[item] ~= nil then
		self._state[item] = nil
		self._leases[item] = nil
		self._gone[item] = true
		self._total -= 1
	end
end

local function make(self: ObjectPool): Instance
	local item = self._create()
	assert(typeof(item) == "Instance", "ObjectPool create must return an Instance")
	self._total += 1
	item.Destroying:Connect(function()
		if self._state[item] == "idle" then
			local index = table.find(self._idle, item)
			if index then
				table.remove(self._idle, index)
			end
		end
		forget(self, item)
	end)
	return item
end

local function activate(self: ObjectPool, item: Instance): (Instance, number)
	self._nextLease += 1
	self._state[item] = "active"
	self._leases[item] = self._nextLease
	return item, self._nextLease
end

function ObjectPool.prewarm(self: ObjectPool, count: number): number
	local made = 0
	while made < count and self._total < self._capacity and not self._destroyed do
		local item = make(self)
		park(self, item)
		self._state[item] = "idle"
		table.insert(self._idle, item)
		made += 1
	end
	return made
end

function ObjectPool.acquire(self: ObjectPool): (Instance?, number?)
	if self._destroyed then
		return nil, nil
	end
	local idle = self._idle
	while #idle > 0 do
		local item = table.remove(idle) :: Instance
		if item.Parent == self._container then
			return activate(self, item)
		end
		forget(self, item)
	end
	if self._total >= self._capacity then
		return nil, nil
	end
	return activate(self, make(self))
end

function ObjectPool.release(self: ObjectPool, item: Instance, lease: number?): boolean
	local state = self._state[item]
	if state == nil then
		if self._gone[item] then
			return false
		end
		error("ObjectPool:release received an instance this pool does not own", 2)
	end
	if state == "idle" or (lease ~= nil and lease ~= self._leases[item]) then
		return false
	end
	self._leases[item] = nil
	if self._destroyed then
		forget(self, item)
		item:Destroy()
		return false
	end
	local reset = self._reset
	if reset ~= nil then
		local ok, err = pcall(function()
			reset(item)
		end)
		if not ok then
			forget(self, item)
			item:Destroy()
			error(err, 0)
		end
	end
	if not pcall(park, self, item) then
		forget(self, item)
		return false
	end
	self._state[item] = "idle"
	table.insert(self._idle, item)
	return true
end

function ObjectPool.owns(self: ObjectPool, item: Instance): boolean
	return self._state[item] ~= nil
end

function ObjectPool.stats(self: ObjectPool): Stats
	local idle = #self._idle
	return { idle = idle, active = self._total - idle, capacity = self._capacity }
end

function ObjectPool.destroy(self: ObjectPool)
	if self._destroyed then
		return
	end
	self._destroyed = true
	local idle = self._idle
	self._idle = {}
	for _, item in idle do
		forget(self, item)
		item:Destroy()
	end
	if self._ownsContainer then
		self._container:Destroy()
	end
end

return ObjectPool
