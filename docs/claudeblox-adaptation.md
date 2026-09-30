# Claudeblox Adaptation Notes

Reviewed on 2026-09-29. Source:
[Claudeblox/claudeblox](https://github.com/Claudeblox/claudeblox), revision
[`8c40e4942de594979d0bc1230c55999a1e565887`](https://github.com/Claudeblox/claudeblox/tree/8c40e4942de594979d0bc1230c55999a1e565887).

Rodexbot adapts workflow ideas into eight broad roles with detailed, harness-neutral references.
It does not bundle Claudeblox's agent runtime, bridge, or Studio integration.
Guidance is rewritten for the existing toolkit's ownership and evidence rules.
The upstream [MIT notice](../third-party/claudeblox-LICENSE.txt) is retained.

## Adaptation Map

Upstream paths below are relative to the pinned repository revision.

| Upstream source | Useful information | Toolkit destination |
| --- | --- | --- |
| `.claude/agents/world-builder.md` | Traversal-first geometry, doorway openings, typed tags/attributes, room verification | `rodexbot-world` and room blueprint |
| `.claude/agents/interior-designer.md` | Room identity, spatial logic, focal hierarchy, object manifests, condition narrative | Room blueprint and planning-only mode |
| `.claude/agents/detail-architect.md`, `.claude/agents/set-dresser.md` | Separate infrastructure and prop layers, continuity, deliberate clusters | World-building workflow and composition handoffs |
| `.claude/agents/enemy-designer.md` | Perception/navigation/state-machine integration with existing game systems | `rodexbot-engineering` NPC topic and behavior contract |
| `.claude/agents/lighting-director.md`, `.claude/agents/sound-designer.md`, `.claude/agents/vfx-designer.md` | Motivated lighting, audio layers, effects budgets and area coverage | `rodexbot-art` polish topic environment pass |
| `.claude/agents/art-director.md` | Read-only palette, focal, scale, negative-space, readability, atmosphere review | `rodexbot-art` review mode and review contract |
| `.claude/agents/story-teller.md` | Optional environmental clues tied to room identity | World-building narrative fields; gameplay authority preserved |
| `.claude/agents/roblox-playtester.md` | Expected manifest versus actual structure, classes/values, bidirectional script/world checks | `rodexbot-qa` playtesting topic structural phase |
| `.claude/agents/computer-player.md` | Goal-based gameplay, fresh observations, action-result feedback, reproducible blockers | Playtesting gameplay phase and bounded session contract |
| `.claude/agents/showcase-photographer.md` | Camera framing, shot provenance, distinct captures, actual output checks | Art-direction showcase reference |
| `CLAUDE.md`, `.claude/agents/roblox-architect.md` | Shared architecture, verification between stages, durable handoffs | Router production workflow and architecture integration |
| `.claude/agents/analytics.md` | Distinguish instruction, context, and architecture failures | Production-workflow retrospective, separate from player analytics |
| `.claude/agents/general-purpose-luau-notes.md` | Tool assumptions and lifecycle/placement pitfalls | Capability discovery and specialist verification |
| `scripts/game_bridge.py`, `scripts/AgentControl.lua`, `scripts/GameStateBridge.lua` | Observation/action bridge concept | Optional test-harness contract only; no upstream scripts shipped |

## Deliberate Changes

- Skills run inline with available tools. Delegation remains conditional on
  user/project authorization, with bounded tasks and disjoint write ownership.
- Work ends at requested acceptance or a concrete blocker. The upstream
  perpetual controller and self-modifying prompt cycle are excluded.
- Paths, IDs, tags, rig types, and performance budgets come from the project.
  Windows paths, fixed ports, horror-specific defaults, and fixed part counts
  are excluded. Existing meshes/models remain valid assets.
- Runtime quality is judged by behavior and evidence, never script line counts,
  folder names alone, or presence of API keywords.
- Publishing readiness is separate from authorization to publish. Existing
  authorization persists; plugin installation does not authorize external actions.
- Tool names and schemas are discovered live. This plugin registers no MCP
  server and installs no keyboard watcher, camera override, or HTTP bridge.

## Current Platform Evidence

Official docs checked during adaptation:

- [Pathfinding](https://create.roblox.com/docs/characters/pathfinding): path
  computation/status, agent parameters, waypoint following, and blocked paths.
- [Global lighting](https://create.roblox.com/docs/environment/lighting):
  current lighting guidance; do not copy upstream `Lighting.Technology` presets.
- [Studio MCP](https://create.roblox.com/docs/studio/mcp): connection and
  capability guidance. Actual exposed tool schemas remain the execution contract.

These checks establish documentation evidence for the guidance. They do not
establish that a game was built or tested in Studio.

## Role consolidation in 2.0

Claudeblox main was refreshed and remained at the pinned revision above.
Rodexbot groups related ownership into [eight roles](skill-migration.md), with
[bounded handoffs](../skills/rodexbot/references/role-handoff.md). Its authored
agent prompts informed coordination; Rodexbot ships skill interface metadata
and guidance, without registering or installing a separate autonomous runtime.
