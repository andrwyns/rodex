# Inventory and equipment across respawn

Two dyed packs can share a catalog definition while belonging to the same player as distinct copies. Give each copy a stable ID when granted. Store the equipped copy ID in the player's loadout. For stackable, interchangeable goods, a quantity per catalog ID may be enough. Decide what consumes capacity and what happens to a grant when the inventory is full before building the shop or pickup.

## A single cosmetic slot

The [PackSlot example](../../../roblox/src/server/PackSlot.luau) takes a loaded server profile. Its `packs` table maps owned copy IDs to public appearance keys. `select(profile, copyId)` looks up the exact copy and preserves the old selection when the lookup fails. Passing `nil` explicitly unequips. Keep requests for equipping and clearing distinct so that a missing equip argument cannot clear a slot.

- Obtain the profile from the requesting player's active session, check eligibility and validate the request through the game's normal handler. Persist the slot through the same owner that saves the inventory. If a transfer or sale removes the selected copy, clear the slot in that mutation. If equipment changes stats, derive the modifier from the committed selection so repeated setup applies it once.
- On successful equip, loaded profile or character spawn, read the current selection and call `refresh(player, character, profile)` once both owners are ready. If setup yielded, recheck the active session and use the latest profile before calling. The module checks the captured character against the current one and writes only its public appearance. A refresh never grants an item.
- Render the public appearance on each client. Read it when the character becomes available and reconcile on changes. If the visual loads asynchronously, check that both the character and requested appearance still match before attaching it. Replace or clear only the visual owned by this slot. The owner's inventory screen can use its private copy IDs even when two items look identical. [Roblox property and attribute replication](https://create.roblox.com/docs/scripting/attributes)

For an existing save that uses names, derive a copy ID only where the mapping is unambiguous. Preserve owned items when a legacy slot cannot identify one of several copies. A game can clear that slot and allow reselection. A failed read follows the project's [data-store recovery](datastore/guide.md).

The [Lune spec](../../../roblox/tests/unit/PackSlot.spec.luau) exercises an unknown copy, a swap, a respawn, delayed old-character work, ownership loss and unequip. For a place with a renderer, have a second client watch the swap and reconnect the owner to check the saved selection. Initial projection, live updates and restored data each need their own observation.
