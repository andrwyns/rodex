---
name: build-roblox-hit-game
description: Build, evaluate, and improve Roblox games for platform performance using a research-backed workflow covering demand signals, game concept selection, core loops, onboarding, retention, discovery, packaging, monetization, production execution, viral growth, and AI-assisted development. Use when Codex is asked to design a Roblox game, improve an existing Roblox experience, choose features, plan launch/iteration, audit retention or monetization, create Roblox game requirements, or prioritize changes intended to perform better on the Roblox platform.
---

# Build Roblox Hit Game

## Core Rule

Use this skill to turn Roblox platform research into practical game decisions. Inspect the current project or concept first, load only the relevant reference notes, then produce concrete changes, plans, or implementation guidance.

Do not treat the notes as current Roblox policy. For current platform rules, safety, advertising, monetization, age guidelines, or marketplace behavior, verify against current Roblox documentation before making definitive claims.

## Workflow

1. Identify the task type:
   - New game concept or market choice.
   - Existing game audit.
   - Core loop, progression, or feature design.
   - Onboarding, retention, analytics, or iteration.
   - Title, thumbnail, CTR, launch, or discovery.
   - Monetization or economy.
   - Production planning or AI-assisted implementation.

2. Inspect the available game artifacts before advising:
   - For code tasks, inspect the Roblox project structure and existing Luau systems.
   - For design tasks, identify fantasy, target audience, player actions, rewards, progression, social pressure, and current metrics if available.
   - For live-game tasks, ask for or infer baseline metrics only where needed; distinguish assumptions from known data.

3. Read the relevant references:
   - Start with `references/overview.md` for the repeated high-level cycle.
   - Use the reference map below to load only the notes needed for the current decision.
   - Use `references/checklist.md` as the final review gate for broad game/design recommendations.

4. Convert research into action:
   - Name the exact demand signal or player problem.
   - State the core fantasy in one sentence.
   - Define the repeated loop as `act -> feedback -> reward -> upgrade/unlock -> stronger action`.
   - Make the first 60-120 seconds match the thumbnail/title promise.
   - Prioritize the weakest measurable step instead of adding unrelated content.
   - Keep server-authoritative gameplay state and validate client requests when editing code.

5. Validate the result:
   - For code edits, run available Luau/project validation and inspect affected remotes, rewards, purchases, damage, inventory, and saved data.
   - For design output, include the assumptions, the intended metric impact, and how to measure whether the change worked.
   - For launch/monetization advice, separate research-derived heuristics from current Roblox rules that need verification.

## Reference Map

- `references/market-research.md`: Use for game idea selection, competitor scans, proven demand signals, market gaps, and deciding whether a concept is worth building.
- `references/game-design.md`: Use for core fantasy, core loops, progression, player choice, social mechanics, and making moment-to-moment play satisfying.
- `references/onboarding-retention.md`: Use for first session design, tutorial flow, funnel events, D1/D7 retention thinking, bounce diagnosis, and update hypotheses.
- `references/discovery-launch.md`: Use for launch strategy, controlled acquisition, discovery signals, traffic source comparison, and scaling decisions.
- `references/packaging-ctr.md`: Use for titles, thumbnails, icons, detail page imagery, CTR, and aligning packaging with gameplay.
- `references/monetization.md`: Use for gamepasses, developer products, economy balance, purchase timing, payer conversion, ARPPU, and avoiding pay-to-skip-the-game design.
- `references/production-hiring.md`: Use for milestones, team execution, scope control, contributor tests, and production risk.
- `references/viral-growth.md`: Use for social sharing, status display, competitive pressure, trends, and viral mechanics.
- `references/ai-development.md`: Use for AI-assisted Roblox development workflows, code review expectations, and validating generated work.
- `references/design-seminar-notes.md`: Use when deeper game design theory is needed, especially motivation, player psychology, and design critique.
- `references/source-summaries.md`: Use when tracing a recommendation back to the source-note framing.
- `references/checklist.md`: Use as a final broad audit checklist before delivering major recommendations.

## Output Patterns

For a new game concept, provide:

- Demand signal.
- Target player and fantasy.
- Core loop.
- First 120 seconds.
- Progression and social hooks.
- Monetization fit.
- Launch test and first metrics to watch.
- Biggest risks and smallest prototype to validate them.

For an existing game audit, provide:

- Current loop diagnosis.
- Mismatch between packaging, tutorial, and real gameplay.
- Weakest likely funnel or retention point.
- Prioritized fixes with expected metric impact.
- Instrumentation or validation needed.

For implementation work, preserve the project architecture and implement only the targeted change. Gameplay rewards, purchases, damage, inventory, and saved data must remain server-authoritative.
