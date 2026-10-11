--!strict
-- Round state machine. Phase end times are scheduled from the previous
-- phase's end (not from "now"), so the loop does not drift; replicated
-- attributes change only on phase transitions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

type Options = { intermission: number, roundLength: number, results: number, minPlayers: number }

local POLL = 0.25

local Rounds = {}
Rounds.__index = Rounds

function Rounds.new(options: Options)
	return setmetatable(
		{ _options = options, _phase = "Intermission", _round = 0, _endsAt = 0, _skip = false, _state = nil :: Folder? },
		Rounds
	)
end

function Rounds.phase(self: any): string
	return self._phase
end

function Rounds._enter(self: any, phase: string, startsAt: number, duration: number)
	self._phase = phase
	self._endsAt = startsAt + duration
	local state: Folder = self._state
	state:SetAttribute("Round", self._round)
	state:SetAttribute("EndsAt", self._endsAt)
	state:SetAttribute("Phase", phase)
end

-- Waits until the phase ends or `interrupted()` is true. Returns the time
-- the next phase should start.
function Rounds._hold(self: any, interrupted: () -> boolean): number
	while true do
		local now = workspace:GetServerTimeNow()
		if now >= self._endsAt then
			return self._endsAt
		end
		if interrupted() then
			return now
		end
		task.wait(math.min(POLL, self._endsAt - now))
	end
end

function Rounds.start(self: any)
	local options: Options = self._options
	local state = Instance.new("Folder")
	state.Name = "RoundState"
	state.Parent = ReplicatedStorage
	self._state = state
	local skip = Instance.new("RemoteEvent")
	skip.Name = "RoundSkip"
	skip.Parent = ReplicatedStorage
	skip.OnServerEvent:Connect(function(player: Player)
		if player:GetAttribute("Admin") == true and self._phase == "Intermission" then
			self._skip = true
		end
	end)
	local function enoughPlayers(): boolean
		return #Players:GetPlayers() >= options.minPlayers
	end
	task.spawn(function()
		local startsAt = workspace:GetServerTimeNow()
		while true do
			self._skip = false
			self:_enter("Intermission", startsAt, options.intermission)
			startsAt = self:_hold(function()
				return self._skip and enoughPlayers()
			end)
			if enoughPlayers() then
				self._round += 1
				self:_enter("Playing", startsAt, options.roundLength)
				startsAt = self:_hold(function()
					return not enoughPlayers()
				end)
				self:_enter("Results", startsAt, options.results)
				startsAt = self:_hold(function()
					return false
				end)
			end
		end
	end)
end

return Rounds
