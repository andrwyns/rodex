# Migrating to Rodexbot 2.0

`roblox-dev-toolkit` is now `rodexbot`. The GitHub repository is
`andrwyns/rodexbot`; new setup examples use `plugins/rodexbot`. Existing clone
folders may keep their old names when the marketplace source path matches.
Plugin installation and skill names change.

Install `rodexbot@personal` from the updated marketplace. Disable or remove the
older installed copy after switching. Update project instructions and saved
prompts that explicitly name the old skills. See [setup](../SETUP.md).

## Old skills and their new homes

Every former topic remains covered. The eight entry points choose relevant
topic references instead of registering 24 separate skills.

| Previous skill | New role | Detailed topic |
| --- | --- | --- |
| `roblox-dev-toolkit` | `rodexbot` | [Coordinator](../skills/rodexbot/SKILL.md) |
| `roblox-docs` | `rodexbot-research` | [docs](../skills/rodexbot-research/references/docs/guide.md) |
| `roblox-game-design` | `rodexbot-design` | [game-design](../skills/rodexbot-design/references/game-design/guide.md) |
| `build-roblox-hit-game` | `rodexbot-design` | [Growth](../skills/rodexbot-design/references/growth/guide.md) |
| `roblox-analytics` | `rodexbot-design` | [analytics](../skills/rodexbot-design/references/analytics/guide.md) |
| `roblox-monetization` | `rodexbot-design` | [monetization](../skills/rodexbot-design/references/monetization/guide.md) |
| `roblox-liveops` | `rodexbot-design` | [liveops](../skills/rodexbot-design/references/liveops/guide.md) |
| `roblox-workflow` | `rodexbot-engineering` | [workflow](../skills/rodexbot-engineering/references/workflow/guide.md) |
| `roblox-architecture` | `rodexbot-engineering` | [architecture](../skills/rodexbot-engineering/references/architecture/guide.md) |
| `roblox-engineer` | `rodexbot-engineering` | [engineer](../skills/rodexbot-engineering/references/engineer/guide.md) |
| `roblox-luau-assistant` | `rodexbot-engineering` | [luau-assistant](../skills/rodexbot-engineering/references/luau-assistant/guide.md) |
| `roblox-networking` | `rodexbot-engineering` | [networking](../skills/rodexbot-engineering/references/networking/guide.md) |
| `roblox-datastore` | `rodexbot-engineering` | [datastore](../skills/rodexbot-engineering/references/datastore/guide.md) |
| `roblox-npc` | `rodexbot-engineering` | [npc](../skills/rodexbot-engineering/references/npc/guide.md) |
| `roblox-world-building` | `rodexbot-world` | [world-building](../skills/rodexbot-world/references/world-building/guide.md) |
| `roblox-ui` | `rodexbot-ui` | [ui](../skills/rodexbot-ui/references/ui/guide.md) |
| `roblox-polish` | `rodexbot-art` | [polish](../skills/rodexbot-art/references/polish/guide.md) |
| `roblox-art-direction` | `rodexbot-art` | [art-direction](../skills/rodexbot-art/references/art-direction/guide.md) |
| `roblox-audit` | `rodexbot-qa` | [audit](../skills/rodexbot-qa/references/audit/guide.md) |
| `roblox-debugger` | `rodexbot-qa` | [debugger](../skills/rodexbot-qa/references/debugger/guide.md) |
| `roblox-performance` | `rodexbot-qa` | [performance](../skills/rodexbot-qa/references/performance/guide.md) |
| `roblox-automation` | `rodexbot-qa` | [automation](../skills/rodexbot-qa/references/automation/guide.md) |
| `roblox-playtesting` | `rodexbot-qa` | [playtesting](../skills/rodexbot-qa/references/playtesting/guide.md) |
| `roblox-release` | `rodexbot-qa` | [release](../skills/rodexbot-qa/references/release/guide.md) |

## Roles and subagents

A role is a packaged skill with an interface prompt and topic index. It is not
a separate executable agent or background process. Use one role inline for a
small task. When the harness supports delegation and the user or project
authorizes it, dispatch bounded role tasks using the
[handoff contract](../skills/rodexbot/references/production-workflow.md).

The entry points reduce discovery overhead; the references preserve depth.
There are no old-name alias skills in 2.0 because they would restore the large
discovery list.
