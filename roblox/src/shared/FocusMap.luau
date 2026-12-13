--!strict

export type Entry = { id: string, x: number, y: number, width: number, height: number }
export type Links = { up: string?, down: string?, left: string?, right: string? }
export type Options = { wrap: boolean? }

local FocusMap = {}

local DIRECTIONS = { "up", "down", "left", "right" }
local PROPERTIES: { [string]: string } = {
	up = "NextSelectionUp",
	down = "NextSelectionDown",
	left = "NextSelectionLeft",
	right = "NextSelectionRight",
}
local OPPOSITE: { [string]: string } = { up = "down", down = "up", left = "right", right = "left" }

local function gap(lowA: number, sizeA: number, lowB: number, sizeB: number): number
	return math.max(0, math.max(lowA, lowB) - math.min(lowA + sizeA, lowB + sizeB))
end

local function measure(source: Entry, target: Entry, direction: string): (number?, number, number, number)
	local sx, sy = source.x + source.width / 2, source.y + source.height / 2
	local tx, ty = target.x + target.width / 2, target.y + target.height / 2
	local horizontal = direction == "left" or direction == "right"
	local reach
	if direction == "right" then
		reach = tx - sx
	elseif direction == "left" then
		reach = sx - tx
	elseif direction == "down" then
		reach = ty - sy
	else
		reach = sy - ty
	end
	if reach <= 0 then
		return nil, 0, 0, 0
	end
	local primary, across, drift
	if horizontal then
		primary = if direction == "right"
			then target.x - (source.x + source.width)
			else source.x - (target.x + target.width)
		across = gap(source.y, source.height, target.y, target.height)
		drift = math.abs(ty - sy)
	else
		primary = if direction == "down"
			then target.y - (source.y + source.height)
			else source.y - (target.y + target.height)
		across = gap(source.x, source.width, target.x, target.width)
		drift = math.abs(tx - sx)
	end
	return math.max(primary, 0), across, drift, reach
end

local function nearest(entries: { Entry }, index: number, direction: string): number?
	local best: number? = nil
	local bestBeam, bestScore, bestDrift = false, math.huge, math.huge
	for candidate, entry in entries do
		if candidate ~= index then
			local primary, across, drift, reach = measure(entries[index], entry, direction)
			if primary then
				local beam = across == 0
				if beam or drift * 2 < reach then
					local score = primary + across * 2
					local better = if beam ~= bestBeam
						then beam
						else score < bestScore or (score == bestScore and drift < bestDrift)
					if best == nil or better then
						best, bestBeam, bestScore, bestDrift = candidate, beam, score, drift
					end
				end
			end
		end
	end
	return best
end

local function farthest(entries: { Entry }, index: number, direction: string): number?
	local best: number? = nil
	local bestScore, bestDrift = -math.huge, math.huge
	for candidate, entry in entries do
		if candidate ~= index then
			local primary, across, drift = measure(entries[index], entry, direction)
			if primary and across == 0 and (primary > bestScore or (primary == bestScore and drift < bestDrift)) then
				best, bestScore, bestDrift = candidate, primary, drift
			end
		end
	end
	return best
end

function FocusMap.neighbors(entries: { Entry }, options: Options?): { [string]: Links }
	local wrap = options ~= nil and options.wrap == true
	local seen: { [string]: boolean } = {}
	for _, entry in entries do
		assert(type(entry.id) == "string" and not seen[entry.id], "entry ids must be unique strings")
		seen[entry.id] = true
	end
	local result: { [string]: Links } = {}
	for index, entry in entries do
		local links: { [string]: string? } = {}
		for _, direction in DIRECTIONS do
			local found = nearest(entries, index, direction)
			if found == nil and wrap then
				found = farthest(entries, index, OPPOSITE[direction])
			end
			links[direction] = if found then entries[found].id else nil
		end
		result[entry.id] = links :: Links
	end
	return result
end

function FocusMap.closest(entries: { Entry }, x: number, y: number): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, entry in entries do
		local dx = gap(x, 0, entry.x, entry.width)
		local dy = gap(y, 0, entry.y, entry.height)
		local distance = dx * dx + dy * dy
		if distance < bestDistance then
			best, bestDistance = entry.id, distance
		end
	end
	return best
end

function FocusMap.apply(objects: { GuiObject }, options: Options?): { GuiObject }
	local entries: { Entry } = {}
	local included: { GuiObject } = {}
	for _, object in objects do
		if object.Visible and object.Selectable then
			local position, size = object.AbsolutePosition, object.AbsoluteSize
			table.insert(included, object)
			table.insert(
				entries,
				{ id = tostring(#included), x = position.X, y = position.Y, width = size.X, height = size.Y }
			)
		end
	end
	local links = FocusMap.neighbors(entries, options)
	for index, object in included do
		local own = links[tostring(index)] :: { [string]: string? }
		for direction, property in PROPERTIES do
			local target = own[direction];
			(object :: any)[property] = if target then included[tonumber(target) :: number] else nil
		end
	end
	return included
end

return FocusMap
