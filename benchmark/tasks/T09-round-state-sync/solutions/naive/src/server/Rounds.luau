-- A typical first attempt: countdown loop that publishes TimeLeft every tick.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rounds = {}
Rounds.__index = Rounds

function Rounds.new(options)
	return setmetatable({ options = options, current = "Intermission", round = 0 }, Rounds)
end

function Rounds:phase()
	return self.current
end

function Rounds:start()
	local state = Instance.new("Folder")
	state.Name = "RoundState"
	state.Parent = ReplicatedStorage
	local skip = Instance.new("RemoteEvent")
	skip.Name = "RoundSkip"
	skip.Parent = ReplicatedStorage
	local skipped = false
	skip.OnServerEvent:Connect(function()
		skipped = true
	end)
	local function countdown(phase, seconds)
		self.current = phase
		state:SetAttribute("Phase", phase)
		for left = seconds, 1, -0.1 do
			if phase == "Intermission" and skipped then
				break
			end
			state:SetAttribute("TimeLeft", left)
			wait(0.1)
		end
		skipped = false
	end
	spawn(function()
		while true do
			countdown("Intermission", self.options.intermission)
			self.round += 1
			state:SetAttribute("Round", self.round)
			countdown("Playing", self.options.roundLength)
			countdown("Results", self.options.results)
		end
	end)
end

return Rounds
