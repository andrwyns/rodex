--!nocheck
local Test = require("@harness/Test")
local World = require("@harness/World")
local describe, it, expect = Test.describe, Test.it, Test.expect

local function setup()
	local world = World.new({ project = "roblox" })
	local slot = world:require("ServerScriptService.Server.PackSlot")
	local player = world.players.add({ character = true })
	local profile = { packs = { copyA = "Blue", copyB = "Red" }, equippedPack = "copyA" }
	return world, slot, player, profile
end

describe("PackSlot", function()
	it("selects an owned copy and preserves the selection on rejection", function()
		local _, slot, _, profile = setup()
		expect(slot.select(profile, "anotherPlayersCopy")).toBe(false)
		expect(profile.equippedPack).toBe("copyA")
		expect(slot.select(profile, "copyB")).toBe(true)
		expect(profile.equippedPack).toBe("copyB")
	end)

	it("projects the current selection after respawn and ignores delayed work for the old character", function()
		local world, slot, player, profile = setup()
		local first = player.Character
		slot.refresh(player, first, profile)
		expect(first:GetAttribute("PackAppearance")).toBe("Blue")
		local second = world.players.respawn(player)
		slot.refresh(player, second, profile)
		expect(second:GetAttribute("PackAppearance")).toBe("Blue")
		local changes = 0
		second:GetAttributeChangedSignal("PackAppearance"):Connect(function()
			changes += 1
		end)
		slot.select(profile, "copyB")
		slot.refresh(player, second, profile)
		expect(slot.refresh(player, first, profile)).toBe(false)
		slot.refresh(player, second, profile)
		expect(changes).toBe(1)
		expect(first:GetAttribute("PackAppearance")).toBe("Blue")
		expect(second:GetAttributes()).toEqual({ PackAppearance = "Red" })
		expect(profile.packs).toEqual({ copyA = "Blue", copyB = "Red" })
	end)

	it("clears the appearance when ownership ends or the player unequips", function()
		local _, slot, player, profile = setup()
		slot.refresh(player, player.Character, profile)
		profile.packs.copyA = nil
		slot.refresh(player, player.Character, profile)
		expect(player.Character:GetAttribute("PackAppearance")).toBeNil()
		slot.select(profile, "copyB")
		slot.refresh(player, player.Character, profile)
		expect(slot.select(profile, nil)).toBe(true)
		slot.refresh(player, player.Character, profile)
		expect(player.Character:GetAttribute("PackAppearance")).toBeNil()
		expect(profile.packs.copyB).toBe("Red")
	end)
end)
