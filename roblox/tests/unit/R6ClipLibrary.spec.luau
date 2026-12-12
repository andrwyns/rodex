--!nocheck
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Test = require("@harness/Test")
local World = require("@harness/World")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect
local Vector3 = roblox.Vector3

local LIBRARY = "skills/rodex-art/references/production/r6-clips"

local function modules()
	local world = World.new({ project = "roblox" })
	return world:require("ReplicatedStorage.Shared.R6Clip")
end

describe("R6 clip library", function()
	it("every clip spec loads and passes R6Clip.validate", function()
		local R6Clip = modules()
		local count = 0
		for _, file in fs.readDir(LIBRARY) do
			if file:sub(-5) ~= ".luau" then
				continue
			end
			local spec = luau.load(fs.readFile(LIBRARY .. "/" .. file), { environment = { Vector3 = Vector3 } })()
			local ok, problems = R6Clip.validate(spec)
			if not ok then
				error(file .. ": " .. table.concat(problems, " | "))
			end
			expect(spec.name .. ".luau").toBe(file)
			count += 1
		end
		expect(count).toBe(29)
	end)

	it("R6Clip.transform matches r6_bake.transform_from_pose, which wrote the specs", function()
		local R6Clip = modules()
		-- Expected values printed by r6_bake.transform_from_pose for the same poses.
		-- stylua: ignore
		local cases = {
			{ "Torso", { forward = 20, tilt = -8, yaw = 15, offset = Vector3.new(0.1, -0.5, -1.2) }, { -0.100000, -1.200000, -0.500000, 0.956526, -0.256300, -0.139173, 0.197232, 0.919993, -0.338692, 0.214845, 0.296518, 0.930548 } },
			{ "Head", { forward = -12, tilt = 6, yaw = -30 }, { 0.000000, 0.000000, 0.000000, 0.861281, 0.497261, 0.104528, -0.507895, 0.836234, 0.206773, 0.015410, -0.231179, 0.972789 } },
			{ "Right Arm", { forward = 95, out = 25, twist = -40, offset = Vector3.new(-0.2, -0.3, 0.1) }, { -0.100000, -0.300000, -0.200000, 0.203855, -0.902859, -0.378535, 0.786806, -0.078990, 0.612125, -0.582563, -0.422618, 0.694272 } },
			{ "Left Arm", { forward = -35, out = 60, twist = 20 }, { 0.000000, 0.000000, 0.000000, 0.939643, -0.286788, -0.186609, 0.296354, 0.409576, 0.862799, -0.171010, -0.866025, 0.469846 } },
			{ "Right Leg", { forward = 50, out = -10, twist = 15, offset = Vector3.new(0, 0.4, -0.3) }, { 0.300000, 0.400000, 0.000000, 0.655314, -0.754407, -0.037876, 0.711053, 0.633022, -0.306082, 0.254887, 0.173648, 0.951251 } },
			{ "Left Leg", { forward = 30, out = 10, twist = 5, slide = 0.6, offset = Vector3.new(0.1, 0, -0.2) }, { 0.095442, 0.511721, -0.204189, 0.855163, 0.492404, 0.161973, -0.511204, 0.852869, 0.106234, -0.085832, -0.173648, 0.981060 } },
			{ "Left Leg", { forward = -20, out = 12, twist = -8 }, { 0.000000, 0.000000, 0.000000, 0.920651, -0.334546, -0.201198, 0.365882, 0.919158, 0.145872, 0.136132, -0.207912, 0.968628 } },
		}
		local checked = 0
		for _, case in cases do
			checked += 1
			local got = { R6Clip.transform(case[1], case[2]):GetComponents() }
			for i, want in case[3] do
				if math.abs(got[i] - want) > 1e-5 then
					error(case[1] .. " component " .. i .. ": got " .. got[i] .. ", want " .. want)
				end
			end
		end
		expect(checked).toBe(7)
	end)
end)
