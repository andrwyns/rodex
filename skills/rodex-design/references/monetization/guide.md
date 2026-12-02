# Roblox Monetization

## Topic scope

Do not use for KPI dashboards, live event cadence, or generic game design.

Use this topic for revenue design.

## Focus

- Developer products for repeat purchases.
- Game passes for one-time permanent benefits.
- Subscriptions for recurring benefits.
- Creator Rewards and revenue strategy.
- Payer conversion, ARPPU, and ARPDAU.
- Purchase flow clarity, item value, and pricing mix.
- Receipt handling and data safety for purchased content.

## Pass trials

For a pass with free trials enabled, `UserOwnsGamePassAsync` can return true during a trial, and the purchase-finished event can report success when the trial begins. Use the access check for a temporary perk. For permanent inventory or currency, query `MarketplaceService:GetPassOwnershipAsync(player, passId)` on the server and require `Owned == true`. If the request fails, defer the grant. Recheck access when the perk is used because trial expiry has no event. [Roblox pass trials](https://create.roblox.com/docs/production/monetization/passes#free-trials)

## Workflow

1. Decide whether the item should be repeatable, one-time, or recurring.
2. Match the product type to the benefit type.
3. Keep the purchase flow obvious and low-friction.
4. Offer a mix of price points and product types.
5. Make sure purchase grants are backed by safe server-side receipt handling.
6. Check whether low conversion comes from visibility, value, or price.
7. Tune monetization together with retention and engagement, not separately.
8. Use analytics to confirm the change moved the right metric.

## Output

- Say which monetization type fits the idea and why.
- Call out the metric that should improve.
- Mention the likely risk if the item feels too pushy or too expensive.
- Keep the recommendation tied to a concrete purchase pattern.

## Reviewing an existing offer

Walk one offer from its entry screen to the benefit the player can use. Record the advertised benefit and duration, catalog identifier, prompt entry points, grant owner and what the player sees after a cancel or rejoin. Check the free route through the same activity. Use existing records or a test fixture for a read-only audit.

For example, 90 prompt opens, 20 distinct buyers and 26 durable grants count different things. To measure conversion, compare distinct eligible viewers and distinct buyers of the same offer over the same period. To investigate missing items, match individual recorded transactions to durable grants and check the next profile load. Resolve missing fulfillment with engineering before using the discrepancy to justify a price change.
