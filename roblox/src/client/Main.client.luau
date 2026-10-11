--!strict
-- Client bootstrap. The client only requests actions and renders replies;
-- every outcome (ownership, coins, equipment) is decided on the server.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local equipItem = Remotes.get("EquipItem") :: RemoteEvent
local getSummary = Remotes.get("GetProfileSummary") :: RemoteFunction

local function refresh()
	local ok, accepted, summary = pcall(getSummary.InvokeServer, getSummary)
	if ok and accepted and summary then
		print(string.format("Coins: %d, equipped: %s", summary.coins, tostring(summary.equipped)))
	end
end

ContextActionService:BindAction("EquipSword", function(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		equipItem:FireServer("sword_basic")
		task.delay(0.5, refresh)
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.One, Enum.KeyCode.ButtonX)

refresh()
