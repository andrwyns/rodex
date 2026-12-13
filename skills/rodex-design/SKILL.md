---
name: rodex-design
description: Use when deciding the concept, audience, genre prototype, core loop, onboarding, progression, monetization, pricing, analytics, launch or live events for a Roblox game.
---

# Rodex Design

Tie each recommendation to a player behavior, measurable outcome and manageable
prototype. Combine related product decisions without loading every topic.

## References

| Decision | Read |
| --- | --- |
| Audience, fantasy, core loop, first session | [Game design](references/game-design/guide.md) |
| First playable for a simulator, tycoon, obby, RPG, horror or battle royale | [Genre routes and acceptance checks](references/game-design/first-playables.md) |
| Original identity, artistic brief, memorable player moment | [Creative direction](references/production/creative-direction.md) |
| Demand, packaging, discovery, growth, production | [Growth](references/growth/guide.md) and its selective reference index; current RFY signals and Kids and Select eligibility in [discovery and launch](references/growth/references/discovery-launch.md) |
| KPI, cohort, funnel, experiment | [Analytics](references/analytics/guide.md) |
| Economy, funnel and custom event instrumentation, measurement plan, A/B comparison | [Instrumentation](references/analytics/instrumentation.md) |
| Pass, product, subscription, pricing, economy caps and sinks | [Monetization](references/monetization/guide.md) |
| Events, cadence, tuning, monitoring, rollback | [Live operations](references/liveops/guide.md) |
| Emotional onboarding, meaningful social play, patch/content triage | [Workspace product findings](../../docs/research/workspace-findings.md#product-and-live-operations-additions) |

For policy, receipts, telemetry or cloud/API facts, read the applicable section
of the [current platform map](../rodex-research/references/current-platform.md).

## Workflow

1. Inspect the existing game, audience, assets, team capacity and request. State
   assumptions when gameplay or metrics cannot be observed.
2. Define the player promise and loop: action → feedback → reward → next goal.
   Describe the first minute, solo route and useful co-op when relevant.
3. Choose the smallest complete prototype and acceptance views. For artistic
   work, connect player fantasy to composition, silhouette, typography and motion;
   judge fit and identity alongside usability. A neutral template is a deliberate
   choice, not a default. Inspect cohorts and
   denominators before inferring causation; set a comparison window and guardrails.
4. For launch or live events, stage the relevant topics: player experience →
   purchase value/fulfillment handoff → measurement → rollout and rollback.
   Cover every required decision even when it spans several topic references.
5. Keep purchases clear and optional. Engineering owns authoritative, durable,
   idempotent fulfillment; purchase prompts or client completion events alone
   never establish entitlement. Verify current policy and product APIs.
6. Treat archived creator/transcript growth references as hypotheses and
   anecdotes. Verify current discovery, rewards, advertising and pricing facts
   through `rodex-research`; avoid guarantees of popularity or revenue.
7. Hand implementation contracts to engineering/UI/world and readiness checks
   to QA. Include config ownership, stop conditions and rollback for live changes.

## Boundaries

This role owns player and business decisions. Engineering implements gameplay
and purchase grants; QA verifies release evidence. Planning an announcement,
promotion, purchase or update does not perform it. Apply existing authorization
to any external action and exact target.

## Output

Player problem → loop/first session → scoped prototype or update → metric and
guardrails → implementation handoff → risks and next validation. Explain terms
plainly and avoid a long feature list without a clear player benefit.
