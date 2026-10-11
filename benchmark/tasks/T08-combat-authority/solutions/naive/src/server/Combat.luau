-- A typical first attempt: trusts the client's target and damage.
local Combat = {}
Combat.__index = Combat

function Combat.new(options)
	return setmetatable({ options = options }, Combat)
end

function Combat:start()
	self.options.attack.OnServerEvent:Connect(function(player, target, damage)
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		humanoid:TakeDamage(damage or self.options.damage)
		self.options.hit:FireAllClients(player.Character, target, damage or self.options.damage)
	end)
end

return Combat
