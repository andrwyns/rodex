# Instrumenting economy, funnels and experiments

Labels: (Docs) Roblox Creator Docs, read from the creator-docs source on
2026-12-13; (Design guidance) Rodex advice that the docs do not state. Start
from a product question. Log only what a Creator Hub page can answer.

## What the dashboards answer

| Question | Page | What it needs |
| --- | --- | --- |
| Do new players come back? | Retention: D1, D7 and D30 by first-play date, with daily and weekly cohort tables (Docs) | Nothing. Roblox collects it. |
| How long do sessions last? | Engagement (Docs) | Nothing. |
| Who pays, and how much? | Monetization: revenue, payer conversion, ARPPU, ARPDAU (Docs) | Nothing for Robux revenue. Log in-game currency separately. |
| Where does currency come from and go? | Economy: totals by category, average wallet balance for payers and non-payers, top and all sources and sinks (Docs) | Economy events |
| Where do players drop out of a sequence? | Funnel: one tab per funnel (Docs) | Funnel or onboarding steps |
| How often does a feature get used? | Explore: count, unique users, average, sum, min, max and average per user (Docs) | Custom events |
| Did a change cause the difference? | Experiments: A/B tests on config values (Docs) | Configs, plus optional custom metrics from the events above |

Charts typically take 24 hours to appear. Use the **View Events** button on the
Economy, Funnel or Custom page to see recent events sooner. (Docs)

## Rules every event follows

- Events can only be sent from the server and in published games. Studio and
  client calls do not reach the dashboards, so a Studio test proves the code
  path, not ingestion. (Docs)
- Log after the action succeeds. Log a purchase after it is granted, never on
  the attempt. (Docs)
- An economy amount is always positive, even for a sink. The ending balance is
  the balance after the change and is never negative. (Docs) Read both from
  server data after the change commits. (Design guidance)
- Custom field values must be strings, under the keys `CustomField01` to
  `CustomField03`. Other keys are ignored. (Docs)
- Put variety in custom fields, not names. Use one `PlantSeed` event with a
  `Plant - Turnip` field rather than one event per plant. (Docs)
- Never put names, user IDs, chat text or other personal information in event
  names, step names or custom fields. Dashboards already break results down by
  age, gender, platform and OS. (Design guidance)

## Limits

| Limit | Value | Past the limit |
| --- | --- | --- |
| Requests | `120 + (20 * CCU)` per minute (Docs) | The page does not say whether the budget is per server |
| Custom fields | 3 per event (Docs) | Other keys ignored |
| Custom field values | 8,000 unique combinations across the three fields per experience (Docs) | Grouped as "Other" |
| Currencies | 5 per the API reference and the Economy page; 10 in the event limits table (Docs) | Plan for 5 until the pages agree |
| Transaction types | 20 (Docs) | Grouped as "Other" |
| Item SKUs | 100 (Docs) | Grouped as "Other" |
| Funnels | 10, steps 1 to 100 (Docs) | |
| Custom event names | 100 (Docs) | |
| Recurring funnel sessions | The 10 most recent session IDs per player per funnel (Docs) | An older ID counts as a new session |

Limits reset daily. Repeated funnel steps count once in the funnel but still
use the request budget. (Docs)

## The Telemetry module

[Telemetry](../../../../roblox/src/server/Telemetry.luau) wraps the four
logging calls for server code. Its specs in
`roblox/tests/unit/Telemetry.spec.luau` use a fake AnalyticsService, so they
prove the module's checks, not ingestion.

- `source` and `sink` take a currency, amount, ending balance, transaction type
  (an `Enum.AnalyticsEconomyTransactionType` item or a name), an optional SKU and
  up to three fields. `IAP`, `TimedReward` and `Onboarding` are rejected on a
  sink and `ContextualPurchase` on a source, as the Economy page lists them. (Docs)
- `onboardingStep` and `funnelStep` validate steps 1 to 100. A step already
  logged for the player, funnel and session in this server is skipped to save
  budget. `newSessionId` returns a GUID for a recurring funnel. (Design guidance)
- `event` logs a counter or a value.
- `commit(player, profile, mutate)` runs `profile:update` on a saved player
  profile. The mutate function returns the flows it caused, and each is logged
  with the committed balance. An amount left out is the balance change.
- `purchases(products, specs)` wraps PurchaseService grant functions and returns
  an `onGranted` hook. The IAP source is logged only after the durable save
  returns `PurchaseGranted`, once per grant. The bootstrap script wires this up
  for the coin product.

Defaults follow the documented limits: 5 currencies, 20 transaction types,
100 SKUs, 10 funnels, 100 event names, 8,000 field combinations, and
`120 + 20 × players in this server` requests a minute. All of these
are options. Each server counts on its own, so the caps keep one server from
flooding the experience; they cannot see other servers. Names and fields are
capped at 50 characters with no control characters, and values that contain the
player's name, display name or user ID are dropped. (Design guidance)

When a limit is hit, the module protects the dashboards:

| Problem | Result | Counter |
| --- | --- | --- |
| Invalid input | Event dropped | `invalid` |
| New currency, transaction type, funnel or event name past its cap | Event dropped | `cardinality` |
| New SKU past its cap | Sent without the SKU, so economy totals stay right | `skuStripped` |
| New field combination past its cap | Sent without fields | `fieldsStripped` |
| Over the request budget | Event dropped | `rateLimited` |
| Repeated step | Event skipped | `duplicate` |
| Identifying value | Event dropped | `privacy` |
| Player already left | Event dropped | `inactive` |
| Engine call errors | Counted, first error warned | `failed` |

Every engine call runs in its own thread inside `pcall`, so a slow or failing
call never yields or breaks the caller. Read `telemetry:counters()` in a
debug panel or log, and treat a rising `cardinality` or `invalid` count as a
bug. (Design guidance)

## Funnels

- **Onboarding** is a one-time funnel. Log step 1 when the player joins and
  each later step after the player completes it. Skipped steps count as
  completed. (Docs)
- **Shop** is a recurring funnel. Use a new session ID, such as a GUID, each
  time the shop opens, and log every step of that visit under it. (Docs) Steps
  such as open, view item, prompt and granted work well. (Design guidance)
- **First purchase** (Design guidance): use a one-time funnel such as
  `FirstPurchase` with steps for first shop view, first prompt and first grant.
  Payer conversion on the Monetization page is the total; the funnel shows where
  first-time buyers stop.
- Funnel filters and custom fields apply only to a player's first step, and
  funnels display by the date a player entered. (Docs) Put the segment you care
  about in step 1.
- After you rename or reorder steps, view only dates after the change. (Docs)

## Comparing versions

Experiments run A/B tests on config values and measure the difference. (Docs)

- An in-game experiment changes a config value. Read it with
  `ConfigService:GetConfigForPlayerAsync` and call `GetValue` only when the
  player reaches the feature, because that call enrolls the player.
- Experiments run for 14 to 60 days, with up to two variants and one control.
- Default metrics are D1 and D7 retention, playtime, ARPU, ARPPU, payer
  conversion and session time. Up to three custom metrics can come from custom,
  economy or funnel events, such as onboarding funnel conversion or coin sink
  per player.
- Check the minimum detectable effect first. Games with fewer than 1,000
  daily active users might struggle to get useful data. Do not act on results
  that are not statistically significant.
- Do not change how the game sends analytics events while an experiment runs.

Without enough players for an experiment, compare cohorts on the Retention page
before and after a release, and treat the result as a hypothesis. (Design
guidance)

## Measurement plan template

Fill one row per question before writing code. Review the plan when an
experiment starts, since event code then stays frozen.

| Question | Call and name | Fields | Fire when | Page that answers | Guardrail | Decision it drives |
| --- | --- | --- | --- | --- | --- | --- |
| Where do new players quit the tutorial? | `onboardingStep` 1 to N, named actions | Spawn area | After each step completes | Funnel: Onboarding | D1 retention | Fix the step with the largest drop |
| Where do shoppers abandon? | `funnelStep` `Shop`, new session per open | Shop entry point | Open, view, prompt, granted | Funnel: Shop | Payer conversion | Change layout or price display |
| Is coin inflation building? | `source` / `sink` `Coins` with transaction type and SKU | Content area | After the profile update commits | Economy: sources and sinks, average wallet | ARPPU | Add or tune sinks |
| Which mode do players repeat? | `event` `RoundFinished` with value = seconds | Mode, result | Round end, server-side | Explore: count and average per user | Session time | Rotate or cut a mode |
| Does the new tutorial help? | Experiment on a tutorial config | none | Enroll on first tutorial prompt | Experiments: onboarding funnel conversion, D1 | Playtime, ARPU | Ship, revise or roll back |

Use a fixed set of values for each field, such as level bands instead of exact
levels, and keep the list in the plan. (Design guidance)

## Sources

[Event types and limits](https://create.roblox.com/docs/production/analytics/event-types),
[economy events](https://create.roblox.com/docs/production/analytics/economy-events),
[funnel events](https://create.roblox.com/docs/production/analytics/funnel-events),
[custom events](https://create.roblox.com/docs/production/analytics/custom-events),
[custom fields](https://create.roblox.com/docs/production/analytics/custom-fields),
[AnalyticsService](https://create.roblox.com/docs/reference/engine/classes/AnalyticsService),
[retention](https://create.roblox.com/docs/production/analytics/retention),
[analytics dashboard](https://create.roblox.com/docs/production/analytics/analytics-dashboard),
[experiments](https://create.roblox.com/docs/production/experiments).
