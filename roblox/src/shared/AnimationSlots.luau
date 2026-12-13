--!strict

export type MarkerHandler = (parameter: string) -> ()

export type PlayOptions = {
	fadeTime: number?,
	weight: number?,
	speed: number?,
	priority: Enum.AnimationPriority?,
	looped: boolean?,
	restart: boolean?,
	markers: { [string]: MarkerHandler }?,
}

export type Options = {
	fadeTime: number?,
}

type Slot = {
	track: AnimationTrack?,
	connections: { RBXScriptConnection },
	markers: { RBXScriptConnection },
}

local DEFAULT_FADE = 0.1

local AnimationSlots = {}
AnimationSlots.__index = AnimationSlots

export type AnimationSlots = typeof(setmetatable(
	{} :: {
		_animator: Animator,
		_fadeTime: number,
		_tracks: { [string]: AnimationTrack },
		_slots: { [string]: Slot },
		_destroyed: boolean,
	},
	AnimationSlots
))

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function fadeOf(value: number?, fallback: number): number
	local fade = if value == nil then fallback else value
	assert(type(fade) == "number" and finite(fade) and fade >= 0, "fadeTime must be a finite number >= 0")
	return fade
end

local function disconnect(connections: { RBXScriptConnection })
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function release(slot: Slot)
	disconnect(slot.connections)
	disconnect(slot.markers)
end

local function configure(slot: Slot, track: AnimationTrack, options: PlayOptions?)
	if options == nil then
		return
	end
	if options.priority ~= nil then
		track.Priority = options.priority
	end
	if options.looped ~= nil then
		track.Looped = options.looped
	end
	if options.markers then
		disconnect(slot.markers)
		for name, handler in options.markers do
			local connection: RBXScriptConnection = track:GetMarkerReachedSignal(name):Connect(handler)
			table.insert(slot.markers, connection)
		end
	end
end

function AnimationSlots.new(animator: Animator, options: Options?): AnimationSlots
	assert(animator ~= nil, "animator is required")
	return setmetatable({
		_animator = animator,
		_fadeTime = fadeOf(options and options.fadeTime, DEFAULT_FADE),
		_tracks = {},
		_slots = {},
		_destroyed = false,
	}, AnimationSlots)
end

function AnimationSlots.track(self: AnimationSlots, slotName: string, animation: Animation): AnimationTrack
	assert(not self._destroyed, "AnimationSlots is destroyed")
	assert(type(slotName) == "string" and slotName ~= "", "slot name must be a non-empty string")
	local id = animation.AnimationId
	assert(type(id) == "string" and id ~= "", "animation has no AnimationId")
	local key = slotName .. "\0" .. id
	local track = self._tracks[key]
	if track == nil then
		track = self._animator:LoadAnimation(animation)
		self._tracks[key] = track
	end
	return track
end

function AnimationSlots.play(
	self: AnimationSlots,
	slotName: string,
	animation: Animation,
	options: PlayOptions?
): AnimationTrack
	local fadeTime = fadeOf(options and options.fadeTime, self._fadeTime)
	local weight = if options and options.weight ~= nil then options.weight else 1
	local speed = if options and options.speed ~= nil then options.speed else 1
	assert(finite(weight) and weight >= 0, "weight must be a finite number >= 0")
	assert(finite(speed), "speed must be finite")
	local track = self:track(slotName, animation)
	local slot = self._slots[slotName]
	if slot == nil then
		slot = { track = nil, connections = {}, markers = {} }
		self._slots[slotName] = slot
	end
	local restart = options ~= nil and options.restart == true
	if slot.track == track and track.IsPlaying and not restart then
		track:AdjustWeight(weight, fadeTime)
		track:AdjustSpeed(speed)
		configure(slot, track, options)
		return track
	end
	release(slot)
	local previous = slot.track
	if previous ~= nil and previous ~= track then
		previous:Stop(fadeTime)
	end
	slot.track = track
	configure(slot, track, options)
	local stopped: RBXScriptConnection = track.Stopped:Connect(function()
		if slot.track == track and not track.IsPlaying then
			release(slot)
			slot.track = nil
		end
	end)
	table.insert(slot.connections, stopped)
	track:Play(fadeTime, weight, speed)
	return track
end

function AnimationSlots.current(self: AnimationSlots, slotName: string): AnimationTrack?
	local slot = self._slots[slotName]
	return if slot then slot.track else nil
end

function AnimationSlots.stop(self: AnimationSlots, slotName: string, fadeTime: number?)
	local fade = fadeOf(fadeTime, self._fadeTime)
	local slot = self._slots[slotName]
	if slot == nil then
		return
	end
	release(slot)
	local track = slot.track
	slot.track = nil
	if track ~= nil then
		track:Stop(fade)
	end
end

function AnimationSlots.stopAll(self: AnimationSlots, fadeTime: number?)
	local fade = fadeOf(fadeTime, self._fadeTime)
	for name in self._slots do
		self:stop(name, fade)
	end
end

function AnimationSlots.destroy(self: AnimationSlots, fadeTime: number?)
	if self._destroyed then
		return
	end
	self:stopAll(fadeTime)
	self._destroyed = true
	table.clear(self._tracks)
	table.clear(self._slots)
end

return AnimationSlots
