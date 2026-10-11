--!strict
--[[
	RemoteGuard: one entry point for every client request.

	For each remote it enforces, in order:
	  1. a per-player token-bucket rate limit (cheapest check first),
	  2. argument shape and count via Validate validators,
	  3. an optional contextual `allow` check (ownership, range, cooldown,
	     permissions) against server-owned state,
	and only then calls the handler. RemoteFunction handlers run inside pcall,
	so a server error never leaks a stack trace to the client; the client
	receives `false, "rejected"` or `false, "error"` instead.

		local guard = RemoteGuard.new()
		guard:onEvent(remotes.EquipItem, {
			args = { Validate.string({ maxLength = 32, pattern = "^[%w_]+$" }) },
			rate = { capacity = 5, refillPerSecond = 2 },
			allow = function(player, itemId) return ownsItem(player, itemId) end,
		}, equipItem)

	Violations are reported through `onViolation` (default: a throttled warn).
	The guard never kicks on its own: lag and legitimate double-clicks also
	trip limits, so escalation belongs to game-specific policy.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Validate = require(ReplicatedStorage.Shared.Validate)

export type Spec = {
	args: { Validate.Validator },
	rate: { capacity: number, refillPerSecond: number }?,
	allow: ((player: Player, ...any) -> (boolean, string?))?,
}

export type Options = {
	onViolation: ((player: Player, remoteName: string, reason: string) -> ())?,
	defaultRate: { capacity: number, refillPerSecond: number }?,
}

local DEFAULT_RATE = { capacity = 10, refillPerSecond = 5 }
local WARN_INTERVAL = 10

local RemoteGuard = {}
RemoteGuard.__index = RemoteGuard

export type RemoteGuard = typeof(setmetatable(
	{} :: {
		_limiters: { any },
		_connections: { RBXScriptConnection },
		_functions: { RemoteFunction },
		_onViolation: (player: Player, remoteName: string, reason: string) -> (),
		_defaultRate: { capacity: number, refillPerSecond: number },
		violations: { [Player]: number },
	},
	RemoteGuard
))

function RemoteGuard.new(options: Options?): RemoteGuard
	local opts: Options = options or {}
	local lastWarn: { [Player]: number } = {}
	local self = setmetatable({
		_limiters = {},
		_connections = {},
		_functions = {},
		_defaultRate = opts.defaultRate or DEFAULT_RATE,
		_onViolation = opts.onViolation or function(player: Player, remoteName: string, reason: string)
			local now = os.clock()
			if (lastWarn[player] or -math.huge) + WARN_INTERVAL <= now then
				lastWarn[player] = now
				warn(string.format("[RemoteGuard] %s (%d) %s: %s", player.Name, player.UserId, remoteName, reason))
			end
		end,
		violations = {},
	}, RemoteGuard)
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		for _, limiter: any in self._limiters do
			limiter:remove(player)
		end
		self.violations[player] = nil
		lastWarn[player] = nil
	end)))
	return self
end

-- Returns true when the request may proceed.
function RemoteGuard._admit(
	self: RemoteGuard,
	remoteName: string,
	limiter,
	check,
	spec: Spec,
	player: Player,
	...
): boolean
	local reason: string?
	if player.Parent ~= Players then
		return false
	end
	if not limiter:consume(player) then
		reason = "rate limited"
	else
		local ok, why = check(...)
		if not ok then
			reason = why or "invalid arguments"
		elseif spec.allow then
			local allowed, denial = spec.allow(player, ...)
			if not allowed then
				reason = denial or "not allowed"
			end
		end
	end
	if reason then
		self.violations[player] = (self.violations[player] or 0) + 1
		self._onViolation(player, remoteName, reason)
		return false
	end
	return true
end

function RemoteGuard.onEvent(
	self: RemoteGuard,
	remote: RemoteEvent | UnreliableRemoteEvent,
	spec: Spec,
	handler: (player: Player, ...any) -> ()
): RBXScriptConnection
	local limiter = RateLimiter.new(spec.rate or self._defaultRate)
	table.insert(self._limiters, limiter)
	local check = Validate.args(spec.args)
	local name = remote.Name
	local connection = (remote :: any).OnServerEvent:Connect(function(player: Player, ...)
		if self:_admit(name, limiter, check, spec, player, ...) then
			handler(player, ...)
		end
	end)
	table.insert(self._connections, connection)
	return connection
end

function RemoteGuard.onInvoke(
	self: RemoteGuard,
	remote: RemoteFunction,
	spec: Spec,
	handler: (player: Player, ...any) -> ...any
)
	local limiter = RateLimiter.new(spec.rate or self._defaultRate)
	table.insert(self._limiters, limiter)
	local check = Validate.args(spec.args)
	local name = remote.Name
	remote.OnServerInvoke = function(player: Player, ...)
		if not self:_admit(name, limiter, check, spec, player, ...) then
			return false, "rejected"
		end
		local results = table.pack(pcall(handler, player, ...))
		if not results[1] then
			warn(string.format("[RemoteGuard] %s handler error: %s", name, tostring(results[2])))
			return false, "error"
		end
		return true, table.unpack(results, 2, results.n)
	end
	table.insert(self._functions, remote)
end

function RemoteGuard.destroy(self: RemoteGuard)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	for _, remote in self._functions do
		remote.OnServerInvoke = nil
	end
	table.clear(self._connections)
	table.clear(self._functions)
	table.clear(self._limiters)
	table.clear(self.violations)
end

return RemoteGuard
