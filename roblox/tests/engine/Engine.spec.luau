--!nocheck

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Test = require(script.Parent.Test)
local Validate = require(ReplicatedStorage.Shared.Validate)
local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Cleanup = require(ReplicatedStorage.Shared.Cleanup)
local PositionHistory = require(ReplicatedStorage.Shared.PositionHistory)
local CombatHitbox = require(game:GetService("ServerScriptService").Server.CombatHitbox)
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
	local store = DataStoreService:GetDataStore("RodexEngineTest")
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

describe("Engine: lifecycle and combat queries", function()
	it("releases real connections, instances and pending threads", function()
		local cleanup = Cleanup.new()
		local event = cleanup:add(Instance.new("BindableEvent"))
		local fired = 0
		local connection = cleanup:connect(event.Event, function()
			fired += 1
		end)
		local ran = false
		cleanup:add(task.delay(0.1, function()
			ran = true
		end))
		cleanup:destroy()
		event:Fire()
		task.wait(0.2)
		expect(connection.Connected).toBe(false)
		expect(fired).toBe(0)
		expect(ran).toBe(false)
	end)

	it("finds a humanoid model in front with GetPartBoundsInBox and skips the attacker", function()
		local function dummy(name, cframe)
			local model = Instance.new("Model")
			model.Name = name
			local root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Anchored = true
			root.Size = Vector3.new(2, 2, 1)
			root.CFrame = cframe
			root.Parent = model
			Instance.new("Humanoid").Parent = model
			model.PrimaryPart = root
			model.Parent = workspace
			return model
		end
		local attacker = dummy("Attacker", CFrame.new(500, 50, 500))
		local front = dummy("Front", CFrame.new(500, 50, 497))
		local behind = dummy("Behind", CFrame.new(500, 50, 504))
		local hits =
			CombatHitbox.query(attacker.PrimaryPart.CFrame * CFrame.new(0, 0, -3), Vector3.new(4, 5, 4), { attacker })
		expect(#hits).toBe(1)
		expect(hits[1]).toBe(front)
		for _, model in { attacker, front, behind } do
			model:Destroy()
		end
	end)

	it("interpolates CFrames with the engine's Lerp", function()
		local history = PositionHistory.new({ retention = 1 })
		history:push("k", 1, CFrame.new(0, 0, 0))
		history:push("k", 2, CFrame.new(10, 0, 0))
		expect(math.abs(history:at("k", 1.5).Position.X - 5) < 1e-4).toBe(true)
	end)
end)
