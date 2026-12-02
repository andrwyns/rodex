# Migrating to Rodex

Rodex 3 replaces the Rodexbot 2 plugin and marketplace IDs. Install the new
package, verify its skills in a fresh session, and update saved prompts from
`rodexbot` or `rodexbot-<role>` to `rodex` or `rodex-<role>`. See the
[upgrade instructions](../SETUP.md#upgrading-from-rodexbot).

## Roblox Dev Toolkit skills

Every former topic remains covered. The eight entry points choose relevant
topic references instead of registering 24 separate skills.

| Previous skill | New role | Detailed topic |
| --- | --- | --- |
| `roblox-dev-toolkit` | `rodex` | [Coordinator](../skills/rodex/SKILL.md) |
| `roblox-docs` | `rodex-research` | [docs](../skills/rodex-research/references/docs/guide.md) |
| `roblox-game-design` | `rodex-design` | [game-design](../skills/rodex-design/references/game-design/guide.md) |
| `build-roblox-hit-game` | `rodex-design` | [Growth](../skills/rodex-design/references/growth/guide.md) |
| `roblox-analytics` | `rodex-design` | [analytics](../skills/rodex-design/references/analytics/guide.md) |
| `roblox-monetization` | `rodex-design` | [monetization](../skills/rodex-design/references/monetization/guide.md) |
| `roblox-liveops` | `rodex-design` | [liveops](../skills/rodex-design/references/liveops/guide.md) |
| `roblox-workflow` | `rodex-engineering` | [workflow](../skills/rodex-engineering/references/workflow/guide.md) |
| `roblox-architecture` | `rodex-engineering` | [architecture](../skills/rodex-engineering/references/architecture/guide.md) |
| `roblox-engineer` | `rodex-engineering` | [engineer](../skills/rodex-engineering/references/engineer/guide.md) |
| `roblox-luau-assistant` | `rodex-engineering` | [luau-assistant](../skills/rodex-engineering/references/luau-assistant/guide.md) |
| `roblox-networking` | `rodex-engineering` | [networking](../skills/rodex-engineering/references/networking/guide.md) |
| `roblox-datastore` | `rodex-engineering` | [datastore](../skills/rodex-engineering/references/datastore/guide.md) |
| `roblox-npc` | `rodex-engineering` | [npc](../skills/rodex-engineering/references/npc/guide.md) |
| `roblox-world-building` | `rodex-world` | [world-building](../skills/rodex-world/references/world-building/guide.md) |
| `roblox-ui` | `rodex-ui` | [ui](../skills/rodex-ui/references/ui/guide.md) |
| `roblox-polish` | `rodex-art` | [polish](../skills/rodex-art/references/polish/guide.md) |
| `roblox-art-direction` | `rodex-art` | [art-direction](../skills/rodex-art/references/art-direction/guide.md) |
| `roblox-audit` | `rodex-qa` | [audit](../skills/rodex-qa/references/audit/guide.md) |
| `roblox-debugger` | `rodex-qa` | [debugger](../skills/rodex-qa/references/debugger/guide.md) |
| `roblox-performance` | `rodex-qa` | [performance](../skills/rodex-qa/references/performance/guide.md) |
| `roblox-automation` | `rodex-qa` | [automation](../skills/rodex-qa/references/automation/guide.md) |
| `roblox-playtesting` | `rodex-qa` | [playtesting](../skills/rodex-qa/references/playtesting/guide.md) |
| `roblox-release` | `rodex-qa` | [release](../skills/rodex-qa/references/release/guide.md) |

## Roles and subagents

A role is a packaged skill with an interface prompt and topic index. It is not
a separate executable agent or background process. Use one role inline for a
small task. When the harness supports delegation and the user or project
authorizes it, dispatch bounded role tasks using the
[handoff contract](../skills/rodex/references/production-workflow.md).

The entry points reduce discovery overhead; the references preserve depth.
There are no old-name alias skills in 2.0 because they would restore the large
discovery list.
