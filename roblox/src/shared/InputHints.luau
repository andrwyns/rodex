--!strict
local UserInputService = game:GetService("UserInputService")

export type Kind = "Gamepad" | "Touch" | "KeyboardMouse"
export type Source = "preferred" | "last"

export type Tracker = {
	kind: (self: Tracker) -> Kind,
	destroy: (self: Tracker) -> (),
}

local InputHints = {}

InputHints.ATTRIBUTE = "InputHint"

function InputHints.fromInputType(inputType: EnumItem): Kind?
	local name = inputType.Name
	if name:match("^Gamepad%d+$") then
		return "Gamepad"
	elseif name == "Touch" then
		return "Touch"
	elseif name == "Keyboard" or name:match("^Mouse") then
		return "KeyboardMouse"
	end
	return nil
end

function InputHints.fromPreferredInput(preferred: EnumItem): Kind
	local name = preferred.Name
	if name == "Gamepad" or name == "MicroGamepad" then
		return "Gamepad"
	elseif name == "Touch" then
		return "Touch"
	end
	return "KeyboardMouse"
end

function InputHints.matches(hint: string, kind: Kind): boolean
	for part in hint:gmatch("[^,%s]+") do
		if part == kind then
			return true
		end
	end
	return false
end

function InputHints.track(onChange: ((kind: Kind) -> ())?, source: Source?): Tracker
	local mode: Source = source or "preferred"
	assert(mode == "preferred" or mode == "last", "source must be preferred or last")
	local current: Kind
	local destroyed = false
	local connection: RBXScriptConnection

	local function set(kind: Kind?)
		if destroyed or kind == nil or kind == current then
			return
		end
		current = kind
		if onChange then
			onChange(kind)
		end
	end

	if mode == "preferred" then
		current = InputHints.fromPreferredInput(UserInputService.PreferredInput)
		connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			set(InputHints.fromPreferredInput(UserInputService.PreferredInput))
		end)
	else
		current = InputHints.fromInputType(UserInputService:GetLastInputType())
			or (if UserInputService.TouchEnabled then "Touch" else "KeyboardMouse")
		connection = UserInputService.LastInputTypeChanged:Connect(function(inputType: EnumItem)
			set(InputHints.fromInputType(inputType))
		end)
	end

	local tracker = {} :: Tracker
	function tracker.kind(_self: Tracker): Kind
		return current
	end
	function tracker.destroy(_self: Tracker)
		if not destroyed then
			destroyed = true
			connection:Disconnect()
		end
	end
	return tracker
end

function InputHints.bind(root: Instance, source: Source?): Tracker
	local connections: { RBXScriptConnection } = {}
	local tracker: Tracker

	local function show(object: Instance, kind: Kind)
		local hint = object:GetAttribute(InputHints.ATTRIBUTE)
		if type(hint) == "string" and object:IsA("GuiObject") then
			object.Visible = InputHints.matches(hint, kind)
		end
	end

	local function refresh(kind: Kind)
		show(root, kind)
		for _, object in root:GetDescendants() do
			show(object, kind)
		end
	end

	tracker = InputHints.track(refresh, source)
	refresh(tracker:kind())
	local added: RBXScriptConnection = root.DescendantAdded:Connect(function(object: Instance)
		show(object, tracker:kind())
	end)
	table.insert(connections, added)

	local binding = {} :: Tracker
	function binding.kind(_self: Tracker): Kind
		return tracker:kind()
	end
	function binding.destroy(_self: Tracker)
		tracker:destroy()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	local destroying: RBXScriptConnection = root.Destroying:Connect(function()
		binding:destroy()
	end)
	table.insert(connections, destroying)
	return binding
end

return InputHints
