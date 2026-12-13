--!strict

export type GroupOptions = {
	group: string?,
}

export type AbbreviateOptions = {
	digits: number?,
	from: number?,
	suffixes: { string }?,
	decimal: string?,
	group: string?,
	trim: boolean?,
}

export type DurationOptions = {
	round: ("up" | "down")?,
}

local NumberFormat = {}

NumberFormat.SUFFIXES = table.freeze({ "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" })

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function wholeDigits(value: number): string
	return string.format("%.0f", math.floor(math.abs(value)))
end

local function sign(value: number, digits: string): string
	return if value < 0 and digits:find("[1-9]") then "-" else ""
end

local function grouped(digits: string, separator: string): string
	if separator == "" or #digits <= 3 then
		return digits
	end
	local head = #digits % 3
	local parts = {}
	if head > 0 then
		table.insert(parts, digits:sub(1, head))
	end
	for start = head + 1, #digits, 3 do
		table.insert(parts, digits:sub(start, start + 2))
	end
	return table.concat(parts, separator)
end

function NumberFormat.group(value: number, options: GroupOptions?): string
	assert(type(value) == "number" and finite(value), "value must be a finite number")
	local digits = wholeDigits(value)
	return sign(value, digits) .. grouped(digits, if options and options.group ~= nil then options.group else ",")
end

function NumberFormat.abbreviate(value: number, options: AbbreviateOptions?): string
	assert(type(value) == "number" and finite(value), "value must be a finite number")
	local settings: AbbreviateOptions = options or {}
	local significant = settings.digits or 3
	assert(significant == math.floor(significant) and significant >= 1 and significant <= 15, "digits must be 1 to 15")
	local from = settings.from or 1000
	assert(finite(from) and from >= 0, "from must be a finite non-negative number")
	local suffixes = settings.suffixes or NumberFormat.SUFFIXES
	local decimal = settings.decimal or "."
	local separator = if settings.group ~= nil then settings.group else ","
	local digits = wholeDigits(value)
	local prefix = sign(value, digits)
	local tier = (#digits - 1) // 3
	if math.abs(value) < from or tier == 0 then
		return prefix .. grouped(digits, separator)
	end
	if tier > #suffixes then
		local mantissa = digits:sub(2, significant)
		if settings.trim ~= false then
			mantissa = mantissa:gsub("0+$", "")
		end
		return prefix
			.. digits:sub(1, 1)
			.. (if mantissa ~= "" then decimal .. mantissa else "")
			.. "e"
			.. tostring(#digits - 1)
	end
	local whole = #digits - tier * 3
	local fraction = digits:sub(whole + 1, math.max(significant, whole))
	if settings.trim ~= false then
		fraction = fraction:gsub("0+$", "")
	end
	return prefix .. digits:sub(1, whole) .. (if fraction ~= "" then decimal .. fraction else "") .. suffixes[tier]
end

function NumberFormat.duration(seconds: number, options: DurationOptions?): string
	assert(type(seconds) == "number" and finite(seconds), "seconds must be a finite number")
	local round = if options and options.round then options.round else "up"
	assert(round == "up" or round == "down", "round must be up or down")
	local total = math.max(0, if round == "up" then math.ceil(seconds) else math.floor(seconds))
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local rest = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, rest)
	end
	return string.format("%d:%02d", minutes, rest)
end

return NumberFormat
