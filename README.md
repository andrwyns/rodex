# Roblox Dev Toolkit

A Codex plugin that helps you plan, build, and improve Roblox games.

The toolkit gives the agent focused Roblox guidance, code examples, and practical
checks to follow. Use it to develop a game idea, build a map, write scripts, fix
bugs, or prepare an update.

**Version 1.3.0 · 24 focused skills**

[Setup guide](SETUP.md) · [Browse the skills](skills/) · [Changelog](CHANGELOG.md)

## What can it help with?

| Your task | How the toolkit helps |
| --- | --- |
| Plan a game | Define the main gameplay loop, first-time player experience, and a manageable first version. |
| Build the world | Plan maps, rooms, paths, interiors, props, and environmental details. |
| Create characters | Design enemy or companion behavior, movement, and interactions. |
| Write gameplay scripts | Organize Luau code, handle multiplayer communication, and save player progress. |
| Improve the experience | Refine menus, lighting, sound, effects, animations, and camera feedback. |
| Find and fix problems | Investigate errors, slow performance, multiplayer issues, and broken gameplay. |
| Test and prepare a release | Check player progression, mobile controls, multiplayer behavior, and launch readiness. |
| Run a live game | Plan purchases, measure player behavior, and organize events and updates. |

## Getting started

1. **Install the plugin.** Follow the [setup guide](SETUP.md) to add it through a Codex marketplace.
2. **Open your Roblox project in Codex.** Give the agent access to the relevant project files or describe how your game is organized.
3. **Describe what you need.** Include the goal, what already exists, and any problem you are seeing.

You can ask in plain language. A *skill* is a focused set of instructions for a
particular task; the agent can select the relevant skills for your request.
You can also name a skill directly when you want a specific workflow.

## Example requests

> Help me plan a small co-op Roblox game. Explain what I should build first.

> Plan a room where the player finds a key and unlocks a door. Keep the path clear and reuse my existing models.

> Add an enemy that patrols, chases the player, and returns when it loses them.

> My inventory menu is difficult to use on a phone. Help me improve it.

> Players sometimes lose their saved progress. Help me find the cause and explain the fix.

> Make a test plan to check whether a new player can complete the first level.

For bug reports, include the exact error message, relevant script, and steps
that cause the problem. For design work, include your target players, available
assets, and intended game size.

## What to expect

The toolkit guides the agent toward practical answers:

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
The toolkit checks which tools are available before relying on them.

Runtime results require actual Studio testing. The agent should distinguish
code inspection from tests it ran, and release preparation from publishing.
The plugin does not automatically publish your game.

## Credits

Some world-building, NPC, art-review, and playtesting workflows were adapted from
[Claudeblox](https://github.com/Claudeblox/claudeblox). See the
[adaptation notes](docs/claudeblox-adaptation.md) and retained
[MIT license notice](third-party/claudeblox-LICENSE.txt).

<details>
<summary><strong>For contributors: technical guides and validation</strong></summary>

The [workflow router](skills/roblox-dev-toolkit/SKILL.md) explains skill selection.
The [compatibility matrix](docs/skill-compatibility.md) describes skill boundaries,
and the [production workflow](skills/roblox-dev-toolkit/references/production-workflow.md)
covers handoffs for larger builds.

For version-sensitive Roblox APIs, limits, and policies, use `roblox-docs` and
verify the current official Creator Documentation.

Run these checks from the plugin directory:

```sh
python3 -m unittest discover -v
python3 scripts/validate_plugin.py
git diff --check
```

These checks validate the plugin's structure and documentation. They do not run
a Roblox game. See the [skill application scenarios](tests/skill_scenarios.md)
and [verification record](docs/claudeblox-verification.md) for additional evidence.

</details>
