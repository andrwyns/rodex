-- A typical first attempt: loops capture the humanoid and run to completion.
local Players = game:GetService("Players")

local Effects = {}
Effects.__index = Effects

function Effects.new()
	return setmetatable({ activeEffects = {} }, Effects)
end

function Effects:start()
	Players.PlayerAdded:Connect(function(player)
		self.activeEffects[player] = {}
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid").Died:Connect(function()
				self.activeEffects[player] = {}
			end)
		end)
	end)
end

function Effects:apply(player, name, seconds)
	local character = player.Character
	local humanoid = character.Humanoid
	self.activeEffects[player] = self.activeEffects[player] or {}
	self.activeEffects[player][name] = true
	if name == "Burning" then
		local fire = Instance.new("Fire")
		fire.Parent = character.HumanoidRootPart
		task.spawn(function()
			for _ = 1, seconds do
				task.wait(1)
				humanoid:TakeDamage(5)
			end
			fire:Destroy()
			self.activeEffects[player][name] = nil
		end)
	elseif name == "Haste" then
		humanoid.WalkSpeed = 24
		task.delay(seconds, function()
			humanoid.WalkSpeed = 16
			self.activeEffects[player][name] = nil
		end)
	end
	return true
end

function Effects:active(player)
	local names = {}
	for name in self.activeEffects[player] or {} do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return Effects
