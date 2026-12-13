# Inventory and equipment across respawn

Two dyed packs can share a catalog definition while belonging to the same player as distinct copies. Give each copy a stable ID when granted. Store the equipped copy ID in the player's loadout. For stackable, interchangeable goods, a quantity per catalog ID may be enough. Decide what consumes capacity and what happens to a grant when the inventory is full before building the shop or pickup.

## A single cosmetic slot

The [PackSlot example](../../../roblox/src/server/PackSlot.luau) takes a loaded server profile. Its `packs` table maps owned copy IDs to public appearance keys. `select(profile, copyId)` looks up the exact copy and preserves the old selection when the lookup fails. Passing `nil` explicitly unequips. Keep requests for equipping and clearing distinct so that a missing equip argument cannot clear a slot.

- Obtain the profile from the requesting player's active session, check eligibility and validate the request through the game's normal handler. Persist the slot through the same owner that saves the inventory. If a transfer or sale removes the selected copy, clear the slot in that mutation. If equipment changes stats, derive the modifier from the committed selection so repeated setup applies it once.
- On successful equip, loaded profile or character spawn, read the current selection and call `refresh(player, character, profile)` once both owners are ready. If setup yielded, recheck the active session and use the latest profile before calling. The module checks the captured character against the current one and writes only its public appearance. A refresh never grants an item.
- Render the public appearance on each client. Read it when the character becomes available and reconcile on changes. If the visual loads asynchronously, check that both the character and requested appearance still match before attaching it. Replace or clear only the visual owned by this slot. The owner's inventory screen can use its private copy IDs even when two items look identical. [Roblox property and attribute replication](https://create.roblox.com/docs/scripting/attributes)

For an existing save that uses names, derive a copy ID only where the mapping is unambiguous. Preserve owned items when a legacy slot cannot identify one of several copies. A game can clear that slot and allow reselection. A failed read follows the project's [data-store recovery](datastore/guide.md).

The [Lune spec](../../../roblox/tests/unit/PackSlot.spec.luau) exercises an unknown copy, a swap, a respawn, delayed old-character work, ownership loss and unequip. For a place with a renderer, have a second client watch the swap and reconnect the owner to check the saved selection. Initial projection, live updates and restored data each need their own observation.

## Shop purchases, receipts and economy

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

- Keep ownership only in the server profile. Backpack tools, UI slots and models are views rebuilt from it. Use a count per catalog ID until items carry per-copy data such as durability or rolled stats.
- A soft-currency purchase checks capacity and funds, charges and adds without yielding in between, so same-frame duplicate requests cannot double-spend. The client sends a catalog ID and an integer amount, shows a pending state, and renders the snapshot the server returns. [Inventory](../../../roblox/src/server/Inventory.luau) enforces stack and slot caps this way.
- Put the item UUID and catalog ID in attributes; a display name with a tier suffix is not identity (Field note).
- An unresolved developer-product receipt is delivered again only when the buyer starts another developer-product purchase or rejoins any server of the experience; `ProcessReceipt` has no timed retry (Docs). A stuck receipt can wait a long time, so log it. A purchase sample that returned `PurchaseGranted` regardless of the grant result lost purchases (Field note). See [PurchaseService](../../../roblox/src/server/PurchaseService.luau) and the [data-store guide](datastore/guide.md).
- Game-pass ownership results are cached per session and refresh when the in-experience purchase prompt finishes; a pass bought outside the experience can take several minutes to appear (Docs). Check ownership on the server and cache it in the session.
- Derive time-based value from timestamps such as `now - startedAt` rather than per-object loops. Caps, sinks and simulation belong to the [economy balance rules](../../rodex-design/references/monetization/guide.md#economy-balance-rules).
- Economy events can be sent only from the server and only in published games (Docs). The event limits table allows 10 currency types, but the AnalyticsService reference and the Economy page say 5, so plan for 5; past 20 transaction types or 100 item SKUs, new values are grouped as "Other" (Docs). Model variants as custom fields rather than new currencies. The [instrumentation guide](../../rodex-design/references/analytics/instrumentation.md) covers the logging module and limits.

Sources: [Developer products](https://create.roblox.com/docs/production/monetization/developer-products), [Marketplace service reference](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService), [Economy events](https://create.roblox.com/docs/production/analytics/economy-events), [Event tracking limitations](https://create.roblox.com/docs/production/analytics/event-types).
