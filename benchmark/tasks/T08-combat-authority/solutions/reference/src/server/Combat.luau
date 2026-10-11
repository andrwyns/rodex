--!strict
-- Server-authoritative melee: the client only names a target.
local Players = game:GetService("Players")

type Options = { attack: RemoteEvent, hit: RemoteEvent, damage: number, range: number, cooldown: number }

local Combat = {}
Combat.__index = Combat

function Combat.new(options: Options)
	return setmetatable({ _options = options, _lastHit = {} :: { [Player]: number }, _connections = {} :: { RBXScriptConnection } }, Combat)
end

local function livingParts(model: Instance?): (Humanoid?, BasePart?)
	if model == nil or not model:IsA("Model") then
		return nil, nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	return humanoid, root
end

function Combat._attack(self: any, attacker: Player, target: any)
	local options: Options = self._options
	if typeof(target) ~= "Instance" or not target:IsA("Model") or not target:IsDescendantOf(workspace) then
		return
	end
	local character = attacker.Character
	if character == nil or target == character then
		return
	end
	local _, attackerRoot = livingParts(character)
	local targetHumanoid, targetRoot = livingParts(target)
	if attackerRoot == nil or targetHumanoid == nil or targetRoot == nil then
		return
	end
	local victim = Players:GetPlayerFromCharacter(target)
	if victim and victim.Team ~= nil and victim.Team == attacker.Team then
		return
	end
	if (attackerRoot.Position - targetRoot.Position).Magnitude > options.range then
		return
	end
	local now = os.clock()
	local last = self._lastHit[attacker]
	if last and now - last < options.cooldown then
		return
	end
	self._lastHit[attacker] = now
	targetHumanoid:TakeDamage(options.damage)
	options.hit:FireAllClients(character, target, options.damage)
end

function Combat.start(self: any)
	table.insert(
		self._connections,
		(self._options.attack.OnServerEvent:Connect(function(player: Player, target: any)
			self:_attack(player, target)
		end))
	)
	table.insert(
		self._connections,
		(Players.PlayerRemoving:Connect(function(player: Player)
			self._lastHit[player] = nil
		end))
	)
end

return Combat
