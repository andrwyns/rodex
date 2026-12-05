--!strict

export type Options = {
	retention: number,
	maxSamples: number?,
}

type Sample = { time: number, cframe: CFrame }

local PositionHistory = {}
PositionHistory.__index = PositionHistory

export type PositionHistory = typeof(setmetatable(
	{} :: {
		_retention: number,
		_maxSamples: number,
		_tracks: { [any]: { Sample } },
	},
	PositionHistory
))

function PositionHistory.new(options: Options): PositionHistory
	assert(options.retention > 0 and options.retention <= 2, "retention must be in (0, 2] seconds")
	return setmetatable({
		_retention = options.retention,
		_maxSamples = options.maxSamples or 120,
		_tracks = {},
	}, PositionHistory)
end

function PositionHistory.push(self: PositionHistory, key: any, time: number, cframe: CFrame)
	local track = self._tracks[key]
	if track == nil then
		track = {}
		self._tracks[key] = track
	end
	local last = track[#track]
	if last and time <= last.time then
		return
	end
	table.insert(track, { time = time, cframe = cframe })
	local oldest = time - self._retention
	while #track > self._maxSamples or (#track > 1 and track[2].time <= oldest) do
		table.remove(track, 1)
	end
end

function PositionHistory.at(self: PositionHistory, key: any, time: number): CFrame?
	local track = self._tracks[key]
	if track == nil or #track == 0 then
		return nil
	end
	local newest = track[#track]
	if time > newest.time or time < newest.time - self._retention or time < track[1].time then
		return nil
	end
	for index = #track, 2, -1 do
		local before, after = track[index - 1], track[index]
		if time >= before.time then
			local span = after.time - before.time
			local alpha = if span > 0 then (time - before.time) / span else 1
			return before.cframe:Lerp(after.cframe, alpha)
		end
	end
	return track[1].cframe
end

function PositionHistory.newest(self: PositionHistory, key: any): number?
	local track = self._tracks[key]
	return if track and #track > 0 then track[#track].time else nil
end

function PositionHistory.forget(self: PositionHistory, key: any)
	self._tracks[key] = nil
end

return PositionHistory
