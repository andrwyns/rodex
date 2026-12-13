# Rodex

A plugin for Codex and Claude Code that helps you plan, build, and improve Roblox games.

Rodex gives the agent Roblox guidance, code examples, and practical
checks to follow. Use it to develop a game idea, build a map, write scripts, fix
bugs, or prepare an update.

**Version 3.16.0 · 8 skills · Tested Luau building blocks · Codex and Claude Code**

[Setup guide](SETUP.md) · [Browse the skills](skills/) · [Validation guide](docs/VALIDATION.md) · [Changelog](CHANGELOG.md)

## What can it help with?

| Your task | How Rodex helps |
| --- | --- |
| Plan a game | Choose a core loop and a [first playable with a concrete playtest](skills/rodex-design/references/game-design/first-playables.md). |
| Build the world | Plan maps, rooms, paths, interiors, props, and environmental details. |
| Create characters | Design enemy or companion behavior, movement, and interactions. |
| Organize a Roblox project | Place shared modules, private server logic, templates, GUIs and live world objects using the [Explorer layout guide](skills/rodex-engineering/references/architecture/guide.md). |
| Write gameplay scripts | Handle multiplayer communication and save player progress. |
| Improve the experience | Develop a fitting visual identity and refine menus, lighting, sound, effects, animations, and camera feedback through actual player-view inspection. |
| Find and fix problems | Investigate errors, slow performance, multiplayer issues, and broken gameplay. |
| Test and prepare a release | Check player progression, mobile controls, multiplayer behavior, and launch readiness. |
| Run a live game | Plan purchases, measure player behavior, and organize events and updates. |

## Getting started

1. **Install the plugin.** In a terminal, run `codex plugin marketplace add andrwyns/rodex --ref v3.16.0`,
   then `codex plugin add rodex@rodex`. The [setup guide](SETUP.md) covers local checkouts and shows how to verify all eight roles.
   In Claude Code, run `/plugin install rodex --marketplace andrwyns/rodex`
   (or `/plugin marketplace add andrwyns/rodex`, then `/plugin install rodex@rodex`).
2. **Open your Roblox project in Codex.** Give the agent access to the relevant project files or describe how your game is organized.
3. **Describe what you need.** Include the goal, what already exists, and any problem you are seeing.

You can ask in plain language. A *skill* is a focused set of instructions for a
particular task; the agent can select the relevant skills for your request.
You can also name a skill directly when you want a specific workflow.

## Eight clear roles

| Role | What it helps with |
| --- | --- |
| [Rodex](skills/rodex/SKILL.md) | Pick the right workflow and coordinate larger tasks. |
| [Research](skills/rodex-research/SKILL.md) | Check current Roblox documentation and developer techniques. |
| [Design](skills/rodex-design/SKILL.md) | Plan gameplay, growth, purchases, metrics, and live updates. |
| [Engineering](skills/rodex-engineering/SKILL.md) | Set up projects and build Luau, multiplayer, saves, and NPC systems. |
| [World](skills/rodex-world/SKILL.md) | Build maps, rooms, terrain, paths, and props. |
| [UI](skills/rodex-ui/SKILL.md) | Create clear menus, HUDs, inventories, and device controls. |
| [Art](skills/rodex-art/SKILL.md) | Review scenes and improve lighting, animation, sound, and effects. |
| [QA](skills/rodex-qa/SKILL.md) | Find bugs, measure performance, playtest, and prepare releases. |

The previous 24 skills are organized into these roles. Their detailed topics
remain available as references, loaded only when useful. See the
[migration guide](docs/skill-migration.md) if you used the older skill names.
Roles can support subagent work when your harness provides it and your task
authorizes delegation. They also work with one agent.

## Tested building blocks

To use the [reference scripts](roblox/src/), create the folders and script instances directly in Studio Explorer, then paste in their source. The [placement guide](skills/rodex-engineering/references/architecture/guide.md) shows which service and script class to use. The tools listed in the validation guide are for running the repository checks.

- **Validated remotes** – argument checks, rate limits and safe error handling for every client request.
- **Player data** – session-locked `UpdateAsync` saves that never overwrite real data after a failed load.
- **Developer products** – purchases granted exactly once, even when Roblox delivers a receipt again.
- **Equipment** – [select an owned cosmetic and restore it after respawn](skills/rodex-engineering/references/equipment.md), including when an old character callback arrives late.
- **NPCs** – spawning, pathfinding, cancellation and cleanup.
- **Combat hits** – box hitboxes that hit each target once, cooldowns shared by players and NPCs, and bounded lag compensation that checks a client-reported hit against where both characters were at that moment.
- **Movement checks** – server-side speed, teleport, flight and noclip detection that tolerates latency, server teleports, knockback, seats and respawn, and corrects before it flags.
- **Rounds, items and startup** – a round loop with a server-time countdown, a stack-limited inventory with soft-currency purchases, ordered service startup, a cleanup owner and a state machine.

Each module has tests that run without Studio (`python3 scripts/qa.py test`),
including data store outages, two servers editing the same player, server
shutdown and malicious remote input. Mutation checks verify that the tests catch deliberately inserted bugs. The tests run in a simulation of Roblox, so a
Studio or cloud run is still needed before calling something finished.

## Rebuilding a UI from screenshots

Give the agent screenshots or mockups of a UI and it can rebuild them in
Roblox, measured from the image rather than guessed. The
[replication workflow](skills/rodex-ui/references/replication/workflow.md)
covers it:

- **Measure the reference.** Coordinate grids, pixel zooms, stroke
  thicknesses, gradient keypoints, palettes, and pixel-to-Scale conversion.
- **Write a style guide.** Colours, outline sizes, corners, fonts and
  gradients become reusable tokens.
- **Build in Studio Edit.** Rodex [authors the visual tree by hand](skills/rodex-ui/references/ui/guide.md#author-a-screen-in-studio) under StarterGui and connects client scripts for behavior. If you explicitly request a scripted GUI, [StyleKit](skills/rodex-ui/references/replication/stylekit.md) can build it from a spec.
- **Check it without Studio.** A preview is rendered and compared with the
  reference, with a colour-difference heat map.
- **Make image pieces only where needed.** Studded or striped textures, glows,
  shadows and 9-slice panels are generated as separate, reusable images. With
  an Open Cloud API key the agent can upload them; nothing is sent without
  your confirmation.

Checked against the three captured simulator UIs, every element's position and
size rebuilds within 1 pixel. On a separate interface, all 13 rectangles also
matched Studio within 1 pixel at desktop and emulated phone sizes. The
[held-out comparison](benchmark/results/ui-holdout/README.md) includes both captures
and shows where the preview fonts differ. Details are in
[validation](skills/rodex-ui/references/replication/validation.md).

## Does Rodex make agents better?

That is measured, not assumed. The [benchmark](benchmark/) gives an agent 13
realistic Roblox tasks with and without Rodex. Hidden tests then score
functionality, security, reliability, architecture, performance and
maintainability. The tests have been checked to tell good solutions from flawed
ones. **No live comparison has been run yet**, so there is no result to report.
See [VALIDATION.md](docs/VALIDATION.md) to run one.

## Example requests

> Help me plan a small co-op Roblox game. Explain what I should build first.

> Plan a room where the player finds a key and unlocks a door. Keep the path clear and reuse my existing models.

> Add an enemy that patrols, chases the player, and returns when it loses them.

> Build a cozy exploration game with a distinct visual identity. Complete one memorable player moment, inspect it in Studio, and use it to guide the rest of the experience.

> My inventory menu is difficult to use on a phone. Help me improve it.

> Build a rewards menu using the supplied playful simulator UI style. Match its fonts, outlines, gifts, and layout.

> Here are screenshots of a shop UI. Rebuild it in my game with the same colors, outlines, and layout, and make it work on phones.

> Players sometimes lose their saved progress. Help me find the cause and explain the fix.

> Make a test plan to check whether a new player can complete the first level.

For bug reports, include the exact error message, relevant script, and steps
that cause the problem. For design work, include your target players, available
assets, and intended game size.

## What to expect

Rodex guides the agent toward practical answers:

- A clear recommendation and explanation.
- Code or a plan that fits your existing project.
- Where to place scripts, models, or interface elements.
- Steps to check that the result works, with remaining limitations stated.

Important actions such as rewards, purchases, damage, and saved progress should
be validated by the server—the part of the game that players cannot directly
control. The guidance also covers mobile usability, cleanup, and performance.

## Working with Roblox Studio

The plugin provides planning and code guidance on its own. When Codex has
connected Roblox Studio tools, the agent can use the available tools to inspect,
edit, or test the requested work.

A Studio connection is configured separately. See Roblox's
[official Studio MCP guide](https://create.roblox.com/docs/studio/mcp).
Rodex checks which tools are available before relying on them.

Runtime results require actual Studio testing. The agent should distinguish
code inspection from tests it ran, and release preparation from publishing.
The plugin does not automatically publish your game.

## Production guidance

The [production guide index](docs/production-guide.md) connects ten reusable
guides to the existing roles: creative direction, architecture, game feel,
worlds, interfaces, animation/VFX, inspection, reference adaptation and QA.
The method favors choices specific to your game, followed by a complete
representative moment, player-view critique and targeted refinement.

The accompanying [280-file Anime Bros audit](docs/research/anime-bros/FILE_INDEX.md)
records the observed basis and its limits. Supplemental workspace findings
include farming architecture and editable/portable UI integration. These are
guidance and dated evidence; original game code and assets are not bundled.
The [historical verification records](docs/history/verification-records.md)
describe the manual reviews made for this guidance.

## Research library

The [simulator UI reference](skills/rodex-ui/references/simulator-ui/guide.md)
documents three supplied Studio interfaces: rewards, trading, and an item shop.
It includes five screenshots, exact properties for 609 instances, image asset
mappings, and the trade animation timings. Use it to match the examples or
adapt their style to your game. Gameplay systems still need implementation
and testing.

The [knowledge index](docs/research/README.md) links to dated official Roblox
documentation, recent DevForum discussions, and UI references from Roblox
experiences. UI guidance explains how to build similar interaction patterns
with your own assets. Changing APIs, policies, beta features, and popularity
claims should be checked again when used.

## Credits

Some world-building, NPC, art-review, and playtesting workflows were adapted from
[Claudeblox](https://github.com/Claudeblox/claudeblox). See the
[adaptation notes](docs/claudeblox-adaptation.md) and retained
[MIT license notice](third-party/claudeblox-LICENSE.txt).

<details>
<summary><strong>For contributors: technical guides and validation</strong></summary>

The [workflow router](skills/rodex/SKILL.md) explains skill selection.
The [compatibility matrix](docs/skill-compatibility.md) describes skill boundaries,
and the [production workflow](skills/rodex/references/production-workflow.md)
covers handoffs for larger builds.

For version-sensitive Roblox APIs, limits, and policies, use `rodex-research` and
verify the current official Creator Documentation. The [claims registry](docs/claims/claims.json)
records which facts were checked, against which source, and when.

To reproduce CI locally, install its Python dependencies and pinned Luau tools,
then run the [validation commands](docs/VALIDATION.md#reproduce-ci-locally).
The guide also covers benchmark and routing evaluations.
Older manual reviews are kept in the [historical records](docs/history/verification-records.md).

</details>
