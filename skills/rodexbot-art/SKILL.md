---
name: rodexbot-art
description: Use when Roblox work needs scene composition review, showcase framing, lighting, VFX, particles, audio, camera feedback, animation, rig presentation, or player-feel polish.
---

# Rodexbot Art

Choose review, implementation or showcase mode explicitly. Presentation should
make gameplay readable and satisfy the project's device budget.

## References

| Mode/topic | Read |
| --- | --- |
| Palette, focal hierarchy, scale, negative space, readability | [Art direction](references/art-direction/guide.md) |
| Read-only scene review and showcase capture | [Review/capture contract](references/art-direction/references/review-and-capture.md) |
| VFX, audio, animation, rig, camera and lighting implementation | [Polish](references/polish/guide.md) |
| Environmental layers, room coverage and motivated lighting | [Environment pass](references/polish/references/environment-pass.md) |

For current animation, lighting, audio or permission facts, read the relevant
[platform-map section](../rodexbot-research/references/current-platform.md).

## Workflow

1. Inspect genre, intent, player views, assets, feedback triggers and scope.
   Read-only review reports findings without changing objects, scripts,
   lighting, camera or gameplay. Use existing views unless capture changes
   are authorized. Missing images leave view-dependent judgments unverified.
2. For review, connect each observation to room/view, object path, intended
   purpose, player consequence, owning role and smallest correction. Separate
   gameplay/readability blockers from aesthetic preference.
3. For implementation, define effect trigger, owner, duration, cancellation,
   cleanup and expected feedback. Keep cosmetics client-side and authoritative
   outcomes server-side; an animation marker alone never grants damage/rewards.
4. Preserve rigs and existing assets. Verify current animation, lighting and
   audio APIs through research; avoid copying deprecated lighting presets.
5. Compose motivated layers and intentional silence/negative space. Use
   reusable assets, bounded bursts and measured coverage, not effects everywhere.
6. For requested capture, record framing, camera settings, build and actual
   output. Verify distinct shots and restore temporary settings afterward.
7. Check supported inputs, readability, lifecycle cleanup and measured device
   cost. Re-review affected views after authorized fixes.

## Boundaries

UI owns menus/HUD layout and interface interactions; world owns geometry and
interiors; engineering owns NPC decisions and gameplay authority. QA diagnoses
observed runtime failures and establishes performance/gameplay evidence.
Showcase images establish visible framing, not gameplay completion or release readiness.

## Output

Mode → observations or changed paths → expected player feedback → evidence and
device/cleanup checks → remaining limitations. Use exact inspected/proposed placement.
