--!strict
--[[
	Validate: runtime checks for values that cross the client-server boundary.

	Luau type annotations are erased at runtime, so a RemoteEvent handler
	receives whatever an exploiting client sends. Each validator returns
	`true` or `false, reason`. Compose them per remote:

		local check = Validate.args({
			Validate.string({ maxLength = 32, pattern = "^[%w_]+$" }),
			Validate.integer({ min = 1, max = 99 }),
		})
		local ok, reason = check(itemId, quantity)

	Validation proves shape only. Ownership, range, cooldown and game state
	still need contextual checks against server-owned data.
]]

export type Validator = (value: any) -> (boolean, string?)

export type StringOptions = { minLength: number?, maxLength: number?, pattern: string? }
export type NumberOptions = { min: number?, max: number?, integer: boolean? }
export type RangeOptions = { min: number?, max: number? }
export type VectorOptions = { maxMagnitude: number? }
export type InstanceOptions = { descendantOf: Instance? }

local Validate = {}

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

function Validate.string(options: StringOptions?): Validator
	local opts: StringOptions = options or {}
	local minLength = opts.minLength or 0
	local maxLength = opts.maxLength or 200
	local pattern = opts.pattern
	return function(value)
		if type(value) ~= "string" then
			return false, "expected string, got " .. typeof(value)
		end
		-- Byte length first: utf8.len on a huge string is wasted work.
		if #value > maxLength * 4 then
			return false, "string too long"
		end
		local length = utf8.len(value)
		if length == nil then
			return false, "invalid UTF-8"
		end
		if length < minLength or length > maxLength then
			return false, string.format("string length %d outside [%d, %d]", length, minLength, maxLength)
		end
		if pattern and string.find(value, pattern) == nil then
			return false, "string does not match the allowed format"
		end
		return true, nil
	end
end

function Validate.number(options: NumberOptions?): Validator
	local opts: NumberOptions = options or {}
	return function(value)
		if type(value) ~= "number" then
			return false, "expected number, got " .. typeof(value)
		end
		if not isFinite(value) then
			return false, "number must be finite"
		end
		if opts.integer and value % 1 ~= 0 then
			return false, "expected integer"
		end
		if opts.min and value < opts.min then
			return false, "number below minimum"
		end
		if opts.max and value > opts.max then
			return false, "number above maximum"
		end
		return true, nil
	end
end

function Validate.integer(options: RangeOptions?): Validator
	local opts: RangeOptions = options or {}
	return Validate.number({ min = opts.min, max = opts.max, integer = true })
end

function Validate.boolean(): Validator
	return function(value)
		if type(value) ~= "boolean" then
			return false, "expected boolean, got " .. typeof(value)
		end
		return true, nil
	end
end

-- Membership in a fixed set of strings or numbers.
function Validate.oneOf(allowed: { any }): Validator
	local set = {}
	for _, item in allowed do
		set[item] = true
	end
	return function(value)
		if (type(value) ~= "string" and type(value) ~= "number") or set[value] == nil then
			return false, "value is not one of the allowed options"
		end
		return true, nil
	end
end

function Validate.vector3(options: VectorOptions?): Validator
	local opts: VectorOptions = options or {}
	return function(value)
		if typeof(value) ~= "Vector3" then
			return false, "expected Vector3, got " .. typeof(value)
		end
		if not (isFinite(value.X) and isFinite(value.Y) and isFinite(value.Z)) then
			return false, "Vector3 components must be finite"
		end
		if opts.maxMagnitude and value.Magnitude > opts.maxMagnitude then
			return false, "Vector3 magnitude above maximum"
		end
		return true, nil
	end
end

-- An Instance of `className` that is still in the DataModel and, optionally,
-- under `descendantOf` (for example workspace or a specific folder).
function Validate.instance(className: string, options: InstanceOptions?): Validator
	local opts: InstanceOptions = options or {}
	return function(value)
		if typeof(value) ~= "Instance" then
			return false, "expected Instance, got " .. typeof(value)
		end
		if not value:IsA(className) then
			return false, "expected " .. className
		end
		if value.Parent == nil then
			return false, "instance is not in the DataModel"
		end
		if opts.descendantOf and not value:IsDescendantOf(opts.descendantOf) then
			return false, "instance is outside the allowed container"
		end
		return true, nil
	end
end

function Validate.optional(validator: Validator): Validator
	return function(value)
		if value == nil then
			return true, nil
		end
		return validator(value)
	end
end

-- A sequential array with at most `maxLength` items, each valid.
function Validate.array(item: Validator, options: { maxLength: number? }?): Validator
	local maxLength = (options and options.maxLength) or 100
	return function(value)
		if type(value) ~= "table" then
			return false, "expected array, got " .. typeof(value)
		end
		local count = 0
		for key in value do
			count += 1
			if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or count > maxLength then
				return false, "expected a sequential array of at most " .. maxLength .. " items"
			end
		end
		if count ~= #value then
			return false, "array has holes"
		end
		for index, element in value do
			local ok, reason = item(element)
			if not ok then
				return false, string.format("item %d: %s", index :: number, tostring(reason or "invalid"))
			end
		end
		return true, nil
	end
end

-- A dictionary with exactly the declared fields (missing optional fields allowed).
function Validate.struct(fields: { [string]: Validator }): Validator
	return function(value)
		if type(value) ~= "table" then
			return false, "expected table, got " .. typeof(value)
		end
		for key in value do
			if type(key) ~= "string" or fields[key] == nil then
				return false, "unexpected field " .. tostring(key)
			end
		end
		for name, validator in fields do
			local ok, reason = validator(value[name])
			if not ok then
				return false, name .. ": " .. (reason or "invalid")
			end
		end
		return true, nil
	end
end

-- Validates a whole argument list, rejecting extra arguments.
function Validate.args(validators: { Validator }): (...any) -> (boolean, string?)
	local expected = #validators
	return function(...)
		local count = select("#", ...)
		if count > expected then
			return false, string.format("expected at most %d arguments, got %d", expected, count)
		end
		for index, validator in validators do
			local ok, reason = validator((select(index, ...)))
			if not ok then
				return false, string.format("argument %d: %s", index, reason or "invalid")
			end
		end
		return true, nil
	end
end

return Validate
