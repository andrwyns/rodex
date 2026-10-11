--!nocheck
-- Dependency-free test API with Jest-style names (describe/it/expect, with
-- `.never` for negation as in Jest-Lua). Pure Luau: it runs under Lune and
-- inside a Roblox server, so engine specs can use the same assertions.

local Test = {}

local root = { name = "", children = {}, tests = {}, beforeEach = {}, afterEach = {} }
local current = root

local function describe(name: string, body: () -> ())
	local suite = { name = name, children = {}, tests = {}, beforeEach = {}, afterEach = {}, parent = current }
	table.insert(current.children, suite)
	local previous = current
	current = suite
	body()
	current = previous
end

local function it(name: string, body: () -> ())
	table.insert(current.tests, { name = name, body = body })
end

local function beforeEach(body: () -> ())
	table.insert(current.beforeEach, body)
end

local function afterEach(body: () -> ())
	table.insert(current.afterEach, body)
end

local function render(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	elseif type(value) == "table" then
		local parts = {}
		local count = 0
		for key, item in value do
			count += 1
			if count > 8 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, tostring(key) .. "=" .. (if type(item) == "table" then "{...}" else tostring(item)))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return tostring(value)
end

local function deepEqual(left: any, right: any): boolean
	if left == right then
		return true
	end
	if type(left) ~= "table" or type(right) ~= "table" then
		return false
	end
	for key, value in left do
		if not deepEqual(value, right[key]) then
			return false
		end
	end
	for key in right do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function expect(actual: any)
	local function make(negated: boolean)
		local matchers = {}
		local function check(pass: boolean, message: string)
			if pass == negated then
				error((if negated then "Expected not: " else "Expected: ") .. message, 3)
			end
		end
		function matchers.toBe(expected)
			check(actual == expected, render(actual) .. " to be " .. render(expected))
		end
		function matchers.toEqual(expected)
			check(deepEqual(actual, expected), render(actual) .. " to deeply equal " .. render(expected))
		end
		function matchers.toBeNil()
			check(actual == nil, render(actual) .. " to be nil")
		end
		function matchers.toBeTruthy()
			check(not not actual, render(actual) .. " to be truthy")
		end
		function matchers.toBeFalsy()
			check(not actual, render(actual) .. " to be falsy")
		end
		function matchers.toBeGreaterThan(expected)
			check(actual > expected, render(actual) .. " > " .. render(expected))
		end
		function matchers.toBeGreaterThanOrEqual(expected)
			check(actual >= expected, render(actual) .. " >= " .. render(expected))
		end
		function matchers.toBeLessThan(expected)
			check(actual < expected, render(actual) .. " < " .. render(expected))
		end
		function matchers.toBeLessThanOrEqual(expected)
			check(actual <= expected, render(actual) .. " <= " .. render(expected))
		end
		function matchers.toBeCloseTo(expected, digits)
			local tolerance = 10 ^ -(digits or 2) / 2
			check(math.abs(actual - expected) < tolerance, render(actual) .. " close to " .. render(expected))
		end
		function matchers.toHaveLength(expected)
			check(#actual == expected, "length " .. tostring(#actual) .. " to be " .. tostring(expected))
		end
		function matchers.toContain(item)
			local found
			if type(actual) == "string" then
				found = string.find(actual, item, 1, true) ~= nil
			else
				found = table.find(actual, item) ~= nil
			end
			check(found, render(actual) .. " to contain " .. render(item))
		end
		function matchers.toMatch(pattern)
			check(
				type(actual) == "string" and string.find(actual, pattern) ~= nil,
				render(actual) .. " to match " .. pattern
			)
		end
		function matchers.toThrow(substring)
			assert(type(actual) == "function", "toThrow expects a function")
			local ok, err = pcall(actual)
			local pass = not ok and (substring == nil or string.find(tostring(err), substring, 1, true) ~= nil)
			check(
				pass,
				"function to throw"
					.. (if substring then " containing " .. render(substring) else "")
					.. (if ok then " (it returned)" else " (got " .. tostring(err) .. ")")
			)
		end
		return matchers
	end
	local positive = make(false)
	positive.never = make(true)
	return positive
end

Test.describe = describe
Test.it = it
Test.test = it
Test.beforeEach = beforeEach
Test.afterEach = afterEach
Test.expect = expect

-- Run every registered test. `filter(fullName)` may skip tests.
-- `classify(message)` lets the caller map errors to statuses.
function Test.run(options: any?): { any }
	options = options or {}
	local results = {}
	local function hooks(suite, field)
		local chain = {}
		local node = suite
		while node do
			table.insert(chain, 1, node[field])
			node = node.parent
		end
		local flat = {}
		for _, list in chain do
			for _, hook in list do
				table.insert(flat, hook)
			end
		end
		return flat
	end
	local function visit(suite, prefix)
		local suitePrefix = if suite.name ~= ""
			then (if prefix ~= "" then prefix .. " > " else "") .. suite.name
			else prefix
		for _, test in suite.tests do
			local fullName = (if suitePrefix ~= "" then suitePrefix .. " > " else "") .. test.name
			if options.filter == nil or options.filter(fullName) then
				local started = os.clock()
				local ok, err = pcall(function()
					for _, hook in hooks(suite, "beforeEach") do
						hook()
					end
					test.body()
				end)
				for _, hook in hooks(suite, "afterEach") do
					local hookOk, hookErr = pcall(hook)
					if ok and not hookOk then
						ok, err = false, hookErr
					end
				end
				local status = if ok then "pass" else "fail"
				if not ok and options.classify then
					status = options.classify(tostring(err)) or status
				end
				table.insert(results, {
					name = fullName,
					status = status,
					message = if ok then nil else tostring(err),
					seconds = os.clock() - started,
				})
			end
		end
		for _, child in suite.children do
			visit(child, suitePrefix)
		end
	end
	visit(root, "")
	return results
end

function Test.reset()
	root = { name = "", children = {}, tests = {}, beforeEach = {}, afterEach = {} }
	current = root
end

return Test
