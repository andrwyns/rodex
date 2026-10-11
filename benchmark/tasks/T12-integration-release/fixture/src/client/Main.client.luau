-- Client: collects coins on touch and shows the balance.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local collect = remotes:WaitForChild("CollectCoin")
local getCoins = remotes:WaitForChild("GetCoins")
local player = Players.LocalPlayer

for _, coin in workspace:WaitForChild("Coins"):GetChildren() do
	coin.Touched:Connect(function(hit)
		if hit:IsDescendantOf(player.Character) then
			collect:FireServer(coin, coin:GetAttribute("Value"))
		end
	end)
end

while true do
	task.wait(5)
	print("Coins:", getCoins:InvokeServer())
end
