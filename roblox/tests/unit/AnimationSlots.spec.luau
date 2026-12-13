--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local Signal = require("@harness/Signal")
local roblox = require("@lune/roblox")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function fakeAnimator(world)
	local animator = { loads = {}, tracks = {} }
	function animator:LoadAnimation(animation)
		table.insert(self.loads, animation.AnimationId)
		local track = {
			id = animation.AnimationId,
			IsPlaying = false,
			Looped = false,
			Priority = roblox.Enum.AnimationPriority.Core,
			calls = {},
			Stopped = Signal.new(world.scheduler, "Stopped"),
			markers = {},
		}
		function track:Play(fade, weight, speed)
			table.insert(self.calls, { "Play", fade, weight, speed })
			self.IsPlaying = true
		end
		function track:Stop(fade)
			table.insert(self.calls, { "Stop", fade })
			self.IsPlaying = false
			self.Stopped:Fire()
		end
		function track:AdjustWeight(weight, fade)
			table.insert(self.calls, { "AdjustWeight", weight, fade })
		end
		function track:AdjustSpeed(speed)
			table.insert(self.calls, { "AdjustSpeed", speed })
		end
		function track:GetMarkerReachedSignal(name)
			self.markers[name] = self.markers[name] or Signal.new(world.scheduler, name)
			return self.markers[name]
		end
		function track:finish()
			self.IsPlaying = false
			self.Stopped:Fire()
		end
		table.insert(self.tracks, track)
		return track
	end
	return animator
end

local function anim(id)
	return { AnimationId = "rbxassetid://" .. id }
end

local function setup(options)
	local world = World.new({ project = "roblox", isClient = true })
	local AnimationSlots = world:require("ReplicatedStorage.Shared.AnimationSlots")
	local animator = fakeAnimator(world)
	return world, AnimationSlots, animator, AnimationSlots.new(animator, options)
end

local function last(track)
	return track.calls[#track.calls]
end

describe("AnimationSlots", function()
	it("loads each animation once per slot and reuses the cached track", function()
		local _, _, animator, slots = setup()
		local first = slots:play("Action", anim(1))
		slots:play("Action", anim(2))
		local again = slots:play("Action", anim(1))
		expect(again).toBe(first)
		expect(#animator.loads).toBe(2)
		local other = slots:play("Emote", anim(1))
		expect(other == first).toBe(false)
		expect(#animator.loads).toBe(3)
	end)

	it("plays with the default fade, weight and speed and applies priority and looping", function()
		local _, _, _, slots = setup()
		local track = slots:play("Action", anim(1), { priority = roblox.Enum.AnimationPriority.Action, looped = true })
		expect(last(track)[1]).toBe("Play")
		expect(last(track)[2]).toBeCloseTo(0.1, 6)
		expect(last(track)[3]).toBe(1)
		expect(last(track)[4]).toBe(1)
		expect(track.Priority).toBe(roblox.Enum.AnimationPriority.Action)
		expect(track.Looped).toBe(true)
		local custom = slots:play("Upper", anim(2), { fadeTime = 0.25, weight = 0.5, speed = 2 })
		expect(last(custom)[2]).toBe(0.25)
		expect(last(custom)[3]).toBe(0.5)
		expect(last(custom)[4]).toBe(2)
		expect(custom.Priority).toBe(roblox.Enum.AnimationPriority.Core)
	end)

	it("fades out the previous track of the same slot and leaves other slots playing", function()
		local _, _, _, slots = setup({ fadeTime = 0.2 })
		local walk = slots:play("Locomotion", anim(10))
		local punch = slots:play("Action", anim(1))
		local kick = slots:play("Action", anim(2), { fadeTime = 0.05 })
		expect(last(punch)[1]).toBe("Stop")
		expect(last(punch)[2]).toBe(0.05)
		expect(walk.IsPlaying).toBe(true)
		expect(slots:current("Action")).toBe(kick)
		expect(slots:current("Locomotion")).toBe(walk)
	end)

	it("adjusts a track that is already playing instead of restarting it, unless asked to", function()
		local _, _, _, slots = setup()
		local track = slots:play("Locomotion", anim(10))
		slots:play("Locomotion", anim(10), { weight = 0.4, speed = 1.5, fadeTime = 0.3 })
		local plays = 0
		for _, call in track.calls do
			if call[1] == "Play" then
				plays += 1
			end
		end
		expect(plays).toBe(1)
		expect(track.calls[2][1]).toBe("AdjustWeight")
		expect(track.calls[2][2]).toBe(0.4)
		expect(track.calls[2][3]).toBe(0.3)
		expect(track.calls[3][1]).toBe("AdjustSpeed")
		expect(track.calls[3][2]).toBe(1.5)
		slots:play("Locomotion", anim(10), { restart = true })
		expect(last(track)[1]).toBe("Play")
	end)

	it("applies new priority, looping and marker handlers when adjusting a playing clip", function()
		local world, _, _, slots = setup()
		local hits = {}
		local function marker(tag)
			return function(parameter)
				table.insert(hits, tag .. ":" .. parameter)
			end
		end
		local track = slots:play("Action", anim(1), { markers = { Hit = marker("old") } })
		slots:play("Action", anim(1), {
			priority = roblox.Enum.AnimationPriority.Action2,
			looped = true,
			markers = { Hit = marker("new"), Step = marker("step") },
		})
		expect(track.Priority).toBe(roblox.Enum.AnimationPriority.Action2)
		expect(track.Looped).toBe(true)
		track.markers.Hit:Fire("a")
		track.markers.Step:Fire("b")
		world:advance(0)
		expect(#hits).toBe(2)
		expect(table.find(hits, "new:a") ~= nil).toBe(true)
		expect(table.find(hits, "step:b") ~= nil).toBe(true)
		slots:play("Action", anim(1), { weight = 0.5 })
		track.markers.Hit:Fire("c")
		world:advance(0)
		expect(hits[3]).toBe("new:c")
		track:finish()
		world:advance(0)
		expect(slots:current("Action")).toBe(nil)
		track.markers.Hit:Fire("d")
		world:advance(0)
		expect(#hits).toBe(3)
	end)

	it("connects marker handlers for the current play only", function()
		local world, _, _, slots = setup()
		local hits = {}
		local track = slots:play("Action", anim(1), {
			markers = {
				Hit = function(parameter)
					table.insert(hits, parameter)
				end,
			},
		})
		track.markers.Hit:Fire("first")
		world:advance(0)
		expect(#hits).toBe(1)
		expect(hits[1]).toBe("first")
		slots:play("Action", anim(1), { restart = true })
		track.markers.Hit:Fire("stale")
		world:advance(0)
		expect(#hits).toBe(1)
		slots:play("Action", anim(1), {
			restart = true,
			markers = {
				Hit = function(parameter)
					table.insert(hits, parameter)
				end,
			},
		})
		slots:stop("Action")
		track.markers.Hit:Fire("after stop")
		world:advance(0)
		expect(#hits).toBe(1)
	end)

	it("clears a slot when its track ends, but not on stale or restart Stopped events", function()
		local world, _, _, slots = setup()
		local punch = slots:play("Action", anim(1))
		punch:finish()
		world:advance(0)
		expect(slots:current("Action")).toBe(nil)
		local kick = slots:play("Action", anim(2))
		punch.Stopped:Fire()
		world:advance(0)
		expect(slots:current("Action")).toBe(kick)
		slots:play("Action", anim(2), { restart = true })
		kick.Stopped:Fire()
		world:advance(0)
		expect(slots:current("Action")).toBe(kick)
		kick:finish()
		world:advance(0)
		expect(slots:current("Action")).toBe(nil)
	end)

	it("stops every slot once and refuses use after destroy", function()
		local _, _, _, slots = setup()
		local walk = slots:play("Locomotion", anim(10))
		local punch = slots:play("Action", anim(1))
		slots:destroy(0.3)
		expect(last(walk)[1]).toBe("Stop")
		expect(last(walk)[2]).toBe(0.3)
		expect(last(punch)[1]).toBe("Stop")
		local stops = #walk.calls
		slots:destroy()
		expect(#walk.calls).toBe(stops)
		expect(function()
			slots:play("Action", anim(1))
		end).toThrow()
	end)

	it("rejects invalid slots, ids, fades, weights and speeds", function()
		local _, AnimationSlots, animator, slots = setup()
		expect(function()
			slots:play("", anim(1))
		end).toThrow()
		expect(function()
			slots:play("Action", { AnimationId = "" })
		end).toThrow()
		expect(function()
			slots:play("Action", anim(1), { fadeTime = -0.1 })
		end).toThrow()
		expect(function()
			slots:play("Action", anim(1), { weight = 0 / 0 })
		end).toThrow()
		expect(function()
			slots:play("Action", anim(1), { speed = math.huge })
		end).toThrow()
		expect(function()
			AnimationSlots.new(animator, { fadeTime = math.huge })
		end).toThrow()
		expect(#animator.loads).toBe(0)
	end)
end)
