# Roblox Algorithm, Discovery, and Launch

## Basic launch model described in the transcripts

The simplified model is:

1. A new game needs initial traffic.
2. Roblox collects behavior and monetization data from those players.
3. The system learns which audience and genre fit the game.
4. The game is compared with alternatives serving similar users.
5. Stronger player outcomes can produce more home recommendations.
6. Additional recommendation traffic provides better-targeted users and more data.

Initial traffic can come from sponsored ads, short-form content, existing communities, creators, or other acquisition channels.

## Traffic quality matters

Ad traffic is described as colder and less targeted than home-recommendation traffic. Therefore:

- Ad retention may be worse.
- Ad play time may be lower.
- Ad users may monetize differently.
- Home recommendation users may already like similar games.

Do not assume that buying more traffic permanently fixes a weak experience. Ads produce data and users; they do not create good retention.

## Beta-mode reasoning

One transcript recommends considering beta mode while optimizing a new game because the experience is not shown in home recommendations during that period. The intended strategy is:

- Use controlled traffic.
- Fix onboarding, core-loop, and technical issues.
- Improve metrics before requesting broader discovery.
- Avoid exposing a clearly unfinished build to recommendation traffic.

This is a strategic interpretation from the video, not a guarantee that beta mode improves ranking.

## Recommendation signals (current docs)

Labels: (Docs) Creator Docs, (Unverified) research or announcement not in Creator Docs. Checked 2026-12-05.

Recommended for You (RFY) works in two stages. Retrieval decides which games are considered for a user; ads, search, friends, charts and notifications can speed up that consideration. Ranking decides how far the game spreads and uses only users who first joined organically from RFY (Docs). The behaviour of users first acquired through ads, search, friends or social media never enters ranking, even when they later return through another surface (Docs). Ads do not downrank a game; a drop in RFY impressions after a campaign is not an ad penalty (Docs).

| Priority | Signal | Windows |
| --- | --- | --- |
| Most important | Play through rate (PTR): plays after an RFY impression | First session |
| Most important | First-play bounce rate, a negative signal | Under 60 s and 61–180 s bands |
| Most important | Play days per user; playtime per user (capped at 60 minutes per user, per game, per day) | Day 1, Day 2–7, Day 8–28 averages |
| Important | Intentional co-play days, qualified play sessions, spend days, Robux spent per user | Day 1, Day 2–7, Day 8–28 averages |

The table follows the Creator Docs signal list; Roblox publishes priority tiers, not numeric weights (Docs). Signals are per-user averages, so a small game with engaged users is not disadvantaged by size (Docs). New games do not wait 28 days: PTR and bounce cover the first session, and the windows use a moving window with no penalty for a weak start (Docs). Genre is not an explicit ranking factor, but inaccurate tags cause bounces (Docs).

Superseded transcript advice: on 2026-06-15 Roblox removed qualified play-through rate (qPTR) and added PTR and first-play bounce rate, and extended the familiar signals from 7 to 28 days (Unverified). Treat older qPTR or six-signal charts as historical. Qualified play sessions remain a separate signal.

Measurement break: from 2026-10-12, impressions, clicks and plays from Home, Search and Charts are recorded through a more reliable pipeline. Counts can rise and PTR can dip slightly with no behaviour change, and historical data was not restated (Unverified). Annotate that date before comparing periods.

### Diagnose an impression drop

Work through these in order before changing the product:

1. Confirm which acquisition source changed, and whether the comparison spans the 2026-10-12 measurement change or a release.
2. Inspect the most important signals for the RFY-acquired cohort, not a blended average inflated by returning players: PTR, bounce bands, then play days and playtime across Day 1, Day 2–7 and Day 8–28 (Docs).
3. If those are stable, check co-play days, qualified sessions, spend days and Robux spent in the same windows (Docs).
4. Check whether the thumbnail promise matches the first playable minute; inspect first-session exits, loading delays, controls and failure points.
5. Compare return frequency separately from session depth, and compare cohorts around one focused update while accounting for device and audience mix.
6. Check reduced-exposure notices and younger-audience eligibility before treating missing traffic as ordinary ranking variation.

Benchmarks are comparisons only and do not affect RFY (Docs). Seasonality, platform demand and stronger competitors can also lower impressions for an improving game.

Sources: [Discovery](https://create.roblox.com/docs/discovery), [Discovery FAQ](https://create.roblox.com/docs/discovery-faq), [qPTR removal announcement](https://devforum.roblox.com/t/4684575), [measurement update](https://devforum.roblox.com/t/4930122), `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/discovery-signals.md`, `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/discovery-reference.md`.

### Experience detail-page CTR

The discovery path can contain two decisions:

1. The user responds to the home impression.
2. The user views the experience detail page and decides whether to play.

Developers often optimize the home thumbnail but neglect the detail page. The detail page should contain strong images that explain gameplay, progression, conflict, and the unique mechanic.

## Younger-audience eligibility (Kids and Select)

The transcript's "500 highly engaged players" rule is stale. Current rules (Docs, checked 2026-12-05):

- A new all-ages game first runs a trial phase available only to age-checked users 16 and older (Docs).
- It becomes eligible for Kids and Select audiences after 100 unique plays by highly engaged age-checked users within a 60-day window; progress is evaluated hourly and shown in Creator Hub under Publish Settings, Manage Audience (Docs).
- A highly engaged player meets requirements on account tenure, playtime in your game and platform spend: a purchase anywhere on Roblox in the last 60 days plus time in your game in that window. They need not spend in your game, so free-to-play games qualify (Docs).
- A safety review of real-time moderation reports and gameplay also applies, and the creator must meet the account, verification, 2FA, content-rating and fee-or-subscription requirements (Docs).
- A refundable 50,000 Robux expedited review fee per game is available for a timed launch that has not reached the threshold (Docs).

History: the entry bar fell from 500 to 250 on 2026-08-19, and Roblox announced a further cut to 100 (Unverified); the docs now state 100. Growth with age-checked 16+ players is what moves the counter, so plan launch traffic that reaches them and recheck the docs before launch.

Sources: [Kids and Select requirements](https://create.roblox.com/docs/production/publishing/kids-and-select), [threshold announcement](https://devforum.roblox.com/t/4820164), `memory_workspace/wiki/roblox/07-game-design-and-combat/game-design-and-growth/discovery-reference.md`.

## Discovery and market saturation

Even good metrics may not overcome undifferentiated positioning. Roblox documentation quoted in the transcripts warns that non-unique experiences, repetitive metadata, copied titles, and copied imagery may receive less exposure.

Discovery is therefore affected by both:

- Product quality: retention, play time, satisfaction, monetization.
- Market position: originality, demand, audience fit, and packaging.

## Launch checklist

Before broad launch:

- Confirm the game accurately delivers the advertised fantasy.
- Test the first playable minute.
- Check younger-audience evaluation progress if the game targets all ages.
- Track onboarding funnels.
- Test detail-page images.
- Remove major mobile and console failures.
- Ensure the game has enough content for the expected session.
- Prepare multiple thumbnail and title variants.
- Establish a measured acquisition budget.
- Decide what metric would justify scaling or stopping traffic.
