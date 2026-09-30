# Role compatibility

Use one primary role and selectively read its topic references. Add a supporting
role for a concrete evidence need or handoff. Related topics within a role may
be staged; an arbitrary loading cap must not omit requested decisions.

| Primary role | Owns | Useful support |
| --- | --- | --- |
| `rodexbot` | Coordination and shared contracts | Relevant specialists only |
| `rodexbot-research` | Current source/API/status evidence | Owner consumes the result |
| `rodexbot-design` | Player loop, growth, metrics, economy, live operations | Engineering fulfillment, QA readiness |
| `rodexbot-engineering` | Setup, modules, Luau, remotes, data, NPC behavior | Research, world IDs, UI contract, QA |
| `rodexbot-world` | Spatial geometry, terrain, interiors, props | Engineering consumers, art, QA traversal |
| `rodexbot-ui` | Interfaces, state, responsive layout, input | Engineering authority, art assets, QA devices |
| `rodexbot-art` | Review, showcase, animation/audio/VFX/lighting | World/UI implement scoped findings; QA cost |
| `rodexbot-qa` | Diagnosis, audit, profiling, tests, release evidence | Engineering fixes, research API/mode evidence |

## Mode precedence

- Observed error/desync: QA debugger topic before any architecture rewrite.
- Measured cost: QA performance topic, baseline and comparable rerun.
- Read-only scene review: art review mode; findings do not grant implementation.
- Maps/interiors: world geometry; modules/remote contracts: engineering.
- HUD/menu motion: UI; world/NPC animation and sound: art.
- NPC decisions and damage: engineering; encounter completion: QA playtesting.
- Launch/live event: design stages loop, monetization, analytics and liveops;
  engineering handles durable grants/config, QA checks rollout/rollback.
- Current API, policy or beta: research supports the owning role. A source page
  does not establish available tools or engine support.

## Shared trust and evidence

Server authority, runtime validation, valid load/session ownership and cleanup
apply across every role. Temporary failed-load defaults are never saved.
Structural checks, screenshots, actual gameplay, hardware profiling, published
telemetry and release evidence remain separate. Delegation requires harness
support and task/project authorization with bounded scopes and inspected results.

See [migration](skill-migration.md) for all 24 previous topics and
[handoffs](../skills/rodexbot/references/role-handoff.md) for compositions.
