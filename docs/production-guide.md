# Roblox production guidance

Rodexbot 2.2 adds a reusable production method derived from the workspace's inspected Roblox projects. It applies to different genres: choose the game's own player promise, visual language and interaction rhythm instead of copying an anime roster, comic panel layout or simulator template.

## Use the guidance

Ask Rodexbot for the requested outcome. For a new game or substantial presentation pass, the coordinator loads [game development](../skills/rodexbot/references/production/game-development.md), then the owning roles load their relevant topic. A narrow fix uses only relevant guidance.

| Need | Owning role and guide |
| --- | --- |
| Whole experience and completion standard | [Coordinator: game development](../skills/rodexbot/references/production/game-development.md) |
| Distinct identity, player promise and representative scope | [Design: creative direction](../skills/rodexbot-design/references/production/creative-direction.md) |
| Architecture, authority and migration | [Engineering: systems and ownership](../skills/rodexbot-engineering/references/production/systems-and-ownership.md) |
| Timed interactions, individuality and responsive feel | [Engineering: actions and game feel](../skills/rodexbot-engineering/references/production/actions-and-game-feel.md) |
| Player-view composition and safe asset adaptation | [World: composition and assets](../skills/rodexbot-world/references/production/world-composition-and-assets.md) |
| Authored menus, state, portrait staging and device layout | [UI: interface and presentation](../skills/rodexbot-ui/references/production/interface-and-presentation.md) |
| Pose/contact, VFX, sound, titles and cinematic return | [Art: animation, VFX and cinematics](../skills/rodexbot-art/references/production/animation-vfx-and-cinematics.md) |
| Bounded Studio inspection helpers and refinement | [Coordinator: build, inspect, refine](../skills/rodexbot/references/production/build-inspect-refine.md) |
| Faithful comparison and selective reference adaptation | [Coordinator: reference adaptation](../skills/rodexbot/references/production/reference-adaptation.md) |
| Evidence, fixtures, regressions and handoff | [QA: validation and handoff](../skills/rodexbot-qa/references/production/validation-and-handoff.md) |

> Use Rodexbot to build this game's distinctive identity and a complete representative player moment. Fit the direction to my audience, genre and constraints. Inspect the actual player view, correct the largest specific mismatches, and complete the requested scope. Preserve existing architecture and server authority. Report what was observed and what remains untested.

These references transfer decisions and workflows. They do not install Studio tooling, grant publishing permission, transfer the source game's assets, or guarantee a particular artistic result.

## What changed in production decisions

- Artistic quality is part of requested delivery. Establish composition, shape, palette, typography and motion choices specific to the brief, then inspect them before repeating content.
- Gameplay authority and presentation share explicit identities and timing. Attempt effects, confirmed outcomes, prediction, denial, late arrival, cancellation and return are separate contracts.
- Inspectable previews use stable names, bounded lifetime and restoration. A fixed-time pose or effect grid answers a narrow question; it does not prove live feel.
- Imported content is isolated and selected. Inspect its code before enabling it, retain provenance, adapt the needed layers and keep existing gameplay ownership.
- Refine a diagnosed mismatch rather than continually adding decoration. Visibility-aware measurements avoid treating hidden reveal text as a player-visible clipping bug.
- Describe the build being inspected. Source mirrors, a binary save and the active Studio session can be different revisions; check before replacing anything.

## Source basis and limits

The [workspace findings](research/workspace-findings.md) record farming research, broader UI construction families, existing transcript coverage and remaining limitations. [Persistent-world patterns](../skills/rodexbot-engineering/references/workspace-patterns.md) cover identity, modifier/offline clocks, stock windows and recoverable transfers. [UI preview and bootstrap patterns](../skills/rodexbot-ui/references/production/workspace-patterns.md) record installed versus generated ownership and portable verification from the shop projects.

The Anime Bros case study reviewed **280 original files**, including embedded source snapshots, **15 images** and structural/source inspection of one binary place. The [complete file index](research/anime-bros/FILE_INDEX.md) and [machine-readable audit manifest](research/anime-bros/audit-manifest.json) identify the audited versions. The plugin includes findings and guides, not the game code or assets.

- [Continuation and inherited baseline](research/anime-bros/CLAUDE_CONTINUATION_REVIEW.md)
- [Revival and ultimate integration](research/anime-bros/REVIVAL_AND_ULTIMATES_REVIEW.md)
- [Fluid production and refinement](research/anime-bros/FLUID_PUSH_REVIEW.md)
- [Version 4 comparison and binary inspection](research/anime-bros/V4_AND_BINARY_REVIEW.md)

The records distinguish an inherited Claude-associated reference, Codex revival work and later adaptation passes. They support observable implementation decisions, not private reasoning. Historical Studio checks were not rerun for this plugin update. Static images do not prove continuous motion or audio; emulators do not prove physical-device feel; source exports do not prove a complete place backup or publication.
