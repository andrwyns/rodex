---
name: roblox-liveops
 description: Use when planning Roblox post-launch events, content cadence, configuration rollouts, live tuning, communication, or rollback.
---

# Roblox LiveOps

## Boundaries

Do not use for initial game design, standalone KPI definition, or release QA without live operation.

Use this skill for post-launch game support.

## Focus

- Content cadence, events, and quality-of-life updates.
- Experience configs for live tuning without republishing.
- Timed events and update announcements.
- Monitoring player response after launch.
- Keeping the game fresh without rebuilding the whole core loop.

## Workflow

1. Decide whether the change is an event, a content update, or a tuning change.
2. Use configs when you want to change values in real time.
3. Use events when the change is time-bound and player-visible.
4. Keep cadence small enough that the team can sustain it.
5. Communicate the change before and after it lands.
6. Monitor retention, engagement, and monetization after the update.
7. Roll back quickly if the change hurts the game.
8. Prefer changes that build on existing systems instead of adding a one-off island of content.

## Output

- Say what kind of LiveOps change fits best.
- Explain how often the team can realistically ship it.
- Mention whether a config, event, or full update is the right tool.
- Keep the recommendation tied to one live game decision.
