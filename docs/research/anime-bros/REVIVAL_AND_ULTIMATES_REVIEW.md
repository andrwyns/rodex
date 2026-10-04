# Revival and ultimates review

## Scope, method, and attribution

This retrospective review inspected **79 original files** under `projects/anime-bros/src` (16), `revival` (38), and `ultimate-push` (25): **70 text files and nine PNGs**. Every text file was inspected in full, including embedded Luau sources, source backups, provenance, and historical QA. All nine PNGs were visually inspected. The ledger below names every file exactly, relative to `projects/anime-bros/`.

Inspection used full text reads, full JSON parsing, normalized whole-source comparisons, and complete inspection of unique source bodies and differing historical lines. For duplicated source bodies, LF newline/outer-whitespace normalization established identity with an already inspected body. Unchanged blocks in earlier snapshots were compared against inspected copies; all differing original blocks were read. This avoids counting repeated text as a new implementation while preserving each file's role and status. No archived builder, runtime script, installer, or test was executed.

This review **did not** open or modify Studio, test gameplay, fetch assets, rerun historical assertions, save/export a place, or publish. Historical outcomes below are attributed to the archive. Source inspection can verify implementation and correspondence; it cannot retroactively reproduce those outcomes.

The project README labels the R6 AnimeClash work a **Codex revival**, implemented in place **98301513305746**, with a separate 100x place used for comparison (`README.md:1–3,31–43`). These files must not be relabeled as the original Claude build. Earlier snapshots/backups establish prior source states, not an inferred author. The later ultimate pass targets **Anime Bros (100x cooler), place 90995663286709**, using R15 Smash architecture (`ultimate-push/README.md:3`). It is a distinct integration task, not a continuation of the same place or a drop-in upgrade for the R6 source export.

## Timeline and evidence boundaries

| Pass | Observable work | Evidence and limits |
| --- | --- | --- |
| Pre-revival source state | Fifteen embedded runtime sources; separate combat, animation, input, UI, and pre-AI backups | Source history, not a complete original place backup; authorship not inferred |
| Revival, 2026-10-02 | R6 AnimeClash scene/UI/combat/animation/effects/audio integration, CPU corrections; final 16 source exports | Historical compile/fixture/live-route records and nine images; single human plus CPU; local .rbxl export unconfirmed |
| Ultimate push, 2026-10-03 | R15 Smash actual-arena anticipation actors, camera/title/effect handoff, shared server deadlines; final 11 mirrors | Historical two-client Studio assertions and source-match JSON; controlled setup; no PNGs here for a new visual verdict; no place-file save or publication |

The snapshot comparisons performed in this review found:

- `revival/final-scripts.json`: all **16** embedded sources match the corresponding inspected `src/` exports after newline/outer-whitespace normalization.
- `revival/before-scripts.json`: **15** embedded sources. Unique earlier Audio, client Main, Effects, and MatchService blocks were inspected; common blocks matched inspected exports/backups. MoveDefinitions is an added final source.
- `ultimate-push/integration-scripts.json`: all **11** sources match the final inspected `ultimate-push/src/` mirrors under the same normalization.
- `ultimate-push/live-core.json`: **five** earlier sources. CoreCamera and UI match final bodies; all old differing HUD, Combat, and SmashClient blocks were inspected.
- Eight revival source/export pairs and the two final ultimate-effects copies match under that normalization. The Input backup's differences from the final source were inspected separately.

These are fresh **file-content comparisons**, not fresh Studio compile or runtime checks. The archive's `source-validation.json` records its own historical checks.

## Supported production findings

| Finding | Supporting paths and lines | Interpretation |
| --- | --- | --- |
| Preserve gameplay while improving art | `revival/PLAN.md:10–14`; `revival/world/build-world.luau:16–19,147–159`; `revival/world/provenance.json:112–122` | Decoration ownership and collision contracts were separated. Historical transform checks support preservation; builder intent alone would not. |
| Give props contextual purpose and keep background quiet | `revival/world/build-world.luau:45–56,102–146`; `revival/world/provenance.json:163–171`; `revival/QA-art.md:15,35–37` | Ruins/vehicles/signs fit the scene, while later grading reduced background competition. One conspicuous figure remained. |
| Fall back at the failed asset boundary | `revival/world/build-world.luau:113–120`; `revival/world/provenance.json:46–54` | A failed vending mesh led to a localized authored replacement. |
| Imported packages require source inspection and sanitation | `revival/TOOLBOX.md:9–15`; `revival/toolbox-vfx-source-audit.json:1`; `ultimate-push/effects/install-toolbox-layers.luau:21–45` | The revival retained 33 removed source containers as audit text. One chain indirectly derives a module target from metadata. Isolation is supported; malicious intent is not established. |
| Provenance should cover adoption, rejection, and unknowns | `revival/world/provenance.json:24–54`; `revival/combat/PROVENANCE.md:9–13`; `ultimate-push/effects/PROVENANCE.md:7–24`; `ultimate-push/effects/ARENA_ADOPTION.json:1–100` | Accepted content IDs and sanitization are recorded; some older animation IDs and creators remain unknown. Asset lists do not prove permission or reconstruct all scene adaptations. |
| Keep combat decisions on the server | `src/ReplicatedStorage/AnimeClash/MatchRules.luau:4–9`; `src/ServerScriptService/AnimeClash/CombatService.luau:19–99`; `src/ServerScriptService/AnimeClash/MatchService.luau:102–122` | Input validation, bounded requests, server-selected definitions, damage, and cancellation remain distinct from client animation/effects. This is source evidence, not a live exploit audit. |
| Fix the actual integration seam | `revival/combat/REVIEW.md:7–14`; `revival/combat/PROVENANCE.md:27–29`; `src/ServerScriptService/AnimeClash/MatchService.luau:10–55` | Pending facing, busy CPU jumps, KO cancellation, and clock drift were reviewed; CPU descent became a pure plan with targeted tests. |
| Animation coverage is distinct from visual quality | `revival/combat/PROVENANCE.md:9–23`; `revival/combat/BuildAnimations.luau:1–25,79–95`; `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Animation.luau:4–9,39–65` | The archive records 96 clips and normalized action timing/hitstop handling. Counts and clock tests do not establish choreography quality in every match. |
| Use clear transient ownership and bounded cancellation | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Effects.luau:11–49,330–361`; `revival/VALIDATION.md:12–13` | Action-group ownership and limits address leaks; historical cancellation initially left nine objects, then cleared. Bounded stress results are not frame-time benchmarks. |
| Mobile layout and mobile control feel need separate evidence | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Input.luau:34–40,60–119`; `revival/VALIDATION.md:26,48–49` | Final source includes 44-pixel targets, release handling, and a bounded input sampler. Emulated captures show layout; physical touch/gamepad usability remains unverified. |
| Critique should correct shared causes and visible hierarchy | `revival/QA-art.md:13–21,29–51`; `revival/VALIDATION.md:33–35` | Skin, portrait pose, subtitle, background, and localized action feedback changed. Re-review cleared a correction scope, not reference parity or every later timing change. |
| Actual gameplay timing should own a cinematic | `ultimate-push/README.md:9–13`; `ultimate-push/src/ReplicatedStorage.Smash.Data.UltimateProfiles.luau:4–11`; `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau:230–283,393–461` | Shared server deadlines coordinate a passive R15 double, real actor restoration, effect retargeting, and camera return. This pattern depends on the R15 Smash architecture. |
| Remove duplicate effects and respect moving actors | `ultimate-push/VALIDATION.md:17,20–21`; `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateEffects.luau:472–500,566–584` | Existing effects are suppressed during owned sequences; manual projectile geometry yields at release; dragon and arc use the same actor displacement. |
| Cleanup includes scene, UI, sound, and visibility | `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau:186–283`; `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateEffects.luau:608–638`; `ultimate-push/qa-multiplayer-client.luau:49–75` | Highlight/transparency restoration, clone destruction, title teardown, sound cleanup, and cancellation belong to the integration contract. |
| Fixtures and ordinary play prove different things | `revival/VALIDATION.md:19–29`; `ultimate-push/qa-live-arena.luau:7–44`; `ultimate-push/qa-multiplayer-server.luau:33–74`; `ultimate-push/VALIDATION.md:19` | Controlled stocks, damage, meter, actors, and positions reach cases directly. A real keypress in that setup does not prove normal earned progression. |
| Record unsuccessful tests honestly | `revival/VALIDATION.md:29` | Wrong vector types were a harness failure; post-Results attempts were inconclusive. Neither is counted as a pass. |
| Source export, backup, and release are different outcomes | `README.md:31–43`; `revival/VALIDATION.md:53`; `ultimate-push/VALIDATION.md:3` | Revival exports omit scene assets; its .rbxl export is unconfirmed. The ultimate mirror records no place save or publish. |

## Direct image observations

All nine PNG files were opened and inspected. The visual observations below are current review evidence; staged/natural context comes from the historical records.

| Image | Direct observation | Limit |
| --- | --- | --- |
| `revival/screenshots/title.png` | Cream striped comic composition, angled red title, Naruto hero with wide arms, conspicuously yellow/green Gojo portrait | Earlier title state |
| `revival/screenshots/title-final.png` | Same visual language; Naruto's forearms bend and Gojo's skin is pale | A still does not prove motion, route, or every roster pose |
| `revival/screenshots/selection.png` | Six-fighter grid, broad Naruto hero pose, subtitle crowded below nameplate, yellow/green Gojo | Earlier selection state |
| `revival/screenshots/selection-final.png` | Pale Gojo hero, subtitle inside the plate, revised Naruto thumbnail pose, readable primary Ready action | Fine text and other roster treatments require their own checks |
| `revival/screenshots/gameplay.png` | Floating road/platform scene, red moon and shrine, bright large background figures, small fighters, upper-left action feedback separate from bottom cards | Background competition is visible; sustained gameplay not shown |
| `revival/screenshots/purple-staged.png` | More localized named feedback, toned background, strong purple orb/core; bloom partially merges with Gojo | Historical setup staged positions/stun; not a natural activation capture |
| `revival/screenshots/results-final.png` | Distinct yellow victory composition, pale Gojo portrait, readable winner/stocks and red Rematch | Historical controlled final-stock test |
| `revival/screenshots/phone-selection.png` | Six choices and primary action fit the landscape overview; small preferences and clipped/crowded control hint | Emulated view, not physical input proof |
| `revival/screenshots/phone-gameplay-final.png` | Direction buttons left, actions right, cards/feedback near the bottom; fine labels are small and cramped | Emulated live match after controlled respawn; touch feel and performance unverified |

The nine images support the visible before/after corrections. They do not establish reference-quality parity, continuous animation, audible mix, or performance. No new visual inspection of the ultimate pass is claimed: that folder contains historical capture descriptions, not the images themselves.

## Exhaustive file ledger

Paths are exact and relative to `projects/anime-bros/`. “Full” means the entire text/source was inspected; “matched” means normalized full-body identity with an inspected copy, not merely a filename match. “Snapshot” means full JSON and all embedded source content were inspected, using full matching bodies and all unique historical blocks. “Visual” means the PNG was opened and visually inspected. Builders, installers, and fixtures were read only.

### Final revival exports — 16 files

| ID | Exact relative path | Role | Inspection |
| --- | --- | --- | --- |
| S01 | `src/ReplicatedStorage/AnimeClash/CombatMath.luau` | Pure damage/knockback and finite-value math | Full |
| S02 | `src/ReplicatedStorage/AnimeClash/MatchRules.luau` | Intent validation and match rules | Full |
| S03 | `src/ReplicatedStorage/AnimeClash/MoveDefinitions.luau` | Special action phase/timing definitions | Full; matched R15 |
| S04 | `src/ReplicatedStorage/AnimeClash/MovementProfile.luau` | Pure movement timing/curve adapter | Full |
| S05 | `src/ReplicatedStorage/AnimeClash/Roster.luau` | Six-fighter metadata and move identity | Full |
| S06 | `src/ServerScriptService/AnimeClash/CombatService.luau` | Server action legality, spatial phases, damage/cancellation | Full; matched R13 |
| S07 | `src/ServerScriptService/AnimeClash/Hitbox.luau` | Spatial query and fighter deduplication adapter | Full; matched R23 |
| S08 | `src/ServerScriptService/AnimeClash/Main.luau` | Shipping server entry point | Full |
| S09 | `src/ServerScriptService/AnimeClash/MatchService.luau` | Server state, movement, CPU, requests, KO/respawn | Full; matched R14 |
| S10 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Animation.luau` | R6 action animation and hitstop clock | Full; matched R11 |
| S11 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Audio.luau` | Client music/cue lifecycle and mute | Full; matched R01 |
| S12 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/CameraFit.luau` | Player framing and viewport fit | Full |
| S13 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Effects.luau` | Owned phase effects, feedback, cleanup budgets | Full; matched R03 |
| S14 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Input.luau` | Keyboard/gamepad/touch intent sampling and release | Full; compared R24 |
| S15 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/Main.luau` | Client module and UI/effect/camera integration | Full; earlier snapshot differences inspected |
| S16 | `src/StarterPlayer/StarterPlayerScripts/AnimeClash/UI.luau` | Menu/portraits/HUD/results/preferences/signature UI | Full; matched R35 |

### Revival archive — 38 files

| ID | Exact relative path | Role | Inspection |
| --- | --- | --- | --- |
| R01 | `revival/Audio.luau` | Integration audio source copy | Full; matched S11 |
| R02 | `revival/before-scripts.json` | Fifteen-source pre-revival snapshot | Snapshot; unique old blocks inspected |
| R03 | `revival/Effects.luau` | Integration effects source copy | Full; matched S13 |
| R04 | `revival/final-scripts.json` | Sixteen-source final runtime snapshot | Snapshot; all 16 matched S01–S16 |
| R05 | `revival/PLAN.md` | Brief, ownership, acceptance, restoration/save limits | Full |
| R06 | `revival/QA-art.md` | Initial critique and limited correction re-review | Full |
| R07 | `revival/StudioFixture.server.luau` | Studio-only controlled state/combat helper | Full; not executed |
| R08 | `revival/toolbox-vfx-source-audit.json` | Retained inert audit of 33 removed import sources | Full JSON and all embedded source text |
| R09 | `revival/TOOLBOX.md` | Imported VFX/audio, sanitation, budgets, loading | Full |
| R10 | `revival/VALIDATION.md` | Historical checks, live/capture setup, failures and limits | Full |
| R11 | `revival/combat/Animation.luau` | Final combat-owner animation module | Full; matched S10 |
| R12 | `revival/combat/BuildAnimations.luau` | Historical R6 sequence authoring/adaptation builder | Full; not executed |
| R13 | `revival/combat/CombatService.luau` | Final combat-owner service | Full; matched S06 |
| R14 | `revival/combat/MatchService.luau` | Final CPU/state service | Full; matched S09 |
| R15 | `revival/combat/MoveDefinitions.luau` | Final special definitions | Full; matched S03 |
| R16 | `revival/combat/PROVENANCE.md` | Animation/adapters, assertions, CPU follow-up and unknowns | Full |
| R17 | `revival/combat/REVIEW.md` | Cross-module source review and corrective seams | Full |
| R18 | `revival/combat/TestAnimationClock.luau` | Four hitstop/action-clock fixture assertions | Full; not executed |
| R19 | `revival/combat/TestBotPlan.luau` | Twelve CPU plan fixture assertions and cleanup | Full; not executed |
| R20 | `revival/combat/TestCombat.luau` | Twenty-five actual-spatial combat fixture assertions | Full; not executed |
| R21 | `revival/combat/backups/Animation.luau` | Earlier animation timing/playing implementation | Full; historical differences inspected |
| R22 | `revival/combat/backups/CombatService.luau` | Earlier combat implementation | Full; historical differences inspected |
| R23 | `revival/combat/backups/Hitbox.luau` | Preserved spatial adapter baseline | Full; matched S07 |
| R24 | `revival/combat/backups/Input.luau` | Earlier input copy; smaller touch-target minimum | Full via exact common blocks and all differing lines |
| R25 | `revival/combat/backups/MatchService-before-AI.luau` | Intermediate state before CPU planner correction | Full; distinct from pre-revival snapshot |
| R26 | `revival/screenshots/gameplay.png` | Earlier player-camera gameplay view | Visual |
| R27 | `revival/screenshots/phone-gameplay-final.png` | Final emulated phone gameplay layout | Visual |
| R28 | `revival/screenshots/phone-selection.png` | Emulated phone roster layout | Visual |
| R29 | `revival/screenshots/purple-staged.png` | Staged real server ability presentation | Visual |
| R30 | `revival/screenshots/results-final.png` | Controlled final-stock victory/rematch | Visual |
| R31 | `revival/screenshots/selection-final.png` | Corrected Gojo roster/portrait view | Visual |
| R32 | `revival/screenshots/selection.png` | Earlier Naruto roster/portrait view | Visual |
| R33 | `revival/screenshots/title-final.png` | Corrected title/portrait view | Visual |
| R34 | `revival/screenshots/title.png` | Earlier title/portrait view | Visual |
| R35 | `revival/ui/UI.luau` | Final UI owner copy | Full; matched S16 |
| R36 | `revival/ui/UI.original.luau` | Earlier UI baseline for comparison/restoration | Full |
| R37 | `revival/world/build-world.luau` | Historical guarded world composition/asset builder | Full; not executed |
| R38 | `revival/world/provenance.json` | Target/backup/assets/geometry/load/capture/correction record | Full |

### Ultimate push archive — 25 files

| ID | Exact relative path | Role | Inspection |
| --- | --- | --- | --- |
| U01 | `ultimate-push/integration-scripts.json` | Eleven-source final R15 integration snapshot | Snapshot; all 11 matched final src mirrors |
| U02 | `ultimate-push/live-core.json` | Five earlier R15 core sources | Snapshot; matching bodies and all unique old blocks inspected |
| U03 | `ultimate-push/multiplayer-validation.json` | Historical two-client/server assertion result payload | Full; results not rerun |
| U04 | `ultimate-push/qa-live-arena.luau` | Controlled Studio actors/meter/position helper | Full; not executed |
| U05 | `ultimate-push/qa-multiplayer-client.luau` | Client presentation/layout/restoration/cleanup assertions | Full; not executed |
| U06 | `ultimate-push/qa-multiplayer-server.luau` | Two-client barrier, server timing/meter/rejection assertions | Full; not executed |
| U07 | `ultimate-push/README.md` | Distinct target, presentation contract, latest direction, limits | Full |
| U08 | `ultimate-push/source-validation.json` | Historical normalized mirror/compile results for 11 sources | Full; results not rerun |
| U09 | `ultimate-push/VALIDATION.md` | Historical final/targeted checks, critique, remaining gaps | Full |
| U10 | `ultimate-push/effects/ARENA_ADOPTION.json` | Adopted template/content/source-asset manifest | Full |
| U11 | `ultimate-push/effects/install-assets.luau` | Initial limited template installer, not final full reconstruction | Full; not executed |
| U12 | `ultimate-push/effects/install-toolbox-layers.luau` | Guarded selected-layer import/sanitize/adaptation installer | Full; not executed |
| U13 | `ultimate-push/effects/PROVENANCE.md` | Asset creators/unknowns, sanitation, timing/adoption/limits | Full |
| U14 | `ultimate-push/effects/UltimateEffects.luau` | Final effects owner copy | Full; matched U21 |
| U15 | `ultimate-push/src/ReplicatedStorage.Smash.Client.CoreCamera.luau` | Preserved gameplay camera/framing/shake | Full; matched corresponding U02 body |
| U16 | `ultimate-push/src/ReplicatedStorage.Smash.Client.SFX.luau` | Music/cue pooling, fallback, volume/lifecycle | Full |
| U17 | `ultimate-push/src/ReplicatedStorage.Smash.Client.UI.HUD.luau` | HUD/control reserve; cinematic title ownership moved out | Full; earlier U02 blocks compared |
| U18 | `ultimate-push/src/ReplicatedStorage.Smash.Client.UI.luau` | Preserved menu/phase/UI integration and controls creation | Full; matched corresponding U02 body |
| U19 | `ultimate-push/src/ReplicatedStorage.Smash.Client.UI.UltimateTitles.luau` | Eight title treatments, aspect handling, clock/cleanup | Full |
| U20 | `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau` | Passive R15 actor, visibility, camera, timing/handoff/cancellation | Full |
| U21 | `ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateEffects.luau` | Arena effects, moving actor alignment, projectile ownership, sound/preload | Full; matched U14 |
| U22 | `ultimate-push/src/ReplicatedStorage.Smash.Data.UltimateProfiles.luau` | Shared eight-character presentation timing/accent contract | Full |
| U23 | `ultimate-push/src/ServerScriptService.SmashServer.Combat.luau` | Server ultimate legality, meter, deadlines and damage integration | Full; earlier U02 blocks compared |
| U24 | `ultimate-push/src/ServerScriptService.SmashServer.Match.luau` | Match/round state and presentation freeze/timer integration | Full |
| U25 | `ultimate-push/src/StarterPlayer.StarterPlayerScripts.SmashClient.luau` | Existing camera/input integration, director dispatch and legacy FX suppression | Full; earlier U02 blocks compared |

Ledger totals: **16 + 38 + 25 = 79**. PNG rows: **R26–R34 = nine**. Text rows: **70**. No assigned file remains uninspected.

## Historical validation and unresolved gates

The revival archive reports 16 compiled scripts, 25 combat assertions, 12 CPU-plan assertions, four animation-clock assertions, 24 special definitions/41 phases, preserved five-platform geometry, and 225 successful world preloads (`revival/VALIDATION.md:7–15`). It also records a normal desktop route, a natural one-human/CPU result/rematch, and distinct controlled ability, recovery, respawn, and final-stock tests (`revival/VALIDATION.md:19–29`). None was rerun here.

The ultimate archive reports two Studio clients through eight fixture-driven ultimates with zero assertion errors, 11 matching compiled mirrors, no final QA/import objects or source containers in art, and a fresh normal Play preload/controls run with empty console output (`ultimate-push/VALIDATION.md:7–12`). Its raw result JSON supports the named client/server assertions. This is broader synchronization evidence than the revival's one-human/CPU record, but does not establish two human usability testers, normal meter earning, public-network behavior, or physical performance.

Preserve these gates in future handoffs:

- **Revival:** multi-human/network-latency testing, physical touch/gamepad feel, small landscape text, full-roster balance, sustained device performance, audio listening/mix, Purple body/bloom separation, a conspicuous background figure, and complete reference-quality assessment remain open (`revival/VALIDATION.md:47–53`; `revival/QA-art.md:43–51`).
- **Ultimates:** audio mix was not listened to; continuous motion had no video assessment; physical-device performance and public-server latency were not measured; Jujutsu Shenanigans footage could not be viewed, leaving parity unverified (`ultimate-push/VALIDATION.md:32`). The archive records emulated phone title fitting, not a physical-device verdict.
- **Accessibility integration:** reduced-motion behavior exists in some source paths, but the ultimate client constructor does not establish an end-to-end user preference flow or a complete accessibility test. Capability and verification are separate.
- **Backup/release:** revival's 16 sources and final JSON are not a complete Rojo project or place backup; local revival .rbxl export remains unconfirmed. The ultimate push records no place-file save or publication. No release or save claim is inferred from this review.

## Portable outputs

Use [world composition and assets](../../../skills/rodexbot-world/references/production/world-composition-and-assets.md) for scene decisions, source isolation, adaptation, critique, and art handoffs. Use [validation and handoff](../../../skills/rodexbot-qa/references/production/validation-and-handoff.md) for contracts, evidence selection, meaningful checks, fixture lifecycle, completion, and release status.

These guides generalize the observable execution methods. Fighter counts, stock rules, shrine motifs, roster names, camera distances, action timings, and numerical budgets remain labeled source examples rather than requirements for other Roblox genres.

## Plugin edition

This report preserves the dated workspace review. Original project paths identify source artifacts in the author's workspace; those game files and assets are not bundled in Rodexbot. See [the production guide index](../../production-guide.md) for the portable instructions. Historical tests are evidence from the archive, not tests rerun by installing this plugin.
