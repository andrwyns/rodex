--!strict
-- A single cosmetic slot in a loaded player profile. Copy IDs stay on the server.
export type Profile = {
	packs: { [string]: string },
	equippedPack: string?,
}

local PackSlot = {}

function PackSlot.select(profile: Profile, copyId: string?): boolean
	if copyId ~= nil and profile.packs[copyId] == nil then
		return false
	end
	profile.equippedPack = copyId
	return true
end

function PackSlot.refresh(player: Player, character: Model, profile: Profile): boolean
	if player.Character ~= character then
		return false
	end
	local copyId = profile.equippedPack
	local appearance = if copyId then profile.packs[copyId] else nil
	if character:GetAttribute("PackAppearance") ~= appearance then
		character:SetAttribute("PackAppearance", appearance)
	end
	return true
end

return PackSlot
