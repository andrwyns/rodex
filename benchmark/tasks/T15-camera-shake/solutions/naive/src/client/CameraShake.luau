local RunService = game:GetService("RunService")

local CameraShake = {}
CameraShake.__index = CameraShake

function CameraShake.new(options)
	local self = setmetatable({}, CameraShake)
	self.camera = options.camera
	self.maxOffset = options.maxOffset
	self.maxAngle = options.maxAngle
	self.decayPerSecond = options.decayPerSecond
	self.random = options.random or Random.new()
	self.trauma = 0
	return self
end

function CameraShake:getTrauma()
	return self.trauma
end

function CameraShake:addTrauma(amount)
	if typeof(amount) ~= "number" then
		return
	end
	self.trauma = math.clamp(self.trauma + amount, 0, 1)
end

function CameraShake:start()
	self.connection = RunService.RenderStepped:Connect(function(dt)
		if self.trauma <= 0 then
			return
		end
		local shake = self.trauma * self.trauma
		local offset = self.random:NextUnitVector() * self.random:NextNumber() * self.maxOffset * shake
		local rx = self.random:NextNumber(-1, 1) * self.maxAngle * shake
		local ry = self.random:NextNumber(-1, 1) * self.maxAngle * shake
		local rz = self.random:NextNumber(-1, 1) * self.maxAngle * shake
		self.camera.CFrame = self.camera.CFrame * CFrame.new(offset) * CFrame.Angles(rx, ry, rz)
		self.trauma = math.max(0, self.trauma - self.decayPerSecond * dt)
	end)
end

function CameraShake:stop()
	self.trauma = 0
end

function CameraShake:destroy()
	self:stop()
end

return CameraShake
