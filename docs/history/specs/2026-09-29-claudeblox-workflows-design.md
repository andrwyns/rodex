# Claudeblox Workflow Adaptation

## Intent

Update the existing Roblox Dev Toolkit using useful information from
`Claudeblox/claudeblox`, then verify and push to `andrwyns/roblox-dev-toolkit`.
The user authorized autonomous implementation and the push. The deliverable is
plugin guidance; changes to a game, Studio setup, or installed plugin caches are
outside this task.

## Design

Add four focused skills: `roblox-world-building`, `roblox-npc`,
`roblox-art-direction`, and `roblox-playtesting`. Keep detailed room, behavior,
review, and playtest contracts in their own references. Extend the existing
router, architecture, automation, polish, and release guidance where these
workflows meet existing ownership boundaries.

Use Claudeblox's room identity and prop manifests, script/world contracts,
layered environment production, state-machine NPCs, composition review, and
structural-versus-gameplay QA. Adapt them to the user's project and available
tools. Preserve existing models and architecture; primitives are an option.

Capability discovery precedes live Studio operations. Tool names, control
bridges, local paths, and numeric performance budgets are project-dependent.
The plugin adds no MCP server, perpetual loop, publishing credentials, or
automatic delegation. Multi-agent execution depends on user authorization or
applicable project instructions and disjoint write ownership.

## Evidence and Attribution

Record upstream commit `8c40e4942de594979d0bc1230c55999a1e565887` and the
adaptation map. Retain its MIT notice. Check changing engine facts against
current official Creator Documentation, especially pathfinding, lighting, and
Studio MCP capability descriptions. Publish plugin version `1.3.0`.

## Acceptance

- All four skills are discoverable through precise triggers and router entries.
- Room plans preserve traversal, collision, IDs/tags, and script consumers.
- NPC plans cover failure, cancellation, authority, and cleanup.
- Art review produces evidence-backed findings without scene mutation.
- Structural QA cannot imply a completed gameplay or multiplayer test.
- Missing tools and stale observations produce explicit evidence limits.
- Existing validator and full test suite pass; fresh-context application
  scenarios exercise the new guidance and adjacent routing.
- Only toolkit changes are committed and pushed; unrelated outer edits remain.

## Implementation Decision

Work in the clean submodule on `codex/claudeblox-workflows`, then fast-forward
its `main` and push after verification. This honors the named project path and
keeps the unrelated outer workspace changes intact. A separate worktree adds
no necessary isolation for this guidance-only update.
