# Roblox Analytics

## Topic scope

Do not use for pricing or purchase design, timed-event operations, or generic design without metrics.

Use this topic for metric-driven game improvement.

## Focus

- Retention, engagement, acquisition, demographics, feedback, and monetization.
- Day 1, Day 7, and Day 30 retention.
- Session time, DAU, and revenue signals.
- Experiments for onboarding, progression, store, and pricing changes.
- Creator Hub analytics dashboards and KPI benchmarking. Promise an automated query/export only after verifying its exact endpoint, availability, auth scope and resource permissions.
- Use metrics to decide what to build next instead of guessing.

## Workflow

1. Decide what question you are trying to answer.
2. Pick the smallest metric that reflects that question.
3. Check retention first if players are not coming back.
4. Check engagement and session time if players join but do not stay.
5. Check monetization metrics only after the core loop is healthy.
6. Use experiments when you need to compare two versions of a change.
7. Compare results by cohort or source when the question depends on where players came from.
8. Translate the number into the next product decision.

## Output

- State which metric matters and why.
- Explain what a good or bad move in that metric probably means.
- Keep the advice tied to one next decision.
- Name the actual dashboard or verified API. AnalyticsService ingestion requires documented server/published context; Studio tests alone do not establish that events reached production analytics.
- For event design, limits, the Telemetry module and a measurement plan template, read [Instrumentation](instrumentation.md).
