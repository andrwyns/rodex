--!strict

export type StateDef = {
	enter: ((context: any, from: string?) -> ())?,
	exit: ((context: any, to: string) -> ())?,
	update: ((context: any, dt: number, elapsed: number) -> string?)?,
}

local StateMachine = {}
StateMachine.__index = StateMachine

export type StateMachine = typeof(setmetatable(
	{} :: {
		state: string,
		elapsed: number,
		context: any,
		onChanged: ((to: string, from: string?) -> ())?,
		_states: { [string]: StateDef },
		_transitioning: boolean,
		_queued: string?,
	},
	StateMachine
))

function StateMachine.new(states: { [string]: StateDef }, initial: string, context: any?): StateMachine
	assert(states[initial], "unknown initial state " .. tostring(initial))
	local self = setmetatable({
		state = "",
		elapsed = 0,
		context = context,
		onChanged = nil :: ((to: string, from: string?) -> ())?,
		_states = states,
		_transitioning = false,
		_queued = nil :: string?,
	}, StateMachine) :: StateMachine
	self:_enter(initial, nil)
	return self
end

function StateMachine._enter(self: StateMachine, name: string, from: string?)
	self._transitioning = true
	if from ~= nil then
		local exit = self._states[from].exit
		if exit then
			exit(self.context, name)
		end
	end
	self.state = name
	self.elapsed = 0
	local enter = self._states[name].enter
	if enter then
		enter(self.context, from)
	end
	self._transitioning = false
	if self.onChanged then
		self.onChanged(name, from)
	end
	local queued = self._queued
	if queued ~= nil then
		self._queued = nil
		self:transition(queued)
	end
end

function StateMachine.transition(self: StateMachine, name: string)
	assert(self._states[name], "unknown state " .. tostring(name))
	if self._transitioning then
		self._queued = name
		return
	end
	self:_enter(name, self.state)
end

function StateMachine.update(self: StateMachine, dt: number)
	self.elapsed += dt
	local update = self._states[self.state].update
	if update then
		local nextState = update(self.context, dt, self.elapsed)
		if nextState ~= nil and nextState ~= self.state then
			self:transition(nextState)
		end
	end
end

return StateMachine
