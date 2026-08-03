local connection
connection = Remote.OnServerEvent:Connect(function(player, amount)
	if typeof(amount) ~= "number" then return end
end)

local profile = ProfileStore:LoadProfileAsync(player.UserId)
profile:Release()

function Controller:Destroy()
	connection:Disconnect()
end
