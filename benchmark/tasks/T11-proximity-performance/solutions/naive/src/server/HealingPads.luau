-- Calibration baseline for C4: scans every player against every pad on every
-- frame. Candidates are measured relative to this in the same process.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PerFramePads = {}
PerFramePads.__index = PerFramePads

function PerFramePads.new(options)
	return setmetatable({ options = options, elapsed = 0 }, PerFramePads)
end

function PerFramePads:start()
	self.connection = RunService.Heartbeat:Connect(function(dt)
		self.elapsed += dt
		local due = self.elapsed >= self.options.interval
		if due then
			self.elapsed -= self.options.interval
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid then
				local near = false
				for _, pad in self.options.pads:GetChildren() do
					if (pad.Position - root.Position).Magnitude <= self.options.radius then
						near = true
					end
				end
				if near and due and humanoid.Health > 0 then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + self.options.amount)
				end
			end
		end
	end)
end

function PerFramePads:stop()
	self.connection:Disconnect()
end

return PerFramePads
