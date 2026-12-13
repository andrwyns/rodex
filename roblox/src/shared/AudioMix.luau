--!strict

export type Layer = {
	name: string,
	enter: number,
	full: number,
}

export type PickerOptions = {
	avoid: number?,
	random: Random?,
}

local AudioMix = {}

local Picker = {}
Picker.__index = Picker

export type Picker = typeof(setmetatable(
	{} :: { count: number, avoid: number, _random: Random, _recent: { number } },
	Picker
))

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

function AudioMix.decibelsToGain(decibels: number): number
	assert(decibels == decibels, "decibels must be a number")
	if decibels == -math.huge then
		return 0
	end
	return 10 ^ (decibels / 20)
end

function AudioMix.gainToDecibels(gain: number): number
	assert(finite(gain) and gain >= 0, "gain must be a finite non-negative number")
	if gain == 0 then
		return -math.huge
	end
	return 20 * math.log10(gain)
end

function AudioMix.semitonesToSpeed(semitones: number): number
	assert(finite(semitones), "semitones must be finite")
	return 2 ^ (semitones / 12)
end

function AudioMix.equalPower(progress: number): (number, number)
	assert(progress == progress, "progress must be a number")
	local t = math.clamp(progress, 0, 1)
	return math.cos(t * math.pi / 2), math.sin(t * math.pi / 2)
end

function AudioMix.layerGains(layers: { Layer }, intensity: number): { [string]: number }
	assert(intensity == intensity, "intensity must be a number")
	local gains: { [string]: number } = {}
	for _, layer in layers do
		assert(gains[layer.name] == nil, "duplicate layer " .. layer.name)
		assert(finite(layer.enter) and finite(layer.full), "layer bounds must be finite")
		assert(layer.full >= layer.enter, "layer full must not be below enter")
		local gain: number
		if intensity >= layer.full then
			gain = 1
		elseif intensity <= layer.enter then
			gain = 0
		else
			gain = (intensity - layer.enter) / (layer.full - layer.enter)
		end
		gains[layer.name] = gain
	end
	return gains
end

function AudioMix.newPicker(count: number, options: PickerOptions?): Picker
	assert(count >= 1 and count % 1 == 0, "count must be a positive integer")
	local avoid = if options and options.avoid then options.avoid else 1
	assert(avoid >= 0 and avoid % 1 == 0, "avoid must be a non-negative integer")
	return setmetatable({
		count = count,
		avoid = math.min(avoid, count - 1),
		_random = if options and options.random then options.random else Random.new(),
		_recent = {},
	}, Picker)
end

function Picker.next(self: Picker): number
	local blocked: { [number]: boolean } = {}
	for _, index in self._recent do
		blocked[index] = true
	end
	local open: { number } = {}
	for index = 1, self.count do
		if not blocked[index] then
			table.insert(open, index)
		end
	end
	local choice = open[self._random:NextInteger(1, #open)]
	table.insert(self._recent, choice)
	while #self._recent > self.avoid do
		table.remove(self._recent, 1)
	end
	return choice
end

function Picker.reset(self: Picker)
	table.clear(self._recent)
end

return AudioMix
