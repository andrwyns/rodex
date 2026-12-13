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

## Economy balance rules

Labels: (Docs) Creator Docs; (Unverified) clean-room design rule or starting value to tune. These rules come from a clean-room economy blueprint, not from any game's code.

- **One ledger.** Every currency change goes through one server economy service with a reason and a transaction ID. Sales, gifts, quest rewards, playtime claims, paid grants and admin grants use the same audited call (Unverified). Engineering owns the implementation; see [Inventory.luau](../../../../roblox/src/server/Inventory.luau) for checked soft-currency purchases.
- **Hard caps.** Set a maximum value per item tier and a cap on the combined multiplier. Boosts, mutations, passes and rebirths multiply, so clamp the product, not each factor; the tail explodes otherwise (Unverified).
- **Integer-safe range.** Luau numbers are 64-bit doubles (Docs), so whole numbers stay exact only up to 2^53, about 9.0e15. Keep stored currency well below that, or switch idle-scale values to a mantissa-and-exponent form before launch. Suffix abbreviation in the UI is display only.
- **Distributions by play hour.** For each hour of play, model expected earnings plus the 95th and 99th percentiles for a non-payer and a payer. Write a non-payer progression target first (for example, the hour by which a free player reaches tier N) and check that payer p99 does not trivialise it (Unverified).
- **Source and sink alarms.** Track daily sources and sinks per currency. Alert when the source-to-sink ratio or median balance drifts past a chosen band; with no sinks, prices inflate and late players stall (Unverified).
- **Simulate first.** Run a Monte Carlo simulation with the real roll tables and caps before changing live coefficients, and version the config so a bad change rolls back without corrupting saves (Unverified).
- **Honest luck.** Never display a luck or odds bonus the roll ignores. The UI shows the exact server bonus breakdown used in the calculation, and paid absence or failure never triggers a penalty (Unverified).
- **Paid random items.** A random outcome bought with Robux, or with in-game currency bought with Robux, must show every possible outcome and its numerical odds before purchase, and a paid item that changes those odds must state the new odds (Docs). For each player, read `ArePaidRandomItemsRestricted` from `PolicyService:GetPolicyInfoForPlayerAsync()`, wrapped in `pcall`; a restricted player needs a documented treatment, such as an earnable path, a direct purchase or hiding the item (Docs). Enforce the result on the server that sells the item. See the [paid random items policy](https://create.roblox.com/docs/production/monetization/paid-random-items).
- **UTC reset epochs.** Derive days and restocks from server Unix time: `epoch = floor(serverTime / interval)`, next reset at `(epoch + 1) * interval`. Quest and stock claims check the epoch; never infer days from local time or unclear divisors (Unverified).
- **Measure the loop.** Log an onboarding funnel for the first core actions (first plant, harvest, sale) and a recurring funnel for shop visits, keyed by a funnel session ID (Docs). Log currency sources and sinks as economy events from the server so balance changes are measured (Docs).

Sources: [funnel events](https://create.roblox.com/docs/production/analytics/funnel-events), [economy events](https://create.roblox.com/docs/production/analytics/economy-events), [numbers](https://create.roblox.com/docs/luau/numbers).
