--!nocheck
--[[
	Engine specs: run inside a real Roblox server (Open Cloud Luau execution
	or a Studio server) to check behavior the Lune harness only simulates.
	They write to a throwaway data store; run them only against a test
	experience, never a live game.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Test = require(script.Parent.Test)
local Validate = require(ReplicatedStorage.Shared.Validate)
local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local describe, it, expect = Test.describe, Test.it, Test.expect

describe("Engine: Validate with real datatypes", function()
	it("rejects NaN vectors and accepts finite ones", function()
		local vector = Validate.vector3({ maxMagnitude = 100 })
		expect(vector(Vector3.new(1, 2, 3))).toBe(true)
		expect((vector(Vector3.new(0 / 0, 0, 0)))).toBe(false)
		expect((vector(CFrame.new()))).toBe(false)
	end)

	it("checks Instance class and DataModel membership", function()
		local part = Instance.new("Part")
		local check = Validate.instance("BasePart", { descendantOf = workspace })
		expect((check(part))).toBe(false)
		part.Parent = workspace
		expect(check(part)).toBe(true)
		part:Destroy()
		expect((check(part))).toBe(false)
	end)
end)

describe("Engine: RateLimiter with os.clock", function()
	it("refills over real time", function()
		local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 10 })
		expect(limiter:consume("k")).toBe(true)
		expect(limiter:consume("k")).toBe(false)
		task.wait(0.25)
		expect(limiter:consume("k")).toBe(true)
	end)
end)

describe("Engine: DataStore assumptions used by the harness", function()
	local store = DataStoreService:GetDataStore("RodexbotEngineTest")
	local key = "k_" .. HttpService:GenerateGUID(false)

	it("cancels the write when the transform returns nil", function()
		store:SetAsync(key, { n = 1 })
		store:UpdateAsync(key, function()
			return nil
		end)
		expect(store:GetAsync(key).n).toBe(1)
	end)

	it("rejects a transform that yields", function()
		local ok = pcall(function()
			store:UpdateAsync(key, function(value)
				task.wait(0.1)
				return value
			end)
		end)
		expect(ok).toBe(false)
	end)

	it("round-trips user IDs returned by the transform", function()
		local _, info = store:UpdateAsync(key, function(value)
			value.n += 1
			return value, { 123 }
		end)
		expect(info:GetUserIds()[1]).toBe(123)
		store:RemoveAsync(key)
	end)
end)
