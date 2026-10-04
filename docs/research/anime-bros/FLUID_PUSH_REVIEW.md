# Fluid-push exhaustive review

Review date: 2026-10-03. Scope: every original file in `projects/anime-bros/fluid-push/`: **82 files, comprising 77 text files and five PNGs**. Every Luau, Python, Markdown and JSON file was read fully, including the four before backups, embedded source strings, large manifests, the alternate title implementation and the two-line serialized final effect overlay. Every PNG was opened and visually inspected.

This was a documentation audit. No archived builder, patch recipe, verifier, gameplay test or Studio helper was executed. No Studio scene, live game, original source or archived artifact was changed. The new guides synthesize observable execution from the inspected materials; they do not reconstruct private reasoning or imply all folders were authored by Claude.

Required workspace context was read: root `AGENTS.md`, `CODEX_CREATIVE_DIRECTION.md` and `CODEX_ART_DIRECTION.md`. Relevant art/engineering role guidance, art review/capture guidance and networking guidance informed the audit procedure. The production findings below derive from this archive; no revenue, algorithm, platform-limit or current API claim is imported from the transcript knowledge base.

## How to interpret this evidence

| Evidence type | What it supports | What it does not establish |
| --- | --- | --- |
| Inspected implementation/data | Actual stored logic, pose/effect recipes, interfaces and timing values | Current live state or every behavior observed in play |
| Before backup and alternate source | Concrete earlier/explored implementation choices | Installation order, acceptance or failure without a record |
| Report/handoff | Recorded decisions, corrections, historic checks and explicitly named limits | Independent current verification or private reasoning |
| JSON verification artifact | Exact stored outcomes, samples, counts, errors and telemetry | A fresh test pass, unrecorded cases or general performance guarantees |
| Static PNG | Composition, silhouette, scale, contrast and overlap at one captured view | Continuous motion, audible mix, input feel, networking or low-end performance |

Source references use exact paths relative to `projects/anime-bros/`. Line numbers refer to the inspected originals. JSON arrays/objects were read in full, using compact formatting when necessary; source text stored inside other source files was treated as text, never executed.

## Recorded chronology and superseding state

1. **Earlier baselines are retained.** The four `cine/before/` sources preserve prior title, cinematic director, effects and profile implementations. The prior title used common slide structures; the later margin title uses differentiated compositions. These backups are comparison evidence, not restoration instructions.
2. **The fluid pass expanded several connected systems.** `fluid-push/HANDOFF.md:11` records animation/gameplay/VFX/title work by high-reasoning subagents and coordinator integration/cinematics. It supports that described pass's coordination, not blanket authorship of the whole project. Animation and effect recipes show actual execution: data-derived contact times, planted-body poses, mesh axis mapping, distinct layered silhouettes and shared runtime APIs.
3. **Refinements were specific.** `HANDOFF.md:39-46` records axes/presentation-plane corrections, stronger core/rim/coil/sword contrast, a stretched arm changed from a block to a mesh, ledge-jump carry changes, late move seeking, title footprint reduction, airborne origin/ground-dependent art checks and phone control clearance. The sources expose many of those changes directly; records do not establish which uncaptured intermediate ideas were considered.
4. **The first integration run failed the title assertion.** `cine/multiplayer-first-pass.json:2-3` stores `ok=false` and a Sukuna title-clipping error; both clients retain that error at lines 153 and 230. Keep this run visible. Its failure must not be silently replaced by the final success.
5. **The title failure was diagnosed as a hidden-element test fault.** `titles/REPORT.md:43` and `sukuna-hidden-fit-probe.json` record a fully transparent, horizontally collapsed title label at normalized alpha about 0.4386. Later visible/landed phases fit. The check was changed to evaluate effectively visible text and the landed name; the report says production title geometry did not need a change for that false positive. `cine/qa-multiplayer-client.luau:49` contains the visible-text filtering. This supports distinguishing test failure from player-visible failure.
6. **The final historical integration artifact records success.** `cine/multiplayer-validation.json:2` stores `ok=true`, both clients' actor cases and late/reduced/expired/cancel probes. The handoff records checks for meter consumption, global timer pause, concurrent-action rejection, handoff and cleanup. These remain historical outcomes.
7. **Some inventories precede final refinements.** `vfx/verification.json:123` explicitly says the key/slot snapshot predates six contact-shape refinements and the shared Jab3 accent, and points to `MoveVfx.luau` as the exact final fluid overlay. The earlier snapshot is useful for documented load/case coverage, not a complete final-visual inventory.
8. **The archive ends with cleanup records and a later superseding notice.** `final-state.json` records empty previews/helpers/staging, R15 rigs, 45 compiled modules and no stored compile/asset errors. `HANDOFF.md:3` says the later v4-adaptation pass supersedes several fluid runtime mirrors and adds an UltimateSequence. That is the recorded version relationship; this audit did not reinstate the fluid mirrors or verify current live installation. The handoff also distinguishes the separate AnimeClash `src`/`revival` path and says this pass did not save/export/publish (`:5-9`).

The standalone `titles-alt/UltimateTitles.cutscene-alt.luau` has no accompanying integration report proving it was installed or accepted. Its mirrored columns, animated letters and portrait cut-ins are an explored implementation. Do not use it as the final margin-title design or declare it a failed design without evidence.

## Observable creative execution

### Action clarity was built on a shared contract

The server source validates eligibility, requests, resources, state and timing before broadcasting execution (`gameplay/Main.luau:27-48`; `Combat.luau:340-409`). It deduplicates contacts by context/group, owns damage and launches, records defensive eligibility and simulates swept projectiles (`Combat.luau:170`, `:302`, `:506`, `:540`, `:660`). The client predicts bounded presentation and reconciles matching denials (`SmashClient.luau:865`).

The physical controller distinguishes additive, set and drift movement, shares bot/player rules and pauses relevant timelines for cinematic freezes (`Motor.luau:399`, `:415`, `:575`; `Bots.luau:1`). This is an observable attempt to make presentation and authority agree. It is not evidence of a full anti-cheat model; `MovementGuard.luau:1` states its plausibility scope.

Actor individuality spans movement data, contact geometry, timing, stance and cue shapes. The inspected fighter files do not simply change colors: they vary fast short reach, extended narrow shapes, delayed contacts, disjointed summons, heavier sword rhythm and anticipation before rapid travel. The universal lesson is to choose meaningful identity dimensions and align their visual grammar. The roster count, named characters and genre-specific abilities are examples only.

### Authoring tools preserved useful timing and structure

The animation forge uses real rest-joint metrics, bounded reach solving, uniform baking, constant-track compression and anchored preview rigs (`anim/Forge.luau:130`, `:157`, `:258`, `:278`, `:309`). Contact peaks come from move data, while common mechanics retain stable event names (`Build.luau:7`; `Set_shared.luau:42`). The runtime distinguishes base/action layers, variant resolution, seeking, freeze and idempotent destruction (`AnimPlayer.luau:51`, `:759`, `:771`, `:1080`).

The toolbox adoption recipe documents retiming and a selective arm blend over an authored planted lower body (`AdoptToolbox.luau:24`, `:33`). This provides a concrete reuse method; it does not make the imported clip wholly original or prove perfect final motion. The recorded 281 clips/39 loops/160 action slots/257,313 assertions are this pass's historical quantities.

### Effects used silhouette, contrast and temporal layering

Templates store explicit local motion, scaling, face anchoring, timing, tint and loops (`vfx/Builder.luau:74`). Layer builders create distinct assembly strategies rather than a generic recolored burst. The overlay is separate from mechanical fighter data and derives timing from contacts/releases (`BuildOverlay.luau:19`, `:31`).

Runtime limits, pooling outside the DataModel before placement, generation-guarded handles, clearing and quality/flash settings are visible production controls (`VFX.luau:38`, `:269`, `:790`, `:902`). Audio voice reuse guards delayed segment stops with generation identity (`SFX.luau:213`). Those controls are relevant patterns, not performance approval.

The VFX report records fixed-age mesh/beam review in side-on grids, not live particles or audio (`vfx/REPORT.md:7`). Its quality ratings are self-assessment. It explicitly identifies weaker primitive/static shapes; a sculpted coil is not a skinned animated creature (`:41`, `:181`). That candor should be preserved in future handoffs.

### Cinematic ownership and the live handoff were explicit

The director creates a local presentation actor, uses actual context/height and ground availability, updates after the ordinary camera, restores real actor/UI state, retargets surviving effects and returns to the live camera (`cine/UltimateDirector.luau:254`, `:353`, `:428`, `:435`, `:455`). Effects correct large shapes to the view plane and end staged projectile presentation at handoff (`UltimateEffects.luau:483`, `:506`, `:679`, `:758`).

The recorded projectile contract aligns execution-relative release, facing-relative origin, gameplay size/lifetime and a single flight (`HANDOFF.md:35`). Exact values are project-specific. Late audio has an elapsed-time guard (`UltimateEffects.luau:644`), but some particle bursts still use threshold-based state; implementation inspection cannot establish deterministic particle history for all late arrivals.

### Titles were treated as measured composition

The recorded final title uses external elapsed time, prebuilt elements and distinct geometry/type/motion (`titles/UltimateTitles.luau:62-153`, `:161`). The report describes actor/controls reserves, actual ImageLabel preloading, rotated bounds and visible text fitting on desktop/phone examples (`titles/REPORT.md:18`, `:22`, `:28-34`). Its fixed percentages and phone dimensions are example acceptance conditions, not universal safe areas.

The hidden-title diagnosis demonstrates a useful iteration discipline: understand what the failed measurement observed, correct its visibility scope, then rerun the complete relevant matrix. Do not “fix” a player's view based only on a non-visible label's collapsed bounds.

## Visual inspection of all five PNGs

All five images are 1201×793 static game-view captures. No visible overlay title/UI is present in these frames. The following describes observed pixels, followed by limited interpretation.

| Image | Observed composition | Critique/limit |
| --- | --- | --- |
| `cine/captures/gojo.png` | Caster to the left, a large dark navy orb to the right with sparse purple linear accents against a bright signed street | Strong size contrast; orb detail is subdued relative to the background. One frame cannot establish build/release motion. |
| `cine/captures/gojo-final.png` | A smaller dark-blue orb, more conspicuous jagged purple rim and a compact energy accent; other scene details also differ | The named pair shows a changed composition. Do not attribute every scene difference to one effect edit or claim motion improved from two stills. |
| `cine/captures/megumi.png` | Low central caster/pool; dark wolf shapes to the left, pale creature forms to the right, large wings/wheel above | Distinct assembled silhouettes; dark overlaps can reduce legibility. No proof of independent creature animation or gameplay reach. |
| `cine/captures/tanjiro.png` | Raised sword, red/orange coil/head to the left and bronze/gold halo in a neon street scene | Recognizable curved assembly and palette; background brightness competes with the layers. A sculpted coil is visible, not a rigged creature demonstration. |
| `cine/captures/zoro.png` | Raised crossed swords with green/purple ghost forms and a thin blade/fan spread | Layered sword identity is visible; ghost/fan contrast is comparatively faint against the scene. Motion timing remains unobserved in the still. |

These observations informed the instruction to judge silhouette, view plane, actor clearance and scene-relative contrast. They are not a claim that every remaining cinematic, effect or contact variant was visually captured.

## Historic validation and remaining limits

`HANDOFF.md:50-60` records a two-client run, 75 successful cinematic preload requests with no failures, numeric animation/gameplay/late-move checks, 48 title sample screens plus 1,600 timeline samples, 182 VFX playback cases with 85 preloaded assets/18 sound entries and selected cinematic cleanup observations. Different reports have different counts because they cover different inventories/stages. Keep each number attached to its recorded scope; do not add them into an invented total.

The final shared-Studio frame p95 is approximately 68 ms for both clients. The first run had unequal roughly 18/68 ms values. The handoff rejects treating that as isolated device profiling or demonstrated performance improvement (`:62`).

Explicit open limits include unheard mix, physical touch/controller and low-end device trials, continuous motion judgment, latency and contested ledge behavior, balance, and individual live visual review of the final contact refinements. R15 wrist poses do not prove finger animation; a fixed tool weld does not prove actual sheathing. Generic fallbacks and basic numeric assertions do not establish visual parity or shipping quality (`HANDOFF.md:79-84`; `vfx/verification.json:121-123`).

Future production should record comparable captures, actual live timelines, both facings/ground-air contexts, late/cancel paths, supported device interaction, audible mix, restoration and relevant performance measures. This documentation task performed none of those live checks.

## Exact per-file ledger

Status **T** means full text inspected, including embedded source where present; **J** means the complete JSON values inspected; **V** means the PNG opened and visually inspected. All 82 entries are covered. A status is an audit inspection status, not a test pass or installation claim.

| Exact relative file | Role and extracted evidence | Inspection | Key original lines / image evidence |
| --- | --- | --- | --- |
| `fluid-push/anim/AdoptToolbox.luau` | Authoring recipe; imported punch provenance, retimed contact and planted-body blend | T | 24, 33, 39 |
| `fluid-push/anim/AnimPlayer.luau` | Runtime custom R15 pose layers, seeking, variant resolution, freeze and cleanup | T | 51, 315, 759, 771, 1080 |
| `fluid-push/anim/Build.luau` | Authoring recipe deriving pose timings from move contacts/releases | T | 7, 37, 50 |
| `fluid-push/anim/Forge.luau` | Rig metrics, IK reach, baking/compression and preview rig/contact-sheet tools | T | 130, 157, 258, 278, 309, 379 |
| `fluid-push/anim/Lib.luau` | Pose/motion primitives; supported stances, contact and locomotion rhythm | T | 26, 78, 95, 128 |
| `fluid-push/anim/manifest.json` | Full baked-clip metadata inventory, lengths/loops/markers/bytes/provenance | J | 1-3682 (all records) |
| `fluid-push/anim/Manifest.luau` | Authoring-only manifest export recipe | T | 1-10 |
| `fluid-push/anim/MoveAnims.luau` | Presentation mapping; baked seconds, stable slots and no double retime | T | 1-172 |
| `fluid-push/anim/Set_combat.luau` | Authored differentiated contacts, heavy actions and tool/hand paths | T | 8, 54, 71, 144, 172 |
| `fluid-push/anim/Set_loco.luau` | Actor-specific stance, stride, aerial and guard body language | T | 1-55 |
| `fluid-push/anim/Set_shared.luau` | Common movement/ledge/defense/emote clips and fallback preservation | T | 1, 12, 34, 42, 56 |
| `fluid-push/anim/verify.json` | Historical animation assertion summary | J | 1-8 |
| `fluid-push/anim/Verify.luau` | Historical numeric harness; clip/contact/seam/seek/freeze/cleanup coverage | T | 12, 25, 45, 54, 56 |
| `fluid-push/cine/asset-manifest.json` | Full adopted mesh/union/sound records and removed-material inventory | J | 1-435 (all records) |
| `fluid-push/cine/before/ReplicatedStorage.Smash.Client.UI.UltimateTitles.luau` | Before backup; common slide title and resize rebuild | T | 103, 250 |
| `fluid-push/cine/before/ReplicatedStorage.Smash.Client.UltimateDirector.luau` | Before backup; prior clone/camera/action choreography | T | 1-465; anticipation boundary 171 |
| `fluid-push/cine/before/ReplicatedStorage.Smash.Client.UltimateEffects.luau` | Before backup; prior cinematic effect assembly/lifecycle | T | 1-640 |
| `fluid-push/cine/before/ReplicatedStorage.Smash.Data.UltimateProfiles.luau` | Before backup; prior cinematic profile timing/presentation data | T | 1-15 |
| `fluid-push/cine/captures/gojo-final.png` | Static final-named orb composition; rim/scale comparison only | V | 1201×793; image discussion below |
| `fluid-push/cine/captures/gojo.png` | Static earlier-named orb composition | V | 1201×793; image discussion below |
| `fluid-push/cine/captures/megumi.png` | Static assembled summon composition | V | 1201×793; image discussion below |
| `fluid-push/cine/captures/tanjiro.png` | Static coil/head/halo composition | V | 1201×793; image discussion below |
| `fluid-push/cine/captures/zoro.png` | Static sword/ghost/fan composition | V | 1201×793; image discussion below |
| `fluid-push/cine/multiplayer-first-pass.json` | Historical first integration run; hidden-title reported failure retained | J | 2-3, 153, 230 |
| `fluid-push/cine/multiplayer-validation.json` | Historical final two-client integration run, telemetry and probes | J | 2; all 229 lines |
| `fluid-push/cine/qa-edit-preview.luau` | Inactive Edit preview recipe; transient clone, fixed elapsed FK and cleanup | T | 1-49 |
| `fluid-push/cine/qa-multiplayer-client.luau` | Historical client harness; visible title, handoff, late/reduced/cancel telemetry | T | 49; all 129 lines |
| `fluid-push/cine/qa-multiplayer-server.luau` | Historical gated server harness; meter/hold/timers/concurrent-action checks | T | 1-74 |
| `fluid-push/cine/sculpt-layers.luau` | Authoring fragment for staged imported visual silhouettes | T | 1-176 |
| `fluid-push/cine/UltimateDirector.luau` | Fluid runtime mirror; per-actor shots, clone/live handoff and camera return | T | 254, 292, 309, 353, 428, 435, 455 |
| `fluid-push/cine/UltimateEffects.luau` | Fluid runtime mirror; sculpted layers, art-time mapping, ground, audio and cleanup | T | 102, 125, 483, 644, 679, 758, 800 |
| `fluid-push/final-state.json` | Historical end-state summary: Edit cleanup, rig types, compile/asset errors | J | 1-28 |
| `fluid-push/gameplay/Bots.luau` | Bots routed through shared motor/combat rules and recovery decisions | T | 1, 49, 107, 166 |
| `fluid-push/gameplay/Combat.luau` | Authoritative action, contacts, cooldowns, defensive transitions and projectile simulation | T | 170, 302, 340, 382, 409, 506, 540, 660 |
| `fluid-push/gameplay/complete_client.py` | Historical source-replacement recipe; asserted matches and embedded Luau read | T | 1-125 (all embedded source) |
| `fluid-push/gameplay/complete_server.py` | Historical server/motor patch recipe; asserted matches and embedded Luau read | T | 1-96 (all embedded source) |
| `fluid-push/gameplay/Config.luau` | Shared movement, input, defense, ledge, combo and cooldown rules | T | 38, 42, 55, 59, 66, 69, 91, 123 |
| `fluid-push/gameplay/Controls.luau` | Contextual controls, compact wrapping and reserved control height | T | 49, 59 |
| `fluid-push/gameplay/cooldown-changes.json` | Historical before/after cooldown data changes | J | 1-114 (all entries) |
| `fluid-push/gameplay/CoreCamera.luau` | Ordinary game camera framing that cinematic ownership must restore | T | 1-79 |
| `fluid-push/gameplay/CoreInput.luau` | Normalized pressed/held intent, focus loss, touch reserves and global release | T | 7, 78, 95, 189, 220 |
| `fluid-push/gameplay/Fighters.luau` | Server fighter lifecycle, rig adoption/ownership, cooldowns, KO and ground checks | T | 48, 78, 157, 207, 285, 301 |
| `fluid-push/gameplay/gojo.luau` | Actor data; floating mobility, area timing and precise projectile release | T | 165, 201; all 205 lines |
| `fluid-push/gameplay/Hotbar.luau` | Action availability from prediction and authoritative deadlines; compact controls | T | 1, 55, 85 |
| `fluid-push/gameplay/HUD.luau` | Noninteractive match feedback, token-based replacement and cleanup | T | 3, 111, 194, 319, 360, 430 |
| `fluid-push/gameplay/Kit.luau` | Shared UI sizing/fit, ownership, safe layouts and sanitized rig previews | T | 199, 377, 436, 496, 616, 664 |
| `fluid-push/gameplay/live-validation.json` | Historical gameplay observations/numeric checks and explicit open cases | J | 1-32 |
| `fluid-push/gameplay/luffy.luau` | Actor data; extended reach, narrow contacts and repeated attacks | T | 139, 165, 198; all 202 lines |
| `fluid-push/gameplay/Main.luau` | Server input validation, rate/sequence checks, Studio debug gate and update order | T | 27, 32, 43, 112, 119 |
| `fluid-push/gameplay/Match.luau` | Phase/generation lifecycle, permission/state checks and cinematic clock accounting | T | 99, 216, 267, 283 |
| `fluid-push/gameplay/megumi.luau` | Actor data; disjointed summons, trap/recovery and delayed contacts | T | 1-213 |
| `fluid-push/gameplay/Motor.luau` | Shared physical state transitions, ledges, freeze and once/set/drift motion modes | T | 57, 197, 331, 399, 415, 575, 626 |
| `fluid-push/gameplay/MovementGuard.luau` | Finite/plane/travel plausibility guard with credited movement leases | T | 1, 31, 34-44 |
| `fluid-push/gameplay/qa-late-move.luau` | Historical mock-clock presentation seek and old cue/impulse checks | T | 1-46 |
| `fluid-push/gameplay/qa-pure.luau` | Historical pure/numeric gameplay harness with temporary clone/stub cleanup | T | 1-132 |
| `fluid-push/gameplay/Roster.luau` | Actor/UI metadata and selection preview data | T | 1-280 |
| `fluid-push/gameplay/Rules.luau` | Pure launch, stun, proration, stale move, influence and parry calculations | T | 11, 22, 29, 40, 55, 75 |
| `fluid-push/gameplay/SmashClient.luau` | Prediction, accepted/denied event handling, cosmetic feedback, input/camera integration | T | 295, 317, 421, 497, 865, 985, 1022 |
| `fluid-push/gameplay/sukuna.luau` | Actor data; heavier movement, area contacts and staged projectile actions | T | 150, 173, 189, 215; all 219 lines |
| `fluid-push/gameplay/tanjiro.luau` | Actor data; lighter/stronger visual families, repeated contacts and travel | T | 146, 169, 185, 221; all 225 lines |
| `fluid-push/gameplay/Theme.luau` | Shared UI fonts, images, values and actor palettes | T | 1-110 |
| `fluid-push/gameplay/tune_fighters.py` | Historical data replacement recipe for cooldowns/projectile; embedded strings read | T | 1-34 |
| `fluid-push/gameplay/yuji.luau` | Actor data; short fast contacts, delayed echo and barrage rhythm | T | 1-201; ultimate 173, stats 197 |
| `fluid-push/gameplay/zenitsu.luau` | Actor data; anticipation before rapid travel, repeated passes and lighter weight | T | 171, 197, 223; all 227 lines |
| `fluid-push/gameplay/zoro.luau` | Actor data; heavier sword rhythm, disjointed contact and recovery | T | 1-213 |
| `fluid-push/HANDOFF.md` | Historical integration, superseding notice, corrections, recorded checks and limits | T | 3, 11, 35, 39-62, 75, 79-84 |
| `fluid-push/titles-alt/UltimateTitles.cutscene-alt.luau` | Unproven alternate title exploration: mirrored columns, letters and portrait cut-ins | T | 259, 528, 682, 1892, 1939, 1993, 2045; full 2065 lines |
| `fluid-push/titles/PreviewQA.luau` | Inactive title preview harness; rotated bounds, text fit, center/control clearance | T | 19, 22, 37-41, 49-52 |
| `fluid-push/titles/REPORT.md` | Historical margin-title decisions, preload/fitting records and hidden-label diagnosis | T | 18, 22, 28-34, 43 |
| `fluid-push/titles/sukuna-hidden-fit-probe.json` | Full probe of transparent/collapsed text fit false positive and later visible phases | J | 1-174 |
| `fluid-push/titles/UltimateTitles.luau` | Recorded final margin title implementation; external clock and distinct compositions | T | 62-153, 156, 161, 178, 184, 211, 223 |
| `fluid-push/titles/verification.json` | Historical title sample/cleanup/edge/text fit summary | J | 1-25 |
| `fluid-push/vfx/Build_gojo.luau` | Authoring recipe; contrast sphere/rim, gathering and release layers | T | 1-155 |
| `fluid-push/vfx/Build_sukuna.luau` | Authoring recipe; sequenced cut/gap/residue, webs and projectile layers | T | 8; all 166 lines |
| `fluid-push/vfx/Builder.luau` | Authoring primitives, axis remapping and bounded per-layer motion attributes | T | 39, 63, 74, 158, 173, 184, 199, 217 |
| `fluid-push/vfx/BuildOverlay.luau` | Data-derived presentation overlay authoring/serialization separate from mechanics | T | 19, 31, 32, 37, 49, 76 |
| `fluid-push/vfx/BuildRoster.luau` | Differentiated contact/motion silhouettes and sanitized sculpt adoption | T | 13, 42, 59, 65, 79, 90, 107, 119 |
| `fluid-push/vfx/MoveVfx.luau` | Exact final fluid presentation overlay with contact refinements/shared combo accent | T | 1-2 (entire long serialized table read in bounded slices) |
| `fluid-push/vfx/REPORT.md` | Historical assembly choices, subjective critique, fixed-age review and limitations | T | 3, 7, 13, 41, 181, 236, 261, 269 |
| `fluid-push/vfx/SFX.luau` | Pooled audio variants/fallbacks, bounded voices, segment generation and cleanup | T | 15, 130, 213, 233, 284 |
| `fluid-push/vfx/verification.json` | Historical load/case inventory; explicitly predates final overlay refinements | J | 112-123, 126-2628, 2629-3312 (all values) |
| `fluid-push/vfx/VFX.luau` | Pooled client effect runtime; layer evaluation, limits, generation handles and settings | T | 38, 269, 337, 669, 705, 790, 902, 925 |

## Resulting production guides

- [Actions and game feel](../../../skills/rodexbot-engineering/references/production/actions-and-game-feel.md): contract inputs, implementation order, individuality, contextual movement, prediction/input, critique and handoff.
- [Animation, VFX and cinematics](../../../skills/rodexbot-art/references/production/animation-vfx-and-cinematics.md): pose/contact authoring, maintainable playback, layered effect assembly, audio/lifecycle, cinematic return, title fitting and inspection.

The transferable production sequence is to establish a measurable action contract, author readable support/contact, assemble distinct silhouettes on its timeline, inspect the real view, refine the observed failure, and hand off exactly what was checked and what remains open. It carries no guarantee of player reception, revenue, retention, balance or private creative intent.

## Plugin edition

This report preserves the dated workspace review. Original project paths identify source artifacts in the author's workspace; those game files and assets are not bundled in Rodexbot. See [the production guide index](../../production-guide.md) for the portable instructions. Historical tests are evidence from the archive, not tests rerun by installing this plugin.

## Later handoff observation during plugin integration

On 2026-10-03 the workspace's fluid-push/HANDOFF.md acquired an evening update attributed by the note to a Claude session. It states that the active Studio place is newer than **every** fluid and v4 runtime mirror and that none of the source mirrors was refreshed. Do not reinstall those exports over the live place. This update describes hotbar placement, fresh-press ledge controls, swept ledge grabs, per-fighter hit families, timeline-based ultimate attack phases and further visual revisions. Its numerical retunes are reported live values, not replacements for the audited code or universal recommendations.

The note reports coordinator live regression checks, numerical kick-pose checks and an unfinished second VFX round. It also states that an independent gameplay code review and playtest critique remained incomplete. This plugin update read that note; it did not inspect the newer live implementation or reproduce those checks. The source hashes and line anchors above identify the **earlier 280-file audit**. The audit manifest records the changed handoff separately so old evidence is not presented as fresh proof.

Transferable decision: before using any source mirror, reconcile live/editor/export identity and the newest handoff. Preserve later authorized work, distinguish reported changes from inspected source, and reopen affected acceptance cases instead of applying old passing results to a new build.
