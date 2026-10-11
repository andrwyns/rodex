--!nocheck
-- Fake Roblox Instances for Lune tests.
--
-- Property names are checked against Lune's reflection database and member
-- names against `api-index.json`, so misspelled or invented API fails as it
-- would in the engine. Members that exist in Roblox but are not simulated
-- here raise an error containing HARNESS_UNSUPPORTED, which test reports
-- classify separately from defects in the code under test.

local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Signal = require("./Signal")

local Instance = {}

local database = roblox.getReflectionDatabase()
local apiIndex = serde.decode("json", fs.readFile(debug.info(1, "s"):match("^(.*)[/\\]") .. "/api-index.json")).classes

local UNSUPPORTED = "HARNESS_UNSUPPORTED"

local function superclassOf(className: string): string?
	local entry = apiIndex[className]
	if entry then
		return entry.superclass
	end
	local class = database:GetClass(className)
	return class and class.Superclass or nil
end

local function classChain(className: string): { string }
	local chain = {}
	local current: string? = className
	while current and current ~= "<<<ROOT>>>" do
		table.insert(chain, current)
		current = superclassOf(current)
	end
	return chain
end

local function memberKind(className: string, name: string): string?
	for _, class in classChain(className) do
		local entry = apiIndex[class]
		if entry then
			if entry.functions[name] then
				return "function"
			elseif entry.events[name] then
				return "event"
			elseif entry.callbacks[name] then
				return "callback"
			elseif entry.properties[name] then
				return "property"
			end
		end
		local reflected = database:GetClass(class)
		if reflected and reflected.Properties[name] then
			return "property"
		end
	end
	return nil
end

local function isDeprecated(className: string, name: string): boolean
	for _, class in classChain(className) do
		local entry = apiIndex[class]
		if entry then
			for _, group in { entry.functions, entry.events, entry.properties } do
				local flags = group[name]
				if flags then
					return table.find(flags, "Deprecated") ~= nil
				end
			end
		end
	end
	return false
end

local function defaultProperty(className: string, name: string): any
	for _, class in classChain(className) do
		local reflected = database:GetClass(class)
		if reflected and reflected.DefaultProperties then
			local ok, value = pcall(function()
				return reflected.DefaultProperties[name]
			end)
			if ok and value ~= nil then
				return value
			end
		end
	end
	return nil
end

local ATTRIBUTE_TYPES = {
	["nil"] = true,
	string = true,
	boolean = true,
	number = true,
	UDim = true,
	UDim2 = true,
	BrickColor = true,
	Color3 = true,
	Vector2 = true,
	Vector3 = true,
	CFrame = true,
	NumberSequence = true,
	ColorSequence = true,
	NumberRange = true,
	Rect = true,
	Font = true,
	EnumItem = true,
}

-- Builds an Instance constructor bound to one simulated DataModel ("world").
function Instance.factory(world)
	local scheduler = world.scheduler
	local states = setmetatable({}, { __mode = "k" })
	local behaviors = {}
	local meta = {}
	local api = {}

	local function stateOf(object)
		local state = states[object]
		if not state then
			error("not a harness Instance", 3)
		end
		return state
	end

	local function isInstance(value): boolean
		return type(value) == "table" and states[value] ~= nil
	end
	api.isInstance = isInstance
	api.stateOf = stateOf
	api.behaviors = behaviors

	local function fullName(object): string
		local parts = {}
		local current = object
		while current do
			local state = states[current]
			if state.className == "DataModel" then
				break
			end
			table.insert(parts, 1, state.props.Name)
			current = state.parent
		end
		return table.concat(parts, ".")
	end

	local function eventOf(object, name: string)
		local state = stateOf(object)
		local signal = state.events[name]
		if not signal then
			signal = Signal.new(scheduler, state.className .. "." .. name)
			state.events[name] = signal
			table.insert(world.signals, signal)
			if state.destroyed then
				signal:destroy()
			end
		end
		return signal
	end
	api.eventOf = eventOf

	local function findBehavior(className: string, kind: string, name: string)
		for _, class in classChain(className) do
			local behavior = behaviors[class]
			if behavior and behavior[kind] and behavior[kind][name] ~= nil then
				return behavior[kind][name]
			end
		end
		return nil
	end

	local function descendants(object, into)
		for _, child in stateOf(object).children do
			table.insert(into, child)
			descendants(child, into)
		end
		return into
	end

	local function isDescendantOf(object, ancestor): boolean
		local current = stateOf(object).parent
		while current do
			if current == ancestor then
				return true
			end
			current = stateOf(current).parent
		end
		return false
	end

	local function setParent(object, newParent)
		local state = stateOf(object)
		if state.parentLocked then
			error(
				string.format(
					"The Parent property of %s is locked, current parent: NULL, new parent %s",
					state.props.Name,
					newParent and stateOf(newParent).props.Name or "NULL"
				),
				3
			)
		end
		if newParent ~= nil and not isInstance(newParent) then
			error("Unable to assign property Parent. Instance expected", 3)
		end
		if newParent == object or (newParent and isDescendantOf(newParent, object)) then
			error("Attempt to set " .. fullName(object) .. " as its own ancestor", 3)
		end
		local oldParent = state.parent
		if oldParent == newParent then
			return
		end
		if oldParent then
			local siblings = stateOf(oldParent).children
			local index = table.find(siblings, object)
			if index then
				table.remove(siblings, index)
			end
			eventOf(oldParent, "ChildRemoved"):Fire(object)
		end
		state.parent = newParent
		if newParent then
			table.insert(stateOf(newParent).children, object)
			eventOf(newParent, "ChildAdded"):Fire(object)
			local ancestor = newParent
			while ancestor do
				eventOf(ancestor, "DescendantAdded"):Fire(object)
				ancestor = stateOf(ancestor).parent
			end
		end
		eventOf(object, "AncestryChanged"):Fire(object, newParent)
		for _, descendant in descendants(object, {}) do
			eventOf(descendant, "AncestryChanged"):Fire(object, newParent)
		end
	end

	local function destroy(object)
		local state = stateOf(object)
		if state.destroyed then
			return
		end
		eventOf(object, "Destroying"):Fire()
		for _, child in table.clone(state.children) do
			destroy(child)
		end
		if state.parent then
			setParent(object, nil)
		end
		state.parentLocked = true
		state.destroyed = true
		for _, signal in state.events do
			signal:destroy()
		end
		local onDestroy = findBehavior(state.className, "hooks", "destroy")
		if onDestroy then
			onDestroy(object, state)
		end
	end

	local function sanitizeAttribute(value)
		local kind = if isInstance(value) then "Instance" else typeof(value)
		if not ATTRIBUTE_TYPES[kind] then
			error(kind .. " is not a supported attribute type", 3)
		end
		return value
	end

	local common = {}

	function common.GetChildren(self)
		return table.clone(stateOf(self).children)
	end
	function common.GetDescendants(self)
		return descendants(self, {})
	end
	function common.FindFirstChild(self, name: string, recursive: boolean?)
		local list = if recursive then descendants(self, {}) else stateOf(self).children
		for _, child in list do
			if stateOf(child).props.Name == name then
				return child
			end
		end
		return nil
	end
	function common.FindFirstChildOfClass(self, className: string)
		for _, child in stateOf(self).children do
			if stateOf(child).className == className then
				return child
			end
		end
		return nil
	end
	function common.FindFirstChildWhichIsA(self, className: string, recursive: boolean?)
		local list = if recursive then descendants(self, {}) else stateOf(self).children
		for _, child in list do
			if table.find(classChain(stateOf(child).className), className) then
				return child
			end
		end
		return nil
	end
	function common.FindFirstAncestor(self, name: string)
		local current = stateOf(self).parent
		while current do
			if stateOf(current).props.Name == name then
				return current
			end
			current = stateOf(current).parent
		end
		return nil
	end
	function common.FindFirstAncestorOfClass(self, className: string)
		local current = stateOf(self).parent
		while current do
			if stateOf(current).className == className then
				return current
			end
			current = stateOf(current).parent
		end
		return nil
	end
	function common.FindFirstAncestorWhichIsA(self, className: string)
		local current = stateOf(self).parent
		while current do
			if table.find(classChain(stateOf(current).className), className) then
				return current
			end
			current = stateOf(current).parent
		end
		return nil
	end
	function common.WaitForChild(self, name: string, timeout: number?)
		local existing = common.FindFirstChild(self, name)
		if existing then
			return existing
		end
		local thread = coroutine.running()
		local done = false
		local connection
		connection = eventOf(self, "ChildAdded"):Connect(function(child)
			if not done and stateOf(child).props.Name == name then
				done = true
				connection:Disconnect()
				scheduler:spawn(thread, child)
			end
		end)
		if timeout then
			scheduler.task.delay(timeout, function()
				if not done then
					done = true
					connection:Disconnect()
					scheduler:spawn(thread, nil)
				end
			end)
		else
			scheduler.task.delay(5, function()
				if not done then
					table.insert(
						world.warnings,
						"Infinite yield possible on '" .. fullName(self) .. ':WaitForChild("' .. name .. "\")'"
					)
				end
			end)
		end
		return coroutine.yield()
	end
	function common.IsA(self, className: string)
		return table.find(classChain(stateOf(self).className), className) ~= nil
	end
	function common.IsDescendantOf(self, ancestor)
		return isDescendantOf(self, ancestor)
	end
	function common.IsAncestorOf(self, descendant)
		return isDescendantOf(descendant, self)
	end
	function common.Destroy(self)
		destroy(self)
	end
	function common.ClearAllChildren(self)
		for _, child in table.clone(stateOf(self).children) do
			destroy(child)
		end
	end
	function common.GetFullName(self)
		return fullName(self)
	end
	function common.GetAttribute(self, name: string)
		return stateOf(self).attributes[name]
	end
	function common.GetAttributes(self)
		return table.clone(stateOf(self).attributes)
	end
	function common.SetAttribute(self, name: string, value: any)
		assert(type(name) == "string", "Attribute name must be a string")
		local state = stateOf(self)
		state.attributes[name] = sanitizeAttribute(value)
		eventOf(self, "AttributeChanged"):Fire(name)
		local changed = state.attributeSignals[name]
		if changed then
			changed:Fire()
		end
	end
	function common.GetAttributeChangedSignal(self, name: string)
		local state = stateOf(self)
		local signal = state.attributeSignals[name]
		if not signal then
			signal = Signal.new(scheduler, "AttributeChanged:" .. name)
			state.attributeSignals[name] = signal
			table.insert(world.signals, signal)
		end
		return signal
	end
	function common.GetPropertyChangedSignal(self, name: string)
		local state = stateOf(self)
		if memberKind(state.className, name) ~= "property" then
			error(name .. " is not a valid property name.", 2)
		end
		local signal = state.propertySignals[name]
		if not signal then
			signal = Signal.new(scheduler, "PropertyChanged:" .. name)
			state.propertySignals[name] = signal
			table.insert(world.signals, signal)
		end
		return signal
	end
	function common.AddTag(self, tag: string)
		local state = stateOf(self)
		state.tags[tag] = true
		world:_tagChanged(self, tag, true)
	end
	function common.RemoveTag(self, tag: string)
		local state = stateOf(self)
		state.tags[tag] = nil
		world:_tagChanged(self, tag, false)
	end
	function common.HasTag(self, tag: string)
		return stateOf(self).tags[tag] == true
	end
	function common.GetTags(self)
		local tags = {}
		for tag in stateOf(self).tags do
			table.insert(tags, tag)
		end
		return tags
	end
	function common.Clone(self)
		local state = stateOf(self)
		if state.props.Archivable == false then
			return nil
		end
		local copy = api.new(state.className)
		local copyState = stateOf(copy)
		for key, value in state.props do
			if key ~= "Parent" then
				copyState.props[key] = value
			end
		end
		copyState.attributes = table.clone(state.attributes)
		copyState.tags = table.clone(state.tags)
		copyState.sourcePath = state.sourcePath
		copyState.sourceText = state.sourceText
		local refs = {}
		for _, child in state.children do
			local childCopy = common.Clone(child)
			if childCopy then
				refs[child] = childCopy
				setParent(childCopy, copy)
			end
		end
		-- Remap references (for example Model.PrimaryPart) to the cloned descendants.
		for key, value in copyState.props do
			if isInstance(value) and refs[value] then
				copyState.props[key] = refs[value]
			end
		end
		local onClone = findBehavior(state.className, "hooks", "clone")
		if onClone then
			onClone(self, copy, state, copyState)
		end
		return copy
	end
	behaviors.Instance = { methods = common, hooks = {} }

	meta.__index = function(object, key)
		local state = stateOf(object)
		if key == "ClassName" then
			return state.className
		elseif key == "Parent" then
			return state.parent
		end
		local method = findBehavior(state.className, "methods", key)
		if method ~= nil then
			if isDeprecated(state.className, key) then
				world:_noteDeprecated(state.className .. ":" .. key)
			end
			return method
		end
		local getter = findBehavior(state.className, "get", key)
		if getter then
			return getter(object, state)
		end
		local kind = memberKind(state.className, key)
		if kind == "event" then
			return eventOf(object, key)
		elseif kind == "property" or kind == "callback" then
			if isDeprecated(state.className, key) then
				world:_noteDeprecated(state.className .. "." .. key)
			end
			local value = state.props[key]
			if value == nil and kind == "property" and not state.explicitNil[key] then
				value = defaultProperty(state.className, key)
			end
			return value
		elseif kind == "function" then
			return function()
				error(
					string.format("%s: %s:%s is not simulated by the test harness", UNSUPPORTED, state.className, key),
					2
				)
			end
		end
		for _, child in state.children do
			if stateOf(child).props.Name == key then
				return child
			end
		end
		error(string.format('%s is not a valid member of %s "%s"', tostring(key), state.className, fullName(object)), 2)
	end

	meta.__newindex = function(object, key, value)
		local state = stateOf(object)
		if key == "Parent" then
			setParent(object, value)
			return
		end
		local kind = memberKind(state.className, key)
		if kind ~= "property" and kind ~= "callback" then
			error(
				string.format('%s is not a valid member of %s "%s"', tostring(key), state.className, fullName(object)),
				2
			)
		end
		if key == "Name" then
			if type(value) ~= "string" then
				error("Unable to assign property Name. string expected, got " .. typeof(value), 2)
			end
		end
		if isDeprecated(state.className, key) then
			world:_noteDeprecated(state.className .. "." .. key)
		end
		local setter = findBehavior(state.className, "set", key)
		if setter then
			setter(object, state, value)
		else
			state.props[key] = value
			state.explicitNil[key] = value == nil or nil
		end
		local signal = state.propertySignals[key]
		if signal then
			signal:Fire()
		end
		local changed = state.events.Changed
		if changed then
			changed:Fire(key)
		end
	end

	meta.__tostring = function(object)
		return stateOf(object).props.Name
	end

	function api.new(className: string, parent: any?)
		if apiIndex[className] == nil and database:GetClass(className) == nil then
			error('Unable to create an Instance of type "' .. tostring(className) .. '"', 2)
		end
		local object = setmetatable({}, meta)
		states[object] = {
			className = className,
			props = { Name = className, Archivable = true },
			explicitNil = {},
			children = {},
			parent = nil,
			events = {},
			attributes = {},
			attributeSignals = {},
			propertySignals = {},
			tags = {},
			destroyed = false,
			parentLocked = false,
		}
		world.instanceCount += 1
		for _, class in classChain(className) do
			local behavior = behaviors[class]
			if behavior and behavior.hooks and behavior.hooks.init then
				behavior.hooks.init(object, states[object])
			end
		end
		if parent ~= nil then
			setParent(object, parent)
		end
		return object
	end

	function api.isDestroyed(object): boolean
		return stateOf(object).destroyed
	end

	function api.typeof(value): string
		if isInstance(value) then
			return "Instance"
		end
		return typeof(value)
	end

	api.memberKind = memberKind
	api.classChain = classChain
	return api
end

Instance.UNSUPPORTED = UNSUPPORTED
return Instance
