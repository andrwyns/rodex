# Continuation archive review and evidence ledger

Audit date: October 3, 2026. Scope: every text file under projects/anime-bros/claude-continuation, including source embedded in JSON exports. This review owns 85 text files: 81 Luau files and four JSON files, totalling 2,584,662 bytes. The R15.rbxl binary is outside this ledger's assigned scope and is reviewed separately by the coordinator.

## Attribution and evidence rules

ANIME_BROS_LESSONS.md records that the user identified place 90995663286709, Anime Bros (100x cooler), as Claude's build. The continuation target matches that place in validation.json:2-6 and the conversion assertions. That links the continuation to the inspected build; it does not prove that every continuation edit, imported asset, or historical test was authored by Claude.

This review extracts observable source behavior, artifact transformations, recorded reports, and reusable practices. It does not claim access to Claude's private reasoning, reconstruct an unrecorded thought process, or infer motives from output differences.

Distinguish four evidence classes:

| Class | What can be concluded |
| --- | --- |
| Source observation | The inspected file contains the named behavior, contract, data, or assertion |
| Static comparison performed in this audit | The stated snapshot equality or data invariant was checked by reading/parsing source |
| Historical report | validation.json or existing documentation records a prior check or limitation; it was not rerun here |
| Production recommendation/inference | A transferable practice inferred from the artifacts; it needs adaptation and relevant new verification |

No builder, converter, polish script, archived QA script, or gameplay script was executed. No Studio objects, gameplay code, place, animation, or asset was changed. The only requested output is new production-guide Markdown.

## Coverage method

Every owned file was loaded completely. Executable source was read end to end. For exports, JSON strings were decoded as source data. Equal source bodies were inspected through their fully read standalone counterpart; every changed executable body was reconstructed with all differing hunks against that counterpart.

Long declarative animation tables were fully loaded and statically parsed, including all scalar tuples, metadata, joint names, event lists, and time ordering. They were not executed or rendered. This is full data inspection, not a claim that each numeric value was visually assessed in a pose or that Luau compiled.

Performed comparisons:

- before-scripts.json contains 74 source bodies: 27 runtime modules and 47 R6 animation modules.
- Seventeen runtime bodies are unchanged against the current standalone source after line-ending and outer-whitespace normalization. Ten runtime bodies differ; all distinct changed content was reviewed.
- The current runtime source contains 29 modules. Controls and MovementGuard are additional modules relative to the before export.
- updated-scripts.json contains 11 bodies, all normalized-equal to their corresponding standalone files.
- r15-animations.json contains 47 bodies, all normalized-equal to all 47 standalone R15 animation files.
- All 47 R6/R15 clips preserve duration, loop flags, and event time/name lists; 36 markers are preserved.
- The numeric scan inspected 1,578 original joint-keyframes and 13,245 R15 joint-keyframes. No non-finite value, non-multiple-of-eight tuple count, decreasing time, or out-of-duration time was found by that scan.

The audit's joint-keyframe counts are data-table measures. They are different from the historical poseSamples=2115 claim in validation.json:23; that historical sampling procedure was not reproduced.

Equality is explicitly normalized source equality, not byte equality of the JSON containers. SHA-256 prefixes in the physical ledger identify the file bytes read; numeric/data checks do not establish engine playback, syntax validity, balance, audio quality, or performance.

## Artifact chronology

This is a bounded artifact chronology, not a complete interaction transcript or exact timestamped execution trace.

| Relative stage | Observable evidence |
| --- | --- |
| Existing Claude-associated build | The existing comparison document identifies the place by user attribution; before-scripts preserves R6 source and existing architecture/presentation |
| Baseline/rollback preparation | BeforeR15_20261002 is referenced by both conversion scripts; the rig/animation converters read preserved originals |
| Rig adaptation | convert-rigs:7-29 clones an R15 template and adapts constraints/joints; 30-95 preserves recognizable appearance and reconnects cosmetics; 97-113 asserts joint count and replaces named library rigs |
| Animation adaptation | convert-animations:22-79 samples original key times plus a regular grid, retargets original poses, adds articulated heuristics, and preserves metadata timing/markers |
| Runtime and interface integration | Source differences add R15 joint maps/anchors/trails/fallback, sequenced requests, stale-denial protection, directional/guard buffering, movement sanity checks, cinematic pose/projectile pauses, a persistent legend, and safe-area reservation |
| Readability correction | polish-effects:7-44 softens broad cores in two passes, then 47-58 adds an explicit lightning stroke shape |
| QA and recorded handoff | The two QA scripts define a gated two-client smoke route. validation.json records success claims, limits, the local place name, backup, Edit mode, and published=false |

The exact order of all runtime fixes versus polish/QA is not established by the files alone. Conversion dependencies establish baseline-before-adaptation; the backup name supplies a version label, not a complete execution log.

## Material observations

### Architecture and authority

Main dispatches Action requests with per-player token/rate and sequence checks (19-65). Combat validates move legality and runs server hitbox/projectile timelines (177-295). Fighters owns stock/damage/meter records and KO/respawn (100-127, 180-240). Match owns phases, readiness, host rules, results, and generation-scoped delayed work (26-30, 99-115, 188-260). Bots passes actions through Combat rather than granting separate damage rules (37-44).

Human fighters are player network-owned (Fighters:130-138); shared Motor runs on the owning client or server CPU (Motor:1-3). MovementGuard expressly checks gross plausibility and is not full movement simulation (1-2); allowances are expanded by server-decided motion/knockback (Combat:95-101, 124-138, 291, 331). Source supports server combat ownership and a movement sanity envelope, not comprehensive knockback compliance.

### Interface and presentation

Theme centralizes expressive typography, slot/series color roles, textures, and feedback palette (10-97). Kit provides authored text/plate geometry, lifecycle helpers, safe/full-bleed screens, buttons, and viewport asset reuse (164-341, 377-483, 496-530, 616-766). Screens remain composition-specific: unequal menu panels, roster/setup, status/announcement HUD, and winner/results treatment.

Data produces read-only snapshots (65-203); UI routes from replicated phases (154-183). Preview supplies explicit mock states (17-68) and edit-time capture mode (72-111). The continuation removes the HUD's disappearing keyboard hint and replaces it with an input-sensitive persistent Controls module, reserving screen space in Kit, HUD, and CoreInput.

These are source-backed design mechanisms. This audit did not render the interface or validate every device layout.

### Animation and migration

The original clip metadata labels 41 sources authored and six Toolbox-derived/adapted: DashStrike, HeavyPunch, CastForward, Kick, SweepKick, and HandSign. Every current R15 clip uses src=authored R15 adaptation. The original attribution survives in the before export; retain it when carrying assets forward rather than replacing origin with adaptation metadata.

AnimPlayer directly drives Motor6D pose data, with separate base/action layers, cross-fades, mirrored tracks, markers, completion/interruption, live/edit/WorldModel/FK modes, and teardown. The continuation changes six joints to fifteen and pauses fade progression together with clip time (59-67, 738-800). The header at 44 still says fades keep running; that stale comment contradicts the changed implementation.

Conversion preservation is stronger evidence than clip counts alone, but procedural retargeting does not establish good deformation or contact. Rig appearance/weld mapping uses names and spatial heuristics. All poses still need inspection from gameplay/preview cameras when working on a new migration.

### Effects, sound, camera, and cleanup

VFX declares attribute-driven particle/layer/beam/light templates (4-13), pooled retention and a single active update loop (284-324, 466-497), and generation-protected handles (624-643). The cap applies to retained pool size per key, not all live effects. SFX bounds per-key voices/repeat rate and crossfades music (15-18, 129-263). ArenaAmbience uses arena-scoped tags with bounded selected lists and restores several properties on stop (50-89, 171-186).

Client move serials cancel stale delayed presentation (SmashClient:239-273), while custom camera fitting and HUD sequences coordinate action framing and announcements. These mechanisms support ownership and lifecycle lessons; comments such as cheap do not establish measured performance.

## Historical checks and limits retained

validation.json:19-55 reports nine rigs with fifteen joints each, 47 animations, zero syntax/final console errors, a live primary route, two simulated clients, CPU platform/recovery checks, one injected teleport correction, duplicate request rejection, one landscape phone layout inspection, 35 loaded sounds, removed temporary tests, and Edit mode.

Those are archived claims. This documentation audit performed source/data inspection only. The two QA scripts define intended assertions and error/watchdog outcomes; they are not independently preserved raw test output. No failed-run log is stored in this assigned archive, so no specific historical failure sequence can be reconstructed here.

The report explicitly leaves these limits (57-62):

- The mix was not heard; only loaded sound assets were verified.
- Real touch gestures and physical gamepad play were not verified.
- Client-simulated movement remains; sanity checks cannot ensure knockback compliance.
- Coming-soon menu panels and a single stage remain.
- Two-client automation is a smoke test, not latency or public-server soak evidence.

The smoke route selects two fighters, excludes an unready player, waits for automatic start, returns to lobby, starts two humans, checks R15/control/elbow telemetry, confirms one hit, checks selected cinematic timer pause, and reaches results. It directly sets stock/meter/timer state and uses a test hook; this does not prove normal progression, balance, real inputs, hostile payload coverage, or durable persistence.

## Seams and pitfalls worth retaining

| Observation | Consequence and portable practice |
| --- | --- |
| Theme.TimeOptions:99 offers values not accepted by Config.RULES.times:60 | Shared options must follow the server contract; a visible control can otherwise send a rejected value |
| Results:14 counts down 12 seconds; Config.RESULTS_TIME:55 is 14 | Display should use an authoritative deadline/shared value instead of a duplicated constant |
| CoreInput changed against before-scripts but is absent updated-scripts | An edited-script export is not a complete migration; compare coverage with final standalone source and place assets |
| Config:25, Motor:12, and AnimPlayer:507/1037 retain R6/six-joint language | Migrations need documentation/assumption review alongside name substitutions |
| Preview changes global Kit instant/mute/noAnim/forceK flags | Isolate or restore preview-only changes before reusing the live modules |
| Controls writes ReservedHeight but consumers duplicate breakpoints/offsets | Give persistent UI occupancy one contract consumed by all affected surfaces |
| Conversion scripts replace existing rigs/source; polish compounds changes and appends geometry on rerun | Preserve rollback, validate exact target/mode, and review idempotency before any reuse |
| Fallbacks and pcall guards keep routes running | Missing signature assets or presentation errors still require explicit reporting and acceptance checks |

These are source observations and maintenance implications, not newly reproduced runtime failures.

## Physical file review ledger

All paths below are relative to projects/anime-bros. FULL SOURCE means complete executable-source inspection. FULL EXPORT means decoded export inspection with duplicate/difference comparison. FULL DATA means complete declarative animation parsing plus static tuple/time/metadata checks. FULL REPORT means every JSON field read. These statuses describe this audit, not engine validation. Hashes are the first twelve hexadecimal digits of SHA-256.

| Exact relative path | Role / key evidence | Inspection | Lines read | SHA-256 prefix |
| --- | --- | --- | --- | --- |
| `projects/anime-bros/claude-continuation/before-scripts.json` | Baseline: 74 embedded sources; original R6 runtime and clips | FULL EXPORT | 1–76 | 88cda76276fd |
| `projects/anime-bros/claude-continuation/convert-animations.luau` | Archived target-gated sampling, retargeting and marker preservation | FULL SOURCE | 1–85 | 9036e09fe220 |
| `projects/anime-bros/claude-continuation/convert-rigs.luau` | Archived target-gated appearance-preserving R15 rig conversion | FULL SOURCE | 1–115 | b7daf1c04403 |
| `projects/anime-bros/claude-continuation/polish-effects.luau` | Archived two-pass readability adjustment and lightning geometry | FULL SOURCE | 1–60 | f4faa8369c09 |
| `projects/anime-bros/claude-continuation/qa-multiplayer-client.luau` | Gated client selection/ready and R15/control telemetry smoke fixture | FULL SOURCE | 1–35 | b283ee8a541e |
| `projects/anime-bros/claude-continuation/qa-multiplayer-server.luau` | Gated two-client assertions, controlled state setup, watchdog and report | FULL SOURCE | 1–60 | eea3e4061d93 |
| `projects/anime-bros/claude-continuation/r15-animations.json` | R15 animation export: 47 bodies; matches every src clip | FULL EXPORT | 1–49 | b9a103ba9d9f |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirDodge.luau` | AirDodge R15 clip; 0.35s; loop=false; 13 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 7da41926e0cb |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirKick.luau` | AirKick R15 clip; 0.42s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 7ff228fc0335 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirSpin.luau` | AirSpin R15 clip; 0.45s; loop=false; 16 keys/track; markers 0.08:Hit, 0.22:Hit; fifteen joint tracks | FULL DATA | 1–22 | a6958e21277d |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirStomp.luau` | AirStomp R15 clip; 0.45s; loop=false; 15 keys/track; markers 0.14:Hit; fifteen joint tracks | FULL DATA | 1–21 | bdb51dbf3c27 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirUp.luau` | AirUp R15 clip; 0.4s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 042a04c652f8 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastCharge.luau` | CastCharge R15 clip; 0.24s; loop=true; 8 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | b2750afa1719 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastForward.luau` | CastForward R15 clip; 0.85s; loop=false; 38 keys/track; markers 0.28:Cast; fifteen joint tracks | FULL DATA | 1–21 | bacda4f260b0 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastUp.luau` | CastUp R15 clip; 0.6s; loop=false; 19 keys/track; markers 0.2:Cast; fifteen joint tracks | FULL DATA | 1–21 | 489baa56da6f |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Crouch.luau` | Crouch R15 clip; 0.1s; loop=false; 4 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 2f02f8d353c1 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.DashStrike.luau` | DashStrike R15 clip; 0.5s; loop=false; 36 keys/track; markers 0.15:Hit; fifteen joint tracks | FULL DATA | 1–21 | 57dc5b71dd97 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Defeat.luau` | Defeat R15 clip; 1.2s; loop=false; 31 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | e241e52d851b |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.DoubleJump.luau` | DoubleJump R15 clip; 0.4s; loop=false; 14 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 085d58a855cc |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Fall.luau` | Fall R15 clip; 0.5s; loop=true; 13 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 70c54425dd0b |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.GroundSlam.luau` | GroundSlam R15 clip; 0.7s; loop=false; 21 keys/track; markers 0.3:Hit; fifteen joint tracks | FULL DATA | 1–21 | 047b504e86cc |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HandSign.luau` | HandSign R15 clip; 1.2s; loop=false; 32 keys/track; markers 0.22:Cast; fifteen joint tracks | FULL DATA | 1–21 | a4eef92b69de |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyDown.luau` | HeavyDown R15 clip; 0.65s; loop=false; 21 keys/track; markers 0.27:Hit; fifteen joint tracks | FULL DATA | 1–21 | bbd9e6ca797a |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyPunch.luau` | HeavyPunch R15 clip; 0.7s; loop=false; 59 keys/track; markers 0.27:Hit; fifteen joint tracks | FULL DATA | 1–21 | 06a381a6deea |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyUp.luau` | HeavyUp R15 clip; 0.65s; loop=false; 22 keys/track; markers 0.27:Hit; fifteen joint tracks | FULL DATA | 1–21 | 867944f0e0d0 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Hitstun.luau` | Hitstun R15 clip; 0.34s; loop=false; 11 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | f7fe24068906 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Idle.luau` | Idle R15 clip; 0.9s; loop=true; 24 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | dec74d56d577 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Jump.luau` | Jump R15 clip; 0.3s; loop=false; 10 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 4bfdb9ad27e5 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Kick.luau` | Kick R15 clip; 0.4s; loop=false; 19 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | fe6fc1a8a0d6 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.KO.luau` | KO R15 clip; 0.6s; loop=false; 17 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 040b27a0b6c5 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Land.luau` | Land R15 clip; 0.2s; loop=false; 7 keys/track; markers 0:Land; fifteen joint tracks | FULL DATA | 1–21 | f8ea7b68ffff |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch1.luau` | Punch1 R15 clip; 0.28s; loop=false; 10 keys/track; markers 0.06:Hit; fifteen joint tracks | FULL DATA | 1–21 | 41c5d7961427 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch2.luau` | Punch2 R15 clip; 0.28s; loop=false; 10 keys/track; markers 0.06:Hit; fifteen joint tracks | FULL DATA | 1–21 | d4ec80a81dfe |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch3.luau` | Punch3 R15 clip; 0.36s; loop=false; 12 keys/track; markers 0.09:Hit; fifteen joint tracks | FULL DATA | 1–21 | ffaff1d02ffe |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.RisingStrike.luau` | RisingStrike R15 clip; 0.6s; loop=false; 20 keys/track; markers 0.12:Hit, 0.3:Hit; fifteen joint tracks | FULL DATA | 1–22 | deb76d59ee57 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Roll.luau` | Roll R15 clip; 0.4s; loop=false; 14 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | de5a84fbfa76 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Run.luau` | Run R15 clip; 0.46s; loop=true; 16 keys/track; markers 0:Step, 0.23:Step; fifteen joint tracks | FULL DATA | 1–22 | 367102540d38 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Shield.luau` | Shield R15 clip; 0.1s; loop=false; 4 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 5b32e12cbadc |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash1.luau` | Slash1 R15 clip; 0.28s; loop=false; 10 keys/track; markers 0.06:Hit; fifteen joint tracks | FULL DATA | 1–21 | 5400e20503b3 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash2.luau` | Slash2 R15 clip; 0.28s; loop=false; 10 keys/track; markers 0.06:Hit; fifteen joint tracks | FULL DATA | 1–21 | c67553a40157 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash3.luau` | Slash3 R15 clip; 0.36s; loop=false; 13 keys/track; markers 0.09:Hit; fifteen joint tracks | FULL DATA | 1–21 | 6ac2cadbf9d1 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashAirDown.luau` | SlashAirDown R15 clip; 0.45s; loop=false; 15 keys/track; markers 0.14:Hit; fifteen joint tracks | FULL DATA | 1–21 | c1265c8bc28a |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashHeavy.luau` | SlashHeavy R15 clip; 0.7s; loop=false; 22 keys/track; markers 0.27:Hit; fifteen joint tracks | FULL DATA | 1–21 | 352bdea676a3 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashHeavyUp.luau` | SlashHeavyUp R15 clip; 0.65s; loop=false; 22 keys/track; markers 0.27:Hit; fifteen joint tracks | FULL DATA | 1–21 | 3241627ceaac |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashLow.luau` | SlashLow R15 clip; 0.4s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 0e581959ed09 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashSpin.luau` | SlashSpin R15 clip; 0.45s; loop=false; 16 keys/track; markers 0.08:Hit, 0.22:Hit; fifteen joint tracks | FULL DATA | 1–22 | 5dda212831ad |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashUp.luau` | SlashUp R15 clip; 0.4s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 883e92b44902 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SweepKick.luau` | SweepKick R15 clip; 0.42s; loop=false; 22 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 404822176d14 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Taunt.luau` | Taunt R15 clip; 1.2s; loop=false; 35 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | b7201bcc0a1e |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Thrust.luau` | Thrust R15 clip; 0.4s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | f66a28a9f49c |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Tumble.luau` | Tumble R15 clip; 0.5s; loop=true; 13 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | 1d7d7049149e |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Ultimate.luau` | Ultimate R15 clip; 1.5s; loop=false; 42 keys/track; markers 0.9:Burst; fifteen joint tracks | FULL DATA | 1–21 | ea14a0615462 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Uppercut.luau` | Uppercut R15 clip; 0.4s; loop=false; 14 keys/track; markers 0.12:Hit; fifteen joint tracks | FULL DATA | 1–21 | 744db211fbaa |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Victory.luau` | Victory R15 clip; 1.6s; loop=false; 43 keys/track; markers none; fifteen joint tracks | FULL DATA | 1–20 | c7c0459d66ec |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.AnimPlayer.luau` | Custom layered pose compilation/playback, mirroring, modes and teardown | FULL SOURCE | 1–1054 | 62c44eb4375e |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.ArenaAmbience.luau` | Arena tag-driven ambient motion, caps, slow signals and stop/refresh | FULL SOURCE | 1–193 | ffe1c1564261 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.CoreCamera.luau` | Active-entity framing, menu sweep, hit shake/zoom and HUD bias | FULL SOURCE | 1–78 | ef9f6a3405c3 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.CoreInput.luau` | Semantic keyboard/mouse/gamepad/touch snapshot and custom touch layout | FULL SOURCE | 1–242 | 9fa9bbe3d600 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.SFX.luau` | Key/variant sound resolver, bounded voices, spatial sound, music and volume | FULL SOURCE | 1–271 | b91e98a4516c |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Background.luau` | Screen-specific layered backdrops, drift and winner accent | FULL SOURCE | 1–122 | 184c12b6bfa7 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.CharSelect.luau` | Roster/cards/tokens, host rule intent, CPU setup and Ready/Back flow | FULL SOURCE | 1–541 | 260a03de6839 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Controls.luau` | Persistent input-mode action legend and narrow-width reflow | FULL SOURCE | 1–68 | d27b2a3f7bc6 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Data.luau` | Read-only replicated snapshots, coalesced watchers and mock source | FULL SOURCE | 1–227 | c4d93d4adfd3 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.HUD.luau` | Status panels, timer, announcements, KO callouts and cinematic sequence | FULL SOURCE | 1–545 | 3245bccd3632 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Kit.luau` | Visual builders, shapes/type, safe screens, buttons, preview renders, lifecycle | FULL SOURCE | 1–772 | 10ff239189ad |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.luau` | Screen bootstrap/routing, replicated-phase mapping, input focus and announcements | FULL SOURCE | 1–239 | c0e6a0574d03 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.MainMenu.luau` | Unequal panel composition, hero asset, selection/ticker, help and placeholders | FULL SOURCE | 1–342 | 2483992d99ae |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Preview.luau` | Edit-time mock menu/setup/HUD/results construction and clear | FULL SOURCE | 1–114 | aaea6511cd5c |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Results.luau` | Winner and placement presentation, host return intent and local countdown | FULL SOURCE | 1–193 | acbf8629b3fb |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Roster.luau` | Cosmetic roster normalization, fallback metadata and preview identities | FULL SOURCE | 1–145 | 8ae8a3a6d5ec |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Theme.luau` | Typeface, semantic palette, texture/copy catalog and UI option values | FULL SOURCE | 1–109 | 289361685a27 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Transition.luau` | Slanted wipe, covered screen swap, queued replacement and destruction | FULL SOURCE | 1–82 | c0c94060b7c1 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.VFX.luau` | Attribute-driven effect playback, pooling, lifetime, tint, trails and aura | FULL SOURCE | 1–780 | f678e6e52eef |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Data.Config.luau` | Shared geometry, movement/combat, camera, rules and roster tuning | FULL SOURCE | 1–73 | b5c527793fc8 |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Shared.Motor.luau` | Split-side body simulation, jump/drop, motion, hitstop, knockback and plane lock | FULL SOURCE | 1–385 | 2bcb3588391e |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Shared.Roster.luau` | Allowed roster IDs, shared move/stat normalization and fallback content | FULL SOURCE | 1–154 | 7c26c5824426 |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Bots.luau` | Server CPU decisions/recovery/platform climbing through shared combat and motor | FULL SOURCE | 1–205 | 15557eb0a3b2 |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Combat.luau` | Authoritative legality, hitbox/projectile timelines, shield/dodge/meter and pause | FULL SOURCE | 1–398 | d191a2e0815a |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Fighters.luau` | Server entity records, spawning, attributes, KO/respawn and movement correction | FULL SOURCE | 1–300 | a22ad1197943 |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Main.luau` | Server bootstrap, request validation/rate/sequence, Studio debug hook, update loop | FULL SOURCE | 1–100 | c99f518a0d74 |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Match.luau` | Lobby/host/rules/ready, countdown/results flow, join/leave and generation tokens | FULL SOURCE | 1–340 | fddc58ae78a4 |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.MovementGuard.luau` | Gross movement plausibility envelope and server-granted allowances | FULL SOURCE | 1–38 | c72e4d8f3c12 |
| `projects/anime-bros/claude-continuation/src/StarterPlayer.StarterPlayerScripts.SmashClient.luau` | Input/prediction integration, stale-denial protection and all-client presentation | FULL SOURCE | 1–820 | 48779a73689d |
| `projects/anime-bros/claude-continuation/updated-scripts.json` | Continuation patch export: 11 runtime bodies; matches src | FULL EXPORT | 1–13 | e489b49f30e9 |
| `projects/anime-bros/claude-continuation/validation.json` | Historical completion, test claims, target, backups and limits | FULL REPORT | 1–71 | 96a4708c6b52 |

## Embedded baseline source ledger

Each member of before-scripts.json was decoded and compared with the final counterpart listed in the physical ledger. The line is its outer JSON property; the source itself contains escaped line breaks. For different executable bodies, the final body plus every differing original hunk was inspected. All original six-track animation data was statically scanned.

| Embedded source identity | before-scripts.json property line | Inspection / relationship to final source |
| --- | --- | --- |
| ServerScriptService.SmashServer.Fighters | 2 | FULL SOURCE; all distinct baseline changes inspected |
| ServerScriptService.SmashServer.Match | 3 | FULL SOURCE; normalized-equal final counterpart |
| ServerScriptService.SmashServer.Main | 4 | FULL SOURCE; all distinct baseline changes inspected |
| ServerScriptService.SmashServer.Combat | 5 | FULL SOURCE; all distinct baseline changes inspected |
| StarterPlayer.StarterPlayerScripts.SmashClient | 6 | FULL SOURCE; all distinct baseline changes inspected |
| ServerScriptService.SmashServer.Bots | 7 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.CoreCamera | 8 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.VFX | 9 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.SFX | 10 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.ArenaAmbience | 11 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI | 12 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.AnimPlayer | 13 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.CoreInput | 14 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.UI.Background | 15 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Theme | 16 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Results | 17 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Roster | 18 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.MainMenu | 19 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Preview | 20 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Transition | 21 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.Data | 22 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Client.UI.HUD | 23 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.UI.Kit | 24 | FULL SOURCE; all distinct baseline changes inspected |
| ReplicatedStorage.Smash.Client.UI.CharSelect | 25 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Assets.Animations.Run | 26 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Uppercut | 27 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Idle | 28 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.DashStrike | 29 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Defeat | 30 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.AirUp | 31 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.HeavyPunch | 32 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Land | 33 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.KO | 34 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Punch3 | 35 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashLow | 36 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.CastForward | 37 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.AirSpin | 38 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashHeavy | 39 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Punch1 | 40 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Ultimate | 41 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Thrust | 42 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.CastUp | 43 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.CastCharge | 44 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.HeavyUp | 45 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Fall | 46 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashHeavyUp | 47 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.AirStomp | 48 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.DoubleJump | 49 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashAirDown | 50 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashSpin | 51 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.AirDodge | 52 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Victory | 53 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.HeavyDown | 54 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Taunt | 55 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Tumble | 56 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Slash1 | 57 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Jump | 58 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Punch2 | 59 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.GroundSlam | 60 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.AirKick | 61 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Crouch | 62 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.RisingStrike | 63 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Hitstun | 64 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Kick | 65 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Slash3 | 66 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SweepKick | 67 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.SlashUp | 68 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.HandSign | 69 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Roll | 70 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Slash2 | 71 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Assets.Animations.Shield | 72 | FULL DATA; distinct R6 baseline, timing/loop/markers preserved |
| ReplicatedStorage.Smash.Shared.Roster | 73 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Data.Config | 74 | FULL SOURCE; normalized-equal final counterpart |
| ReplicatedStorage.Smash.Shared.Motor | 75 | FULL SOURCE; normalized-equal final counterpart |

The eleven updated-script members map directly to: AnimPlayer, UI, UI.HUD, UI.Kit, SmashClient, VFX, Fighters, UI.Controls, Main, Combat, and MovementGuard. All were decoded and normalized-equal to their physical source rows. The 47 R15 export members map one-to-one to the 47 FULL DATA rows above; all were decoded and normalized-equal. These comparisons inspect the entire export payload, not only filenames or headers.

## Guide extraction and completion boundary

The resulting [systems guide](../../../skills/rodexbot-engineering/references/production/systems-and-ownership.md) turns observed boundaries, contracts, sequence/generation handling, and preservation steps into an operational workflow. The [interface/presentation guide](../../../skills/rodexbot-ui/references/production/interface-and-presentation.md) carries observed shared primitives, snapshots, preview states, input reservation, animation coverage, effect ownership, and critique into genre-adaptable production instructions.

These recommendations deliberately do not prescribe Anime Bros constants, copyrighted character identities, exact asset IDs, a specific framework, or the custom playback system for every game. Existing root AGENTS.md, CODEX_CREATIVE_DIRECTION.md, CODEX_ART_DIRECTION.md, ANIME_BROS_LESSONS.md, and Rodexbot engineering/UI/art guidance informed the extraction. No market/discovery/economy transcript advice was needed for this assigned systems/presentation audit.

Completion of this ledger means all 85 assigned text files and their embedded source payloads have been inspected to the method stated above. It does not complete live migration, gameplay QA, art critique, physical input tests, performance work, audio listening, publication, or a release gate. The separate binary review is the coordinator's responsibility.

## Plugin edition

This report preserves the dated workspace review. Original project paths identify source artifacts in the author's workspace; those game files and assets are not bundled in Rodexbot. See [the production guide index](../../production-guide.md) for the portable instructions. Historical tests are evidence from the archive, not tests rerun by installing this plugin.
