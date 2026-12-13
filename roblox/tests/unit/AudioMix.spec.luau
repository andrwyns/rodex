--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function load()
	local world = World.new({ project = "roblox" })
	return world, world:require("ReplicatedStorage.Shared.AudioMix"), world.env.Random
end

describe("AudioMix", function()
	it("converts between decibels and linear gain", function()
		local _, AudioMix = load()
		expect(AudioMix.decibelsToGain(0)).toBeCloseTo(1, 6)
		expect(AudioMix.decibelsToGain(-6)).toBeCloseTo(0.501187, 5)
		expect(AudioMix.decibelsToGain(20)).toBeCloseTo(10, 6)
		expect(AudioMix.decibelsToGain(-math.huge)).toBe(0)
		expect(AudioMix.gainToDecibels(0.5)).toBeCloseTo(-6.0206, 3)
		expect(AudioMix.gainToDecibels(0)).toBe(-math.huge)
		expect(AudioMix.gainToDecibels(AudioMix.decibelsToGain(-18))).toBeCloseTo(-18, 6)
		expect(pcall(AudioMix.gainToDecibels, -1)).toBe(false)
		expect(pcall(AudioMix.gainToDecibels, 0 / 0)).toBe(false)
		expect(pcall(AudioMix.decibelsToGain, 0 / 0)).toBe(false)
	end)

	it("maps semitones to playback speed by octaves", function()
		local _, AudioMix = load()
		expect(AudioMix.semitonesToSpeed(0)).toBeCloseTo(1, 6)
		expect(AudioMix.semitonesToSpeed(12)).toBeCloseTo(2, 6)
		expect(AudioMix.semitonesToSpeed(-12)).toBeCloseTo(0.5, 6)
		expect(AudioMix.semitonesToSpeed(1)).toBeCloseTo(1.059463, 5)
		expect(pcall(AudioMix.semitonesToSpeed, math.huge)).toBe(false)
	end)

	it("keeps equal power through a crossfade and clamps progress", function()
		local _, AudioMix = load()
		local outStart, inStart = AudioMix.equalPower(0)
		expect(outStart).toBeCloseTo(1, 6)
		expect(inStart).toBeCloseTo(0, 6)
		local outEnd, inEnd = AudioMix.equalPower(1)
		expect(outEnd).toBeCloseTo(0, 6)
		expect(inEnd).toBeCloseTo(1, 6)
		for _, progress in { 0.1, 0.25, 0.5, 0.8 } do
			local fadeOut, fadeIn = AudioMix.equalPower(progress)
			expect(fadeOut * fadeOut + fadeIn * fadeIn).toBeCloseTo(1, 6)
		end
		local mid = AudioMix.equalPower(0.5)
		expect(mid).toBeCloseTo(math.sqrt(0.5), 6)
		local belowOut, belowIn = AudioMix.equalPower(-2)
		expect(belowOut).toBeCloseTo(1, 6)
		expect(belowIn).toBeCloseTo(0, 6)
		local aboveOut, aboveIn = AudioMix.equalPower(3)
		expect(aboveOut).toBeCloseTo(0, 6)
		expect(aboveIn).toBeCloseTo(1, 6)
	end)

	it("ramps music layers in by intensity", function()
		local _, AudioMix = load()
		local layers = {
			{ name = "pad", enter = 0, full = 0 },
			{ name = "drums", enter = 0.25, full = 0.5 },
			{ name = "brass", enter = 0.75, full = 1 },
		}
		local calm = AudioMix.layerGains(layers, 0)
		expect(calm.pad).toBe(1)
		expect(calm.drums).toBe(0)
		expect(calm.brass).toBe(0)
		local building = AudioMix.layerGains(layers, 0.375)
		expect(building.drums).toBeCloseTo(0.5, 6)
		expect(building.brass).toBe(0)
		local combat = AudioMix.layerGains(layers, 2)
		expect(combat.pad).toBe(1)
		expect(combat.drums).toBe(1)
		expect(combat.brass).toBe(1)
		local negative = AudioMix.layerGains(layers, -1)
		expect(negative.pad).toBe(0)
		expect(negative.drums).toBe(0)
	end)

	it("rejects malformed layers", function()
		local _, AudioMix = load()
		expect(pcall(AudioMix.layerGains, { { name = "a", enter = 0.5, full = 0.2 } }, 0.3)).toBe(false)
		expect(
			pcall(
				AudioMix.layerGains,
				{ { name = "a", enter = 0, full = 1 }, { name = "a", enter = 0, full = 1 } },
				0.3
			)
		).toBe(false)
		expect(pcall(AudioMix.layerGains, { { name = "a", enter = 0, full = math.huge } }, 0.3)).toBe(false)
		expect(pcall(AudioMix.layerGains, {}, 0 / 0)).toBe(false)
	end)

	it("never repeats a variation inside the avoid window", function()
		local _, AudioMix, Random = load()
		local picker = AudioMix.newPicker(5, { avoid = 3, random = Random.new(7) })
		local history = {}
		local seen = {}
		for step = 1, 400 do
			local choice = picker:next()
			expect(choice >= 1 and choice <= 5).toBe(true)
			for back = 1, 3 do
				if history[step - back] then
					expect(history[step - back] ~= choice).toBe(true)
				end
			end
			history[step] = choice
			seen[choice] = true
		end
		for index = 1, 5 do
			expect(seen[index]).toBe(true)
		end
	end)

	it("clamps the avoid window so a picker can always choose", function()
		local _, AudioMix, Random = load()
		local pair = AudioMix.newPicker(2, { avoid = 9, random = Random.new(3) })
		expect(pair.avoid).toBe(1)
		local last = pair:next()
		for _ = 1, 50 do
			local choice = pair:next()
			expect(choice ~= last).toBe(true)
			last = choice
		end
		local single = AudioMix.newPicker(1, { random = Random.new(1) })
		for _ = 1, 5 do
			expect(single:next()).toBe(1)
		end
		local repeats = AudioMix.newPicker(3, { avoid = 0, random = Random.new(11) })
		local sawRepeat = false
		local previous = repeats:next()
		for _ = 1, 200 do
			local choice = repeats:next()
			sawRepeat = sawRepeat or choice == previous
			previous = choice
		end
		expect(sawRepeat).toBe(true)
	end)

	it("is reproducible from a seed and forgets history on reset", function()
		local _, AudioMix, Random = load()
		local a = AudioMix.newPicker(6, { avoid = 2, random = Random.new(42) })
		local b = AudioMix.newPicker(6, { avoid = 2, random = Random.new(42) })
		for _ = 1, 30 do
			expect(a:next()).toBe(b:next())
		end
		local picker = AudioMix.newPicker(2, { avoid = 1, random = Random.new(5) })
		picker:next()
		picker:reset()
		expect(#picker._recent).toBe(0)
		expect(pcall(AudioMix.newPicker, 0)).toBe(false)
		expect(pcall(AudioMix.newPicker, 2.5)).toBe(false)
		expect(pcall(AudioMix.newPicker, 3, { avoid = -1 })).toBe(false)
	end)
end)
