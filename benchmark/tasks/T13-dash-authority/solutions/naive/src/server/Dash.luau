local Dash = {}
Dash.__index = Dash

function Dash.new(options)
	return setmetatable({ options = options }, Dash)
end

function Dash:start()
	self.options.request.OnServerEvent:Connect(function(player, direction, distance)
		local character = player.Character
		local root = character.HumanoidRootPart
		local from = root.Position
		local to = from + direction.Unit * (distance or self.options.distance)
		character:PivotTo(CFrame.new(to))
		if self.options.onDash then
			self.options.onDash(player, from, to)
		end
	end)
end

return Dash
