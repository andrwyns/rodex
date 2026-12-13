--!strict

export type Options = {
	tiers: number,
	targetFrameTime: number,
	initialTier: number?,
	window: number?,
	downgradeRatio: number?,
	upgradeRatio: number?,
	slowRatio: number?,
	maxSlowShare: number?,
	downgradeAfter: number?,
	upgradeAfter: number?,
	maxUpgradeAfter: number?,
	maxSample: number?,
	onChanged: ((tier: number, previous: number) -> ())?,
}

type Fields = {
	_tiers: number,
	_tier: number,
	_ceiling: number,
	_window: number,
	_downgradeAbove: number,
	_upgradeAtOrBelow: number,
	_slowAbove: number,
	_maxSlowShare: number,
	_downgradeAfter: number,
	_upgradeBase: number,
	_upgradeNeed: number,
	_maxUpgradeAfter: number,
	_maxSample: number,
	_onChanged: ((tier: number, previous: number) -> ())?,
	_time: number,
	_frames: number,
	_slow: number,
	_bad: number,
	_good: number,
	_sinceUpgrade: number?,
}

local QualityGovernor = {}
QualityGovernor.__index = QualityGovernor

export type QualityGovernor = typeof(setmetatable({} :: Fields, QualityGovernor))

local function positive(value: number, name: string): number
	assert(value == value and value > 0 and value < math.huge, name .. " must be a positive finite number")
	return value
end

local function count(value: number, name: string): number
	assert(value >= 1 and value % 1 == 0, name .. " must be a positive integer")
	return value
end

function QualityGovernor.new(options: Options): QualityGovernor
	local tiers = count(options.tiers, "tiers")
	assert(tiers >= 2, "tiers must be at least 2")
	local target = positive(options.targetFrameTime, "targetFrameTime")
	local initial = options.initialTier or tiers
	assert(initial >= 1 and initial <= tiers and initial % 1 == 0, "initialTier must be a tier")
	local downgradeRatio = positive(options.downgradeRatio or 1.2, "downgradeRatio")
	local upgradeRatio = positive(options.upgradeRatio or 1.05, "upgradeRatio")
	assert(upgradeRatio < downgradeRatio, "upgradeRatio must be below downgradeRatio")
	local upgradeAfter = count(options.upgradeAfter or 10, "upgradeAfter")
	local downgradeAfter = count(options.downgradeAfter or 2, "downgradeAfter")
	assert(upgradeAfter > downgradeAfter, "upgrades must need more windows than downgrades")
	local maxUpgradeAfter = count(options.maxUpgradeAfter or upgradeAfter * 8, "maxUpgradeAfter")
	assert(maxUpgradeAfter >= upgradeAfter, "maxUpgradeAfter must be at least upgradeAfter")
	local maxSlowShare = options.maxSlowShare or 0.1
	assert(maxSlowShare > 0 and maxSlowShare < 1, "maxSlowShare must be between 0 and 1")
	return setmetatable({
		_tiers = tiers,
		_tier = initial,
		_ceiling = tiers,
		_window = positive(options.window or 0.5, "window"),
		_downgradeAbove = target * downgradeRatio,
		_upgradeAtOrBelow = target * upgradeRatio,
		_slowAbove = target * positive(options.slowRatio or 1.5, "slowRatio"),
		_maxSlowShare = maxSlowShare,
		_downgradeAfter = downgradeAfter,
		_upgradeBase = upgradeAfter,
		_upgradeNeed = upgradeAfter,
		_maxUpgradeAfter = maxUpgradeAfter,
		_maxSample = positive(options.maxSample or 1, "maxSample"),
		_onChanged = options.onChanged,
		_time = 0,
		_frames = 0,
		_slow = 0,
		_bad = 0,
		_good = 0,
		_sinceUpgrade = nil :: number?,
	}, QualityGovernor)
end

local function clearWindow(self: QualityGovernor)
	self._time = 0
	self._frames = 0
	self._slow = 0
end

local function change(self: QualityGovernor, tier: number)
	local previous = self._tier
	self._bad = 0
	self._good = 0
	if tier == previous then
		return
	end
	self._tier = tier
	local onChanged = self._onChanged
	if onChanged ~= nil then
		onChanged(tier, previous)
	end
end

local function evaluate(self: QualityGovernor)
	local average = self._time / self._frames
	local slowShare = self._slow / self._frames
	clearWindow(self)
	local since = self._sinceUpgrade
	if since ~= nil then
		since += 1
		if since > self._upgradeNeed then
			self._sinceUpgrade = nil
			self._upgradeNeed = self._upgradeBase
		else
			self._sinceUpgrade = since
		end
	end
	if average > self._downgradeAbove or slowShare > self._maxSlowShare then
		self._good = 0
		self._bad += 1
		if self._bad >= self._downgradeAfter and self._tier > 1 then
			if self._sinceUpgrade ~= nil then
				self._upgradeNeed = math.min(self._upgradeNeed * 2, self._maxUpgradeAfter)
				self._sinceUpgrade = nil
			end
			change(self, self._tier - 1)
		end
	elseif average <= self._upgradeAtOrBelow and slowShare == 0 then
		self._bad = 0
		self._good += 1
		if self._good >= self._upgradeNeed and self._tier < self._ceiling then
			change(self, self._tier + 1)
			self._sinceUpgrade = 0
		end
	else
		self._bad = 0
		self._good = 0
	end
end

function QualityGovernor.sample(self: QualityGovernor, frameTime: number): number
	if frameTime ~= frameTime or frameTime <= 0 then
		return self._tier
	end
	if frameTime > self._maxSample then
		clearWindow(self)
		return self._tier
	end
	self._time += frameTime
	self._frames += 1
	if frameTime > self._slowAbove then
		self._slow += 1
	end
	if self._time >= self._window then
		evaluate(self)
	end
	return self._tier
end

function QualityGovernor.tier(self: QualityGovernor): number
	return self._tier
end

function QualityGovernor.pick<T>(self: QualityGovernor, values: { T }): T
	assert(#values == self._tiers, "pick needs one value per tier")
	return values[self._tier]
end

function QualityGovernor.setCeiling(self: QualityGovernor, ceiling: number)
	assert(ceiling >= 1 and ceiling <= self._tiers and ceiling % 1 == 0, "ceiling must be a tier")
	self._ceiling = ceiling
	if self._tier > ceiling then
		change(self, ceiling)
	end
end

function QualityGovernor.setTier(self: QualityGovernor, tier: number)
	assert(tier >= 1 and tier <= self._tiers and tier % 1 == 0, "tier must be a tier")
	self._sinceUpgrade = nil
	self._upgradeNeed = self._upgradeBase
	clearWindow(self)
	change(self, math.min(tier, self._ceiling))
end

function QualityGovernor.reset(self: QualityGovernor)
	clearWindow(self)
	self._bad = 0
	self._good = 0
end

function QualityGovernor.bind(self: QualityGovernor, signal: RBXScriptSignal): RBXScriptConnection
	return signal:Connect(function(deltaTime: number)
		self:sample(deltaTime)
	end)
end

return QualityGovernor
