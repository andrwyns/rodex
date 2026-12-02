# Roblox knowledge and research

Reviewed 2026-09-29. This library helps the agent find current evidence and
useful techniques without loading an entire manual for every request.

| Research | Coverage | Use it for |
| --- | --- | --- |
| [Official documentation review](official-docs-review.md) | 49 primary documents across 17 areas | APIs, execution context, security, persistence, assets, testing and production |
| [Official source ledger](official-source-index.json) | URL, check date, supported fact and limitation for each document | Inspectable provenance and future refresh |
| [DevForum review](devforum-review.md) | 18 topics; 14 first published within the previous year, four foundational | Current techniques, announcements, tradeoffs and corrected older advice |
| [UI experience references](ui-reference-review.md) | Eight varied experiences, dated chart observation and separately observed UI | Adapt layout and interaction patterns using original assets |
| [Workspace findings](workspace-findings.md), integrated 2026-10-03 | Production audits, farming architecture, UI implementations and existing growth coverage | Selective, genre-adaptive patterns with explicit evidence limits |
| [Anime Bros audit](anime-bros/FILE_INDEX.md), reviewed 2026-10-03 | 280 original files, 15 images, embedded sources and one binary structural/source review | Inspectable basis for [production guidance](../production-guide.md), not a claim of fresh runtime proof |

The [roblox-game-skill review snapshot](https://github.com/brockmartin/roblox-game-skill/tree/3f38c3f6cce34d325b7e504bb7f39f41051d4c47) informed topic selection for genre prototypes, equipment, code review and purchase-flow audits. The examples and implementation here were written for this plugin.

## Quick navigation

- [Current platform map](../../skills/rodexbot-research/references/current-platform.md):
  execution, trust, data/receipts, NPCs/streaming, UI/input/chat, animation/audio,
  assets/lighting, tests/cloud/publishing, telemetry and feature status.
- [Community technique decisions](../../skills/rodexbot-engineering/references/community-techniques.md):
  ECS, session wrappers, remote dispatch, unreliable snapshots, server authority,
  streaming, native code and parallel execution.
- [UI implementation recipes](../../skills/rodexbot-ui/references/interface-patterns.md):
  HUD hierarchy, inventory model/virtualization, modal focus/Back, server action
  state, localization and accessibility.

## How to use the evidence

Start with the owning role and the relevant reference section. Read the primary
source when its precise behavior matters. Distinguish official guarantees,
dated announcements, community suggestions, observed UI and inferred implementation.
Source conflicts and uncertainty remain explicit; roadmap dates are plans.

Recheck changing APIs, quotas, policies, beta availability and popularity at
use time. Record URL, check date, target context, changed guidance and the
targeted scenario rerun. A local snapshot has a revision/date, not permanent
authority over current live docs.

This is substantial, bounded research. It does not certify every Roblox API,
all forum replies, current UI of every listed game, or runtime correctness.
Raw downloads stayed in the temporary researcher workspace; the plugin ships
the synthesized reports, source URLs and official ledger. No live game was
edited, tested, published or purchased during this research.
