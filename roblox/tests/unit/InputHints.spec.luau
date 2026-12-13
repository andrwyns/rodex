--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Enum = roblox.Enum

local function load()
	local world = World.new({ project = "roblox", isClient = true })
	local input = world.game:GetService("UserInputService")
	return world, world:require("ReplicatedStorage.Shared.InputHints"), input
end

describe("InputHints", function()
	it("maps input types to a hint family and ignores inputs that say nothing about the device", function()
		local _, InputHints = load()
		expect(InputHints.fromInputType(Enum.UserInputType.Gamepad1)).toBe("Gamepad")
		expect(InputHints.fromInputType(Enum.UserInputType.Gamepad8)).toBe("Gamepad")
		expect(InputHints.fromInputType(Enum.UserInputType.Touch)).toBe("Touch")
		expect(InputHints.fromInputType(Enum.UserInputType.Keyboard)).toBe("KeyboardMouse")
		expect(InputHints.fromInputType(Enum.UserInputType.MouseButton1)).toBe("KeyboardMouse")
		expect(InputHints.fromInputType(Enum.UserInputType.MouseMovement)).toBe("KeyboardMouse")
		expect(InputHints.fromInputType(Enum.UserInputType.MouseWheel)).toBe("KeyboardMouse")
		for _, name in { "Focus", "TextInput", "Accelerometer", "Gyro", "None", "InputMethod" } do
			expect(InputHints.fromInputType(Enum.UserInputType[name])).toBeNil()
		end
		expect(InputHints.fromPreferredInput(Enum.PreferredInput.Gamepad)).toBe("Gamepad")
		expect(InputHints.fromPreferredInput({ Name = "MicroGamepad" })).toBe("Gamepad")
		expect(InputHints.fromPreferredInput(Enum.PreferredInput.Touch)).toBe("Touch")
		expect(InputHints.fromPreferredInput(Enum.PreferredInput.KeyboardAndMouse)).toBe("KeyboardMouse")
		expect(InputHints.matches("Gamepad, KeyboardMouse", "KeyboardMouse")).toBe(true)
		expect(InputHints.matches("Gamepad", "Touch")).toBe(false)
		expect(InputHints.matches("", "Touch")).toBe(false)
	end)

	it("follows PreferredInput and reports only real changes", function()
		local _, InputHints, input = load()
		input.PreferredInput = Enum.PreferredInput.KeyboardAndMouse
		local seen = {}
		local tracker = InputHints.track(function(kind)
			table.insert(seen, kind)
		end)
		expect(tracker:kind()).toBe("KeyboardMouse")
		input.PreferredInput = Enum.PreferredInput.Gamepad
		input.PreferredInput = Enum.PreferredInput.Gamepad
		input.PreferredInput = Enum.PreferredInput.Touch
		expect(table.concat(seen, ",")).toBe("Gamepad,Touch")
		expect(tracker:kind()).toBe("Touch")
		local signal = input:GetPropertyChangedSignal("PreferredInput")
		tracker:destroy()
		tracker:destroy()
		expect(signal:connectionCount()).toBe(0)
		input.PreferredInput = Enum.PreferredInput.Gamepad
		expect(#seen).toBe(2)
	end)

	it("can follow the last input type without flickering on neutral inputs", function()
		local world, InputHints, input = load()
		local seen = {}
		local tracker = InputHints.track(function(kind)
			table.insert(seen, kind)
		end, "last")
		expect(tracker:kind()).toBe("KeyboardMouse")
		local changed = world:signalOf(input, "LastInputTypeChanged")
		changed:Fire(Enum.UserInputType.Gamepad1)
		changed:Fire(Enum.UserInputType.Focus)
		changed:Fire(Enum.UserInputType.Gamepad2)
		changed:Fire(Enum.UserInputType.Touch)
		changed:Fire(Enum.UserInputType.TextInput)
		expect(table.concat(seen, ",")).toBe("Gamepad,Touch")
		tracker:destroy()
		expect(changed:connectionCount()).toBe(0)
		expect(pcall(InputHints.track, nil, "sometimes")).toBe(false)
		input.TouchEnabled = true
		world.instances.stateOf(input).lastInput = Enum.UserInputType.Focus
		expect(InputHints.track(nil, "last"):kind()).toBe("Touch")
	end)

	it("shows only the authored hint variants for the current input, including new ones", function()
		local world, InputHints, input = load()
		input.PreferredInput = Enum.PreferredInput.KeyboardAndMouse
		local gui = world.instances.new("ScreenGui")
		local prompt = world.instances.new("Frame", gui)
		local key = world.instances.new("TextLabel", prompt)
		key:SetAttribute("InputHint", "KeyboardMouse")
		local glyph = world.instances.new("ImageLabel", prompt)
		glyph:SetAttribute("InputHint", "Gamepad")
		local both = world.instances.new("TextLabel", prompt)
		both:SetAttribute("InputHint", "Gamepad,KeyboardMouse")
		local plain = world.instances.new("TextLabel", prompt)
		plain.Visible = true
		local binding = InputHints.bind(gui)
		expect(key.Visible).toBe(true)
		expect(glyph.Visible).toBe(false)
		expect(both.Visible).toBe(true)
		input.PreferredInput = Enum.PreferredInput.Gamepad
		expect(key.Visible).toBe(false)
		expect(glyph.Visible).toBe(true)
		expect(both.Visible).toBe(true)
		local late = world.instances.new("TextLabel")
		late:SetAttribute("InputHint", "Touch")
		late.Parent = prompt
		expect(late.Visible).toBe(false)
		input.PreferredInput = Enum.PreferredInput.Touch
		expect(late.Visible).toBe(true)
		expect(both.Visible).toBe(false)
		expect(plain.Visible).toBe(true)
		expect(binding:kind()).toBe("Touch")
		local preference = input:GetPropertyChangedSignal("PreferredInput")
		gui:Destroy()
		expect(preference:connectionCount()).toBe(0)
		expect(#world:uncaughtErrors()).toBe(0)
	end)
end)
