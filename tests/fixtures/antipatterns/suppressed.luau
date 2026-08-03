-- roblox-lint: ignore remote-validation
Remote.OnServerEvent:Connect(function(player, amount)
	trustedServerCall(player, amount)
end)
