--!strict

export type Request = {
	text: string,
	key: string?,
	priority: number?,
	duration: number?,
	data: any?,
}

export type Toast = {
	id: number,
	key: string?,
	text: string,
	priority: number,
	duration: number,
	count: number,
	data: any?,
	queuedAt: number,
	shownAt: number?,
	expiresAt: number?,
}

export type Options = {
	maxVisible: number?,
	maxQueued: number?,
	duration: number?,
}

export type Changes = { shown: { Toast }, hidden: { Toast }, updated: { Toast } }

local ToastQueue = {}
ToastQueue.__index = ToastQueue

export type Queue = typeof(setmetatable(
	{} :: {
		maxVisible: number,
		maxQueued: number,
		duration: number,
		_visible: { Toast },
		_waiting: { Toast },
		_nextId: number,
		_updated: { Toast },
	},
	ToastQueue
))

local function positive(value: number, name: string): number
	assert(type(value) == "number" and value == value and value > 0, name .. " must be a positive number")
	return value
end

local function whole(value: number, name: string): number
	assert(
		type(value) == "number" and value >= 1 and value == math.floor(value),
		name .. " must be a whole number >= 1"
	)
	return value
end

function ToastQueue.new(options: Options?): Queue
	local settings: Options = options or {}
	return setmetatable({
		maxVisible = whole(settings.maxVisible or 3, "maxVisible"),
		maxQueued = whole(settings.maxQueued or 20, "maxQueued"),
		duration = positive(settings.duration or 4, "duration"),
		_visible = {},
		_waiting = {},
		_nextId = 0,
		_updated = {},
	}, ToastQueue)
end

local function before(a: Toast, b: Toast): boolean
	if a.priority ~= b.priority then
		return a.priority > b.priority
	end
	return a.id < b.id
end

local function find(list: { Toast }, key: string): Toast?
	for _, toast in list do
		if toast.key == key then
			return toast
		end
	end
	return nil
end

function ToastQueue.push(self: Queue, request: Request, now: number): number?
	assert(type(request.text) == "string", "toast text must be a string")
	local key = request.key
	if key ~= nil then
		local shown = find(self._visible, key)
		if shown then
			shown.count += 1
			shown.text = request.text
			shown.data = request.data
			shown.expiresAt = now + shown.duration
			table.insert(self._updated, shown)
			return shown.id
		end
		local waiting = find(self._waiting, key)
		if waiting then
			waiting.count += 1
			waiting.text = request.text
			waiting.data = request.data
			return waiting.id
		end
	end
	self._nextId += 1
	local toast: Toast = {
		id = self._nextId,
		key = key,
		text = request.text,
		priority = request.priority or 0,
		duration = positive(request.duration or self.duration, "duration"),
		count = 1,
		data = request.data,
		queuedAt = now,
	}
	table.insert(self._waiting, toast)
	table.sort(self._waiting, before)
	if #self._waiting > self.maxQueued then
		local lowest = 1
		for index, candidate in self._waiting do
			local current = self._waiting[lowest]
			if
				candidate.priority < current.priority
				or (candidate.priority == current.priority and candidate.id < current.id)
			then
				lowest = index
			end
		end
		local dropped = table.remove(self._waiting, lowest)
		if dropped == toast then
			return nil
		end
	end
	return toast.id
end

function ToastQueue.dismiss(self: Queue, id: number, now: number): boolean
	for _, toast in self._visible do
		if toast.id == id then
			toast.expiresAt = now
			return true
		end
	end
	for index, toast in self._waiting do
		if toast.id == id then
			table.remove(self._waiting, index)
			return true
		end
	end
	return false
end

function ToastQueue.update(self: Queue, now: number): Changes
	local hidden: { Toast } = {}
	local index = 1
	while index <= #self._visible do
		local toast = self._visible[index]
		if toast.expiresAt and toast.expiresAt <= now then
			table.remove(self._visible, index)
			table.insert(hidden, toast)
		else
			index += 1
		end
	end
	local shown: { Toast } = {}
	while #self._visible < self.maxVisible and #self._waiting > 0 do
		local toast = table.remove(self._waiting, 1) :: Toast
		toast.shownAt = now
		toast.expiresAt = now + toast.duration
		table.insert(self._visible, toast)
		table.insert(shown, toast)
	end
	local updated: { Toast } = {}
	for _, toast in self._updated do
		if table.find(self._visible, toast) and not table.find(shown, toast) and not table.find(updated, toast) then
			table.insert(updated, toast)
		end
	end
	table.clear(self._updated)
	return { shown = shown, hidden = hidden, updated = updated }
end

function ToastQueue.visible(self: Queue): { Toast }
	return table.clone(self._visible)
end

function ToastQueue.waiting(self: Queue): number
	return #self._waiting
end

function ToastQueue.nextChange(self: Queue): number?
	local soonest: number? = nil
	for _, toast in self._visible do
		local expires = toast.expiresAt
		if expires and (soonest == nil or expires < soonest) then
			soonest = expires
		end
	end
	return soonest
end

function ToastQueue.clear(self: Queue): { Toast }
	local removed = table.clone(self._visible)
	table.clear(self._visible)
	table.clear(self._waiting)
	table.clear(self._updated)
	return removed
end

return ToastQueue
