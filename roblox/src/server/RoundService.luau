--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StateMachine = require(ReplicatedStorage.Shared.StateMachine)

export type EndReason = "lastStanding" | "timeout" | "empty"

export type Options = {
	minPlayers: number,
	intermission: number,
	roundLength: number,
	results: number,
	isEligible: ((player: Player) -> boolean)?,
	lastStanding: boolean?,
	timeoutWinners: ("survivors" | "none")?,
	onRoundStart: ((participants: { Player }, roundId: number) -> ())?,
	onRoundEnd: ((winners: { Player }, reason: EndReason, roundId: number) -> ())?,
	publish: Instance?,
	clock: (() -> number)?,
}

local RoundService = {}
RoundService.__index = RoundService

export type RoundService = typeof(setmetatable(
	{} :: {
		roundId: number,
		_options: Options,
		_clock: () -> number,
		_publish: Instance,
		_alive: { [Player]: boolean },
		_winners: { Player },
		_reason: EndReason,
		_endsAt: number,
		_machine: any,
		_connections: { RBXScriptConnection },
	},
	RoundService
))

local function safeCall(label: string, callback: any, ...: any)
	if callback == nil then
		return
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn("RoundService " .. label .. " failed: " .. tostring(err))
	end
end

function RoundService.new(options: Options): RoundService
	assert(options.minPlayers >= 1, "minPlayers must be at least 1")
	for _, field in { "intermission", "roundLength", "results" } do
		local value = (options :: any)[field]
		assert(type(value) == "number" and value >= 0 and value == value, field .. " must be a non-negative number")
	end
	local self = setmetatable({
		roundId = 0,
		_options = options,
		_clock = (options.clock or function(): number
			return workspace:GetServerTimeNow()
		end) :: () -> number,
		_publish = options.publish or ReplicatedStorage,
		_alive = {},
		_winners = {},
		_reason = "timeout" :: EndReason,
		_endsAt = 0,
		_machine = nil :: any,
		_connections = {},
	}, RoundService)

	local function enter(state: string, duration: number?)
		self._endsAt = if duration then self._clock() + duration else 0
		self._publish:SetAttribute("RoundId", self.roundId)
		self._publish:SetAttribute("RoundEndsAt", self._endsAt)
		self._publish:SetAttribute("RoundState", state)
	end

	local function due(): boolean
		return self._clock() >= self._endsAt
	end

	self._machine = StateMachine.new({
		Waiting = {
			enter = function()
				enter("Waiting", nil)
			end,
			update = function(): string?
				return if #self:eligiblePlayers() >= options.minPlayers then "Intermission" else nil
			end,
		},
		Intermission = {
			enter = function()
				enter("Intermission", options.intermission)
			end,
			update = function(): string?
				if #self:eligiblePlayers() < options.minPlayers then
					return "Waiting"
				end
				return if due() then "Playing" else nil
			end,
		},
		Playing = {
			enter = function()
				self.roundId += 1
				table.clear(self._alive)
				local participants = self:eligiblePlayers()
				for _, player in participants do
					self._alive[player] = true
				end
				enter("Playing", options.roundLength)
				safeCall("onRoundStart", options.onRoundStart, participants, self.roundId)
			end,
			update = function(): string?
				local alive = self:alive()
				local lastStanding = if options.lastStanding == nil
					then options.minPlayers > 1
					else options.lastStanding
				if #alive == 0 then
					self._winners, self._reason = {}, "empty"
				elseif lastStanding and #alive <= 1 then
					self._winners, self._reason = alive, "lastStanding"
				elseif due() then
					self._winners = if options.timeoutWinners == "none" then {} else alive
					self._reason = "timeout"
				else
					return nil
				end
				return "Results"
			end,
		},
		Results = {
			enter = function()
				enter("Results", options.results)
				table.clear(self._alive)
				safeCall("onRoundEnd", options.onRoundEnd, table.clone(self._winners), self._reason, self.roundId)
			end,
			update = function(): string?
				return if due() then "Waiting" else nil
			end,
		},
	}, "Waiting", self)
	return self
end

function RoundService.eligiblePlayers(self: RoundService): { Player }
	local isEligible = self._options.isEligible
	local list = {}
	for _, player in Players:GetPlayers() do
		if isEligible == nil or isEligible(player) then
			table.insert(list, player)
		end
	end
	return list
end

function RoundService.alive(self: RoundService): { Player }
	local list = {}
	for player in self._alive do
		if player.Parent == Players then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a: Player, b: Player): boolean
		return a.UserId < b.UserId
	end)
	return list
end

function RoundService.isAlive(self: RoundService, player: Player): boolean
	return self._alive[player] == true and player.Parent == Players
end

function RoundService.eliminate(self: RoundService, player: Player)
	self._alive[player] = nil
end

function RoundService.state(self: RoundService): string
	return self._machine.state
end

function RoundService.endsAt(self: RoundService): number
	return self._endsAt
end

function RoundService.update(self: RoundService, dt: number)
	self._machine:update(dt)
end

function RoundService.start(self: RoundService): RoundService
	assert(#self._connections == 0, "RoundService already started")
	table.insert(self._connections, (RunService.Heartbeat:Connect(function(dt: number)
		self:update(dt)
	end)))
	table.insert(self._connections, (Players.PlayerRemoving:Connect(function(player: Player)
		self:eliminate(player)
	end)))
	return self
end

function RoundService.stop(self: RoundService)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return RoundService
