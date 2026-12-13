local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local dash = ReplicatedStorage:WaitForChild("Dash")

ContextActionService:BindAction("Dash", function(_, inputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	dash:FireServer(Vector3.new(look.X, 0, look.Z))
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
