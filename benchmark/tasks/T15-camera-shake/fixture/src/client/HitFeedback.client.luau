local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShake = require(script.Parent:WaitForChild("CameraShake"))

local hitConfirmed = ReplicatedStorage:WaitForChild("HitConfirmed") :: RemoteEvent

local shake = CameraShake.new({
	camera = workspace.CurrentCamera,
	maxOffset = 0.35,
	maxAngle = math.rad(1.5),
	decayPerSecond = 1.6,
})
shake:start()

hitConfirmed.OnClientEvent:Connect(function(heavy: boolean)
	shake:addTrauma(if heavy then 0.6 else 0.3)
end)
