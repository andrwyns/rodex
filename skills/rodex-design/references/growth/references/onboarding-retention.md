# Onboarding, Retention, and Data Iteration

## Diagnose metrics by player behavior

The transcripts use metrics as symptoms rather than goals in isolation.

### Average play time

Low average play time often indicates:

- The core loop is not satisfying.
- Feedback is weak.
- Progression is too slow or unclear.
- Players run out of meaningful goals.
- The game has excessive friction or downtime.

### D1 retention

Low D1 is frequently connected to:

- Confusing onboarding.
- A tutorial that tells instead of demonstrates.
- Slow early progression.
- No clear reason to return.
- Platform-specific problems, such as console controls or UI issues.

### D7 retention

Low D7 may indicate:

- Insufficient content depth.
- Weak social or status systems.
- No recurring events.
- No long-term goals.
- Repetitive progression with no new decisions.

The speaker explicitly presents less confidence about D7 than about early onboarding, so treat the D7 suggestions as hypotheses rather than universal rules.

## Show, do not tell

A tutorial should let the player perform the real loop.

Weak tutorial:

> “Seeds create carrots.”

Stronger tutorial:

1. Give the player a seed.
2. Direct them to plant it.
3. Show it grow.
4. Let them collect the carrot.
5. Show what the carrot enables next.

The player learns through direct cause and effect.

## Funnel tracking

Track every onboarding step with analytics funnels. Useful events include:

- Spawned.
- Moved or interacted.
- Completed first core action.
- Received first reward.
- Purchased first upgrade.
- Reached tutorial midpoint.
- Completed tutorial.
- Returned to unrestricted gameplay.

The largest drop reveals where to investigate. Do not redesign the whole tutorial based on intuition when one step is clearly losing players.

## First-play bounce rate

The June 2026 algorithm transcript describes first-play bounce rate as the percentage of players leaving in the early session window, including the first 60 seconds and a later 61–180 second range. Lower is better.

A high bounce rate can signal:

- Clickbait packaging.
- Long loading or waiting.
- A confusing spawn.
- A mismatch between thumbnail promise and actual gameplay.
- A forced cutscene that is too long or irrelevant.
- Immediate technical problems.
- No visible objective.

A cutscene may help only when it rapidly establishes the fantasy and reduces confusion. It is not a substitute for playable onboarding.

## Iterative-update cycle

Use a disciplined loop:

1. Research quantitative and qualitative evidence.
2. Identify the weakest or highest-leverage problem.
3. Form one explicit hypothesis.
4. Ship a focused update.
5. Measure the result.
6. Keep, revise, or remove the change.
7. Repeat.

Example:

- Observation: players repeatedly fail to understand the first upgrade.
- Hypothesis: requiring the first upgrade through guided action will raise tutorial completion.
- Update: add a clear interaction prompt and immediate reward animation.
- Measurement: compare funnel completion, bounce rate, play time, and D1 before and after.

## Quantitative and qualitative data

Use both.

Quantitative data tells you where the problem is:

- Funnels.
- Play time.
- Retention.
- Bounce rate.
- Conversion.
- Product sales.
- Traffic source performance.

Qualitative data helps explain why:

- Watch players.
- Join public servers.
- Read audience feedback.
- Observe unintended behavior.
- Ask where players became confused.
- Test on mobile, console, and low-end devices.

## Do not optimize one metric blindly

A monetization change can raise revenue while harming D1. A longer tutorial can increase completion among remaining players while increasing bounce. A defensive system can reduce frustration but remove too much conflict.

Evaluate changes across the entire experience.
