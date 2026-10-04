# Bounded Roblox Production Workflow

Use for a whole experience or a feature crossing code, world, presentation,
and QA. Skip stages that do not serve the requested acceptance criteria.

## Shared Brief

Keep one project-owned brief with core loop and first playable route; module
and state ownership; remote contracts; room connections and typed world IDs;
target devices and measured budgets; required assets; acceptance cases; and
current blockers. For substantial artistic work, include palette roles, shape
language, typography, motion rhythm, focal hierarchy and actual acceptance views.
Use [the game-development method](production/game-development.md) and the
[topic index](../../../docs/production-guide.md) for selective detail.
Existing project documents take precedence over new folders
such as `gamemaster/`. Record unresolved assumptions rather than inventing
inspected facts.

## Handoffs

| Stage | Deliverable | Gate for dependent work |
| --- | --- | --- |
| Design/architecture | Player route, system ownership, script/world contracts | Consumers agree on paths, IDs, values, and responsibilities |
| Code and blockout | Functional systems and traversable geometry | Inspect both ends of contracts; test critical interactions |
| Interior/details/props | Room blueprint and scoped asset manifest | Clear routes, reachable objects, local/total budget |
| Audio/VFX/lighting | Motivated environmental layers | Readability, coverage, cleanup, representative-device cost |
| Art direction | Read-only view-based findings | Address scoped findings; re-review affected views |
| NPC/narrative | Required encounters or optional story beats | Navigation, server authority, lifecycle, route readability |
| Review/playtest | Code findings plus separate structural/gameplay results | Critical player route completed; unresolved coverage explicit |
| Release | Target, fresh evidence, blockers, rollout/rollback | Readiness and authorized publication scope established |

For a new game or presentation pass, build a complete representative player
moment early: interaction, authority, pose/effect/UI and return. Inspect it in
the intended view before expanding the content. Finish the rest of the requested
scope at that established bar; the slice alone is not the whole deliverable.
Record observe → diagnose → revise → verify decisions against the largest
specific mismatches rather than adding decoration without resolving hierarchy.

Ordering follows dependencies, not a fixed genre pipeline. NPC implementation
can start from agreed geometry; encounters must be retested after geometry
changes. Audio/VFX can be developed together when their write ownership is
separate; shared lighting settings need one owner.

## Execution and Progress

Default to inline work using available tools. If the user or applicable
project instructions authorize delegation, give each worker a bounded brief,
explicit write paths, dependencies, acceptance cases, and evidence contract.
Disjoint rooms can be independent; shared tags, scripts, lighting, and budgets
require an owner. Read every result and verify the handoff before accepting it.

For longer tasks, keep a compact record: requested outcome, completed work,
current evidence/build, pending bugs with repro/owner, and the next necessary
step. Reuse existing task tracking. Stop after acceptance or a concrete blocker;
do not create indefinite cycles or rewrite agent instructions autonomously.

When failures recur, distinguish unclear instructions, missing/stale context,
and architecture/implementation defects. Confirm with repeated evidence and
fix the responsible layer. This workflow diagnosis is separate from
`rodexbot-design`, which measures player behavior and game performance.
