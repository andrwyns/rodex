# Changelog

All notable changes to this plugin are recorded here. Skill names and routing behavior are part of the package interface.

## 3.20.0 — 2026-12-13

Lune specs went from 340 to 395 cases and seeded mutants from 236 to 314, none surviving; claims went from 357 to 366; the benchmark has 15 tasks. Every result comes from the simulated DataModel. Nothing new has run in Studio, on a device or against live services; [module guarantees](skills/rodex-engineering/references/module-guarantees.md#studio-validation-still-required) lists what each module still needs checked.

- **UI logic modules.** Seven tested modules for production HUDs, shops and inventories, documented in [UI logic modules](skills/rodex-ui/references/ui-logic-modules.md): `NumberFormat` (abbreviations that never round up, so 999,999 shows 999K), `VirtualGrid` (visible-range math and a bounded cell pool over an authored template for thousands of items), `PurchaseFlow` (shop states driven by server replies, with request ids, a timeout that becomes "unknown" until reconciled and stale replies rejected), `ToastQueue`, `ScreenPlacement` (tooltips that flip and clamp inside safe-area insets), `FocusMap` (gamepad `NextSelection` links) and `InputHints` (hints that follow `PreferredInput`). They fill Studio-authored GUI rather than building it.
- **Matchmaking at scale.** `Matchmaker` backfills open slots in running matches with the same reserve, record-first and atomic-claim protocol, admits only members of a confirmed fill, and reopens slots nobody answers. Tickets can be sharded across several sorted maps per mode and are paged with exclusive range bounds, so more than 200 waiting tickets are matched oldest first with bounded request units per tick and no starvation. `stats()` reports range reads and units.
- **NPC model reuse.** `NpcService` gains opt-in `reuseModels` and `Npc:despawn`: models of NPCs despawned alive return to an ObjectPool and come back with health and velocities reset. A dead NPC's model is always destroyed, since joints break in the Dead state by default.
- **Defects fixed after a second review.** `CameraFeel` merged a new hit-stop into an old chain, and its FOV spring diverged to NaN on stiff settings (now integrated implicitly). `HitFeedback` flipped the damage indicator for a camera looking straight up. `NpcBrain` sightings could pile up without limit when nobody took them. `TradeService` still reported expired requests in `get` and `activeTrade`. `ProjectileVisuals` stranded a pooled impact part when `onImpact` threw. `Matchmaker.enqueue` left a ghost ticket when players left during the ticket write.
- **Benchmark.** New task T15 (camera shake): drift-free shake around a camera script that builds from the current CFrame, caps, frame-rate-independent decay, reduced motion, invalid trauma and cleanup. Reference 1.0, naive 0.49, unchanged fixture 0.0. T06's reference manifest now ships ObjectPool, which `NpcService` requires.
- **Leaner engineering index.** [Reference implementations](skills/rodex-engineering/references/reference-implementations.md) had grown from 1,089 to 3,574 words; long rows now carry a one-line summary and the full guarantees and Studio checks moved to [module guarantees](skills/rodex-engineering/references/module-guarantees.md). The index is 1,463 words and no guarantee text was dropped. The router names analytics events and hit feedback explicitly.

## 3.19.0 — 2026-12-13

Lune specs went from 294 to 340 cases and seeded mutants from 168 to 236, none surviving; claims went from 337 to 357. Every result comes from the simulated DataModel. Nothing new has run in Studio, on a device or against live services; [reference implementations](skills/rodex-engineering/references/reference-implementations.md#studio-validation-still-required) lists what each module still needs checked.

- **Camera and hit feel.** New [`CameraFeel`](roblox/src/shared/CameraFeel.luau): trauma-based shake (trauma² × intensity, separate positional and rotational caps), an FOV kick on a critically damped spring, and a hit-stop hook that slows animation tracks without touching engine time. It restores the base camera before the default camera runs and applies its offset after, so the camera returns exactly to where it would have been, and it follows `GuiService.ReducedMotionEnabled` plus its own intensity setting. New [`HitFeedback`](roblox/src/shared/HitFeedback.luau) for damage-direction angles, hit markers and damage-to-trauma mapping, and a new [camera and hit feel](skills/rodex-art/references/production/camera-and-hit-feel.md) reference.
- **Analytics.** New [`Telemetry`](roblox/src/server/Telemetry.luau) wraps AnalyticsService economy, onboarding, funnel and custom events with input checks, the documented per-server cardinality caps, a request budget, no yielding and drop counters. `PurchaseService` gains an `onGranted` hook that fires once per durable grant, so purchase events log the saved balance. New [instrumentation guide](skills/rodex-design/references/analytics/instrumentation.md) with a measurement plan template. The docs disagree on the currency limit (5 in the API reference and Economy page, 10 in the limits table); Rodex plans for 5, and the equipment guide is corrected.
- **Projectile visuals.** New client [`ProjectileVisuals`](roblox/src/client/ProjectileVisuals.luau): tracers and impacts from ObjectPools under hard caps, one `PreRender` connection and one `BulkMoveTo` per frame, late shots fast-forwarded to the server's timeline, density scaled by QualityGovernor tier, and server-confirmed hits ending the tracer.
- **NPC group alerts.** `NpcBrain` reports each fresh sighting once and `NpcCrowd.broadcast` shares it with nearby brains as a search lead; alerted knowledge is never re-broadcast, so alerts cannot cascade. `Grid.near` and `nearIds` now reject infinite or NaN radii, which used to loop forever.
- **Trade requests need consent.** A `TradeService` request is now a pending invitation that binds only the requester until the recipient calls `acceptRequest`. Requests expire, a repeat request to the same player waits out a cooldown after a cancel, decline or timeout, and each player holds a capped number of incoming requests, so request spam can no longer lock a player into trades.
- **Test harness.** Render-step bindings run in priority order each frame, `PreRender` and `RenderStepped` fire on client worlds, and `WorldRoot:BulkMoveTo` and server AnalyticsService logging are simulated.

## 3.18.0 — 2026-12-13

Lune specs went from 221 to 294 cases and seeded mutants from 122 to 168, none surviving; claims went from 319 to 337. Every result below comes from the simulated DataModel in Lune. Nothing new has run in Studio, on a device or in a live server; [reference implementations](skills/rodex-engineering/references/reference-implementations.md#studio-validation-still-required) lists what each module still needs checked.

- **Matchmaking.** New [`Matchmaker`](roblox/src/server/Matchmaker.luau) and [matchmaking](skills/rodex-engineering/references/matchmaking.md) reference: tickets in a memory store sorted map per mode (per-ticket `UpdateAsync`, removal and refresh, which a queue cannot do), whole parties matched within skill and region windows that widen with wait time, one lease holder per mode, atomic ticket claims so a stalled matcher cannot match a ticket twice, the match record written before any claim, teleports with `TeleportOptions.ReservedServerId` and retries on `TeleportInitFailed`, requeue at the original place in line, and a destination that admits only record members by `game.PrivateServerId` and ignores client-visible teleport data.
- **NPCs.** New [`NpcBrain`](roblox/src/server/NpcBrain.luau) (sight cone, last-seen memory, decaying threat with a switch ratio, patrol, chase, attack, search, leash and flee) and [`NpcCrowd`](roblox/src/server/NpcCrowd.luau) (leased attack slots per target, separation, wake and sleep radii).
- **Defects fixed after review.** A projectile kept damaging targets after `onHit` stopped it. A scatter prop at `-0` failed to block nearby points. A teleport made right after spawn was undone by the movement validator. A stale `ObjectPool` release could hand one instance out twice (`acquire` now returns a lease for `release(item, lease)`), and destroyed in-use items now free their slot. A `TradeService` profile adapter that yields could let a second confirm apply a trade twice; the trade now closes before either write. One throwing `ProjectileService` callback stalled every shot that frame; callbacks are isolated and reported through `onError`. `ProjectileService` and `CombatHitbox` now resolve a character through parts in nested models such as armour. `ScatterPlanner` rejects zero and NaN ground normals. `MovementValidator` treats non-finite speeds as 0 and caps ground carry speed with `maxCarrySpeed`. `AnimationSlots` applies priority, looping and markers when it adjusts a playing clip.
- **Fact-check.** All 171 claims added in 3.17.0 were re-read in context. Corrections: `DistanceAttenuationBounds` is ignored in the default `Custom` rolloff mode; default characters jump with `JumpPower` 50, not `JumpHeight`; `CastShadow` is not a performance switch and stays on unless a capture shows shadow cost; Roblox's UI curriculum cites a 9×9 mm minimum touch zone; the 18+ DevEx rate excludes games where players can spawn as or switch to R6.
- **Benchmark.** New adversarial task T14 (trade duplication): bait-and-switch offers, stale-revision accepts, confirm delay, commit-time ownership re-checks and malformed offers. Reference 1.0, naive 0.53, unchanged fixture 0.0.
- **Test harness.** Lune 0.10.5's `CFrame.lookAt` and two-argument `CFrame.new` face the wrong way on Z and return NaN looking straight up; modules under test now get a corrected shim. `Player:Kick` and `Player:LoadCharacter` did nothing in the harness and now remove and respawn the player. The harness simulates memory store sorted maps, `TeleportService` and `GetJoinData`.
- **Open Cloud.** The place publishing guide now documents only `PATCH /assets/v1/assets/{placeId}`, while the Assets API reference still limits Update Asset to Models and the universes versions endpoint remains in the reference. `scripts/roblox_cloud_test.py` keeps the universes default and adds `--publish-api assets`. Neither route has been run against a live experience.

## 3.17.0 — 2026-12-13

Ten modules, eleven references and 167 claims, each checked against the Creator Docs source on 2026-12-13. Lune specs went from 134 to 221 cases and seeded mutants from 54 to 122, none surviving. The specs run in the simulated DataModel. None of the new modules has been run in Studio, on a device or in a live server yet; [reference implementations](skills/rodex-engineering/references/reference-implementations.md#studio-validation-still-required) lists what each one still needs checked.

- **Performance.** New engineering [performance](skills/rodex-engineering/references/performance.md) reference for budgets, instance streaming, replication cost, memory leaks, pooling, physics, rendering, Luau execution, asset loading and adaptive quality. The QA [performance guide](skills/rodex-qa/references/performance/guide.md) now owns measurement: MicroProfiler, Developer Console memory, Script Profiler, data ping, a budget sheet, a leak check and a streaming test. New [`ObjectPool`](roblox/src/shared/ObjectPool.luau) and [`QualityGovernor`](roblox/src/shared/QualityGovernor.luau) (frame-time tiers with hysteresis); `VFXKit.play` gains `density` and `lights` options.
- **Anti-cheat.** New [`MovementValidator`](roblox/src/server/MovementValidator.luau) scores speed, jump-arc, hover, fall and optional noclip overflow with decay, corrects before it flags and never acts on one sample, with grants for server teleports, knockback, seats and respawn. New [movement validation](skills/rodex-engineering/references/movement-validation.md) reference and a QA movement and remote abuse checklist. New adversarial benchmark task T13 (dash authority): reference 1.0, naive 0.53.
- **Trades.** New [`TradeService`](roblox/src/server/TradeService.luau): revisioned offers, dual acceptance, a confirm delay and a commit that re-checks both inventories and writes both profiles with no yield in between. It does not make two DataStore keys atomic; the shared trade id lets an audit find a half-saved trade.
- **Projectiles.** New shared [`Projectile`](roblox/src/shared/Projectile.luau) simulation (stepped raycasts that cannot tunnel, pierce rules, client catch-up) and server [`ProjectileService`](roblox/src/server/ProjectileService.luau) (origin, direction, cooldown, rewind clamp, ammo last). New [projectiles](skills/rodex-engineering/references/projectiles.md) reference.
- **UI.** [Interface patterns](skills/rodex-ui/references/interface-patterns.md) gains a quick-decision table, Scale and Offset rules, flex and wrapping, `StyleQuery` breakpoints, safe areas and top-bar insets, gamepad focus and input hints, localization and accessibility, and pass/fail device checklists. The [UI guide](skills/rodex-ui/references/ui/guide.md) fixes press feedback that stuck when a finger slid off, replaces `UIScale` readability advice, and adds motion timing and a corrected open/close module.
- **World.** Six new references: [terrain](skills/rodex-world/references/terrain/guide.md), [environment baseline](skills/rodex-world/references/environment/guide.md) (`Lighting.Technology` is deprecated; use `LightingStyle` and `PrioritizeLightingQuality`), [layout metrics](skills/rodex-world/references/layout/guide.md), [streaming-aware layout](skills/rodex-world/references/streaming/guide.md), [procedural scattering](skills/rodex-world/references/procedural/guide.md) and an [acceptance table](skills/rodex-world/references/world-building/references/acceptance.md). New [`ScatterPlanner`](roblox/src/shared/ScatterPlanner.luau) and [`TerrainField`](roblox/src/shared/TerrainField.luau). The router now splits lighting: world sets the baseline, art owns mood, local lights and post-processing.
- **Audio.** New [game audio](skills/rodex-art/references/production/game-audio.md) reference: Audio API versus legacy Sounds, a client bus graph, ducking, spatial settings, adaptive music, footsteps, cleanup, upload limits and privacy. New [`AudioMix`](roblox/src/shared/AudioMix.luau) helpers.
- **R15 and animation runtime.** New [R15 and animation runtime](skills/rodex-art/references/production/r15-and-animation-runtime.md) reference: joints (including `AnimationConstraint` joints under `AvatarJointUpgrade`), Animator replication, priority order, the default Animate script, IKControl, permissions and throttling. New [`AnimationSlots`](roblox/src/shared/AnimationSlots.luau) keeps one track per slot.
- **Corrections from an independent review.** Receipts: a matching `BindReceiptHandler` takes precedence and unmatched receipts fall through to `ProcessReceipt`, so the two can coexist during migration. ProximityPrompt: only `Triggered` is distance-checked on the server. Paid random items: disclosure and `ArePaidRandomItemsRestricted` handling added. `CreateHumanoidModelFromDescription` is replaced by its Async form. Duplicated discovery guidance was consolidated, and the claims scan backlog fell from 51 to 32 lines (CI ceiling 33).
- **Routing and tooling.** Twelve new routing cases (52 in all) and a `routing.py prompts`/`score` mode for replies collected without an agent CLI. With Haiku subagents answering in two shared-context batches per revision, the 3.16.0 and 3.17.0 descriptions both route 51 of 52 cases correctly (0.978, no forbidden loads, every negative case correct), so the broader descriptions kept routing level rather than improving it; the suite is near its ceiling. The lexical proxy rose from 0.543 to 0.609. Results: `benchmark/results/routing/external-haiku-2026-12-13.json`. The markdown validators skip hidden directories. A [mission state](docs/mission/STATE.md) and [progress report](docs/mission/PROGRESS.md) record ongoing work.

## 3.16.0 — 2026-12-12

- **Ten more clips in the R6 clip library.** The [catalog](skills/rodex-art/references/production/r6-clips/catalog.md) now holds 29 clips. The new ones are a guarded walk, a guarded sprint, a run-to-stop, a left punch, a right uppercut, a right side kick, an overhead sword cut, a spinning sword slash, and a paired clash (ClashA and ClashB, one animation placed facing itself). The sword clips document the weapon grip (`C0 = CFrame.new(0, -1.25, 0)` on the Right Arm). ClashA, ClashB and the sword clips were fitted to 2° and 0.035 studs per joint so every part stays within 3.3° and 0.074 studs in world space.

## 3.15.0 — 2026-12-12

- **R6 clip library.** New [R6 clip library](skills/rodex-art/references/production/r6-clip-library.md): 19 approved R6 clips from the user's Blender movement set, stored as `R6Clip` key-pose specs with a [catalog](skills/rodex-art/references/production/r6-clips/catalog.md) of per-clip phases, angles, offsets and rendered sheets. The clips are idle, two walks, run, jump, float, block, combat idle, four dashes, three hit reactions, guard break, light combo, heavy cross and heavy punch. Each spec keeps the Blender keys, fits Roblox easing per segment and adds breakdowns until it replays the source within 3° and 0.05 studs on every part and frame. The page covers starting a new clip from the closest one, mirroring, retiming and chaining from the shared combat stance.
- **`r6_bake.py` writes and reads specs.** `export_spec` turns a Blender action into an `R6Clip` spec module (`sample_clip`, `fit_spec`, `luau_spec`). `bake_spec` keys a spec back onto a rig. `transform_from_pose` and `pose_from_transform` port `R6Rig.transform`, and a Lune spec pins the port to the Luau module.
- **Limb offsets up to 2 studs.** `R6Clip.validate` now allows intended limb offsets up to 2 studs, up from 1.5, because the approved heavy punch sets its rear leg 1.6 studs off the hip during the lunge.

## 3.14.0 — 2026-12-12

- **VFX template library.** New [`VFXSpec`](roblox/src/shared/VFXSpec.luau) module captures any effect tree in Studio as JSON (only non-default properties, with sequences, enums, CFrames relative to the root and instance references as child paths) and builds it back at any CFrame, mapping `asset:<slot>` texture names to ids you supply. The new [VFX template library](skills/rodex-art/references/production/vfx-template-library.md) reference ships 83 templates and a 55-part flipbook library captured from a creator VFX pack, with every texture replaced by a slot name, plus a per-layer catalog, recurring emitter patterns counted over 281 emitters, eight archetypes, an original remix and capture pitfalls. A whole-pack round trip in Studio gave 0 differences over 941 instances. [`scripts/vfx_template_catalog.py`](scripts/vfx_template_catalog.py) turns any pack export into the same files. Four new Lune cases cover build, capture, asset slots and emit counts.

## 3.13.0 — 2026-12-11

- **VFX authoring workflow.** [VFX recipes](skills/rodex-art/references/production/vfx-recipes.md) gains "Authoring workflow from creator tutorials", from a 2026-12-10 study of 16 tutorials and showcases: white-on-transparent textures, an After Effects crescent-slash flipbook and Blender noise-masked shells, template aura rigs, a table of emitter tricks with their source times (steady glow from `Lifetime` 1 and `Rate` 2, `Speed` 0.001, ground ripples, black backing twins, flares, spiral beams), attribute-driven burst and linger playback, and design rules from the showcases. A 2026-12-11 extension over four creator channels and two playlists (55 videos in all) adds pacing and contrast patterns (telegraphs, a lull before the burst, impact frames with a reduced-flash option, dark framing layers, floor lights), colour and value rules, After Effects shockwave and Blender slash, tornado and lightning pipelines, and small techniques: a crossed-shard star flash, a surface-hugging trail, a Bezier projectile and a skill-to-tool conversion that keeps damage on the server.
- **Mocap and AI-assisted retargeting.** New [Mocap and retargeting](skills/rodex-art/references/production/r6-mocap-and-retarget.md) reference: choosing between existing engine clips, multi-camera capture, single-video capture and generated reference video; what makes a video trackable; headless export; aim-based retargeting with hands-first weapon grips and a per-frame blade clearance pass; the cleanup order (contacts, foot lock, swing lift, spike filter, re-grounding, teleport checks); and an R6 implied-elbow rule checked against `R6Rig.socketGap` geometry. The arm shift keeps the shoulder covered; the matching leg shift opens a hip gap, so legs keep the root-drop-and-slide approach. Footage-derived and (Unverified) except where marked (Model).
- **R6 technique digest.** A new section, "Movement systems and pack previews", adds 20 entries (#133–#154): sprint entry, directional tilt, strafing, graded landings, crouch and prone, stair leg IK, ladder and ledge, baked root height in pack jumps, held-pose falls and glides, in-place travel moves, execution pairs and weapon power from the torso, each linked to its public video at a timestamp.
- The art skill and router descriptions now name mocap retargeting.

## 3.12.0 — 2026-12-05

Distilled from a private Roblox research wiki: 16 system reference pages, ten Studio-tested Luau templates, a closed 227-video R6 animation library and a battlegrounds combat study. Third-party frames, audio, asset and place IDs, transcripts and private project data were left out. New guidance carries an evidence label: (Measured) in Studio, (Docs) with a registered claim, (Field note) from a real project, or (Unverified) research to tune before relying on it. Each new section ends with its public sources.

- **New tested modules.** [`Cleanup`](roblox/src/shared/Cleanup.luau) owns connections, instances, threads and objects and releases them in reverse order. [`StateMachine`](roblox/src/shared/StateMachine.luau) queues transitions requested inside hooks. [`ServiceLoader`](roblox/src/shared/ServiceLoader.luau) runs `Init` by priority, then `Start`. [`RoundService`](roblox/src/server/RoundService.luau) runs Waiting, Intermission, Playing and Results with locked participants, publishing a server-time `RoundEndsAt`. [`Inventory`](roblox/src/server/Inventory.luau) enforces stack and slot caps and makes soft-currency purchases that change nothing on failure. [`CombatHitbox`](roblox/src/server/CombatHitbox.luau) runs `GetPartBoundsInBox` melee queries that hit each model once per swing, with cooldowns shared by players and NPCs. [`PositionHistory`](roblox/src/shared/PositionHistory.luau) with `CombatHitbox:tryClaim` adds bounded lag compensation: a client-reported hit is checked against both characters at the same past time, within a rewind limit and line of sight. The existing `Main` bootstrap is unchanged.
- **`PlayerDataStore` fills nested template fields.** Missing keys inside nested record tables are now filled on load. Arrays and stored values are never merged. Keep collections such as inventories empty in the template, or their defaults come back after a player removes them.
- **Lune and engine coverage.** Four new spec files (29 cases) and a nested-reconcile case, 15 new mutants (54 in all, none survive), and the harness simulates `Workspace:GetPartBoundsInBox`. The engine spec adds Cleanup, `GetPartBoundsInBox` and `CFrame:Lerp` cases, which have not run yet: `qa.py cloud` needs credentials. [Reference implementations](skills/rodex-engineering/references/reference-implementations.md) lists what each module still needs checked in Studio.
- **Engineering.** New [physics](skills/rodex-engineering/references/physics.md) and [rounds and generation](skills/rodex-engineering/references/rounds-and-generation.md) references. Networking adds transport, ordering and server-time scheduling. Actions and game feel adds server hit detection, a provisional heavy-strike timeline with its acceptance matrix, event ordering, three latency policies, and weapon and projectile lessons. Data stores, NPCs, Luau and equipment gain limits, starting values, pitfalls and economy rules.
- **Art.** New [combat audio](skills/rodex-art/references/production/combat-audio.md) reference with a cue sheet, prediction rules, audio API pitfalls and punch layering. Cinematics adds paired-rig strikes, camera restore and a regression checklist. VFX recipes add electrical strikes, ground cracks and heavy-hit readability, and correct `EmitDirection` to `EmissionDirection`. A new [R6 technique digest](skills/rodex-art/references/production/r6-technique-digest.md) holds about 95 footage-derived techniques, each linked to its public video at a timestamp. The parried-attacker hold (now 0.25–0.45 s) and barrage cadence (about 6 punches per second) were re-stated from stronger evidence.
- **UI, design, QA, research and world.** A device acceptance matrix, accessibility properties by name, and a new [simulator HUD recipes](skills/rodex-ui/references/simulator-hud-recipes.md) reference. The discovery guidance replaces the outdated 500-player rule with the documented 100 unique plays from highly engaged users, plus current recommendation signals and an impression-drop diagnosis. Also added: game-design implications and economy balance rules, data-safe release and incident order, player-text filtering, Studio and MCP field notes, a latency baseline, scaling patterns, a dated platform roadmap, and import specifications with asset permissions.
- 93 new claims, each checked against Creator Docs on 2026-12-05 (152 in all). The engineering and art skill descriptions and the router now name hitboxes, lag compensation, physics, rounds, combat audio and cinematics.

## 3.11.0 — 2026-12-04

- **Blocking preview and spacing guidance.** `R6Clip.stepped(spec)` returns a copy of a clip spec whose poses all hold until the next key (`Constant` + `Out`, measured in Studio), so key poses can be reviewed before splining. The R6 animation guide gains a section on blocking, leading with the driving part, hand-set spacing, contacts that arrive at speed and planted feet, drawn from four Roblox animation Shorts.
- **Tucked limbs: implied knees and elbows without gaps.** Limbs may now translate as long as the block still covers its joint. `R6Rig.socketGap` measures the distance from a joint to its block, and the new `slide` pose field moves a limb or the head along its own axis toward its joint. `R6Clip.validate` accepts any offset or slide that leaves the joint covered, rejects gaps above 0.05 studs at a key and above 0.1 studs partway through a blend, and `R6Clip.auditSockets` now lists only gaps. Five reference-style poses (sword crouch, raised-knee guard, two-handed overhead, seated, high kick) were built and measured in Studio; the guide's new "Tucked limbs" section gives their values.
- **Stand arms may slide further out.** `R6Clip.validate` now allows intended limb offsets up to 1.5 studs, up from 1. The user's approved Star Platinum, King Crimson Requiem and The World clips slide an arm up to 1.36 studs out of the shoulder on heavy punches, barrages and rush strikes, which the old limit rejected.

## 3.10.0 — 2026-12-04

- **Typed reference modules for animation and VFX.** Agents and scripts can now read exact types instead of prose. [`R6Rig`](roblox/src/shared/R6Rig.luau) holds the default R6 Motor6D values (read from Studio) and turns named angles (`forward`, `out`, `twist` on limbs; `forward`, `tilt`, `yaw` on the torso and head) into a Motor6D transform that keeps every limb in its socket. [`R6Clip`](roblox/src/shared/R6Clip.luau) validates a typed clip spec and builds its KeyframeSequence, with markers, easing, priority, an `onMarkers` helper and the socket audit. [`VFXKit`](roblox/src/shared/VFXKit.luau) validates and plays typed effect recipes made of burst, stream, beam and light layers with the eight layer roles, tier length and particle budgets, reduced flash and cleanup.
- **Blender clips export straight to Roblox.** [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py) adds `export_luau()`, which samples a baked action and writes Luau that builds the KeyframeSequence in Studio, optionally posing only the joints a clip owns. The exported front kick matched the Blender pose to 0.0003 studs when played in Studio.
- **Measured engine facts in [R6 animation](skills/rodex-art/references/production/r6-animation.md#authoring-keyframes-with-luau):** legacy `Cubic` easing swaps In and Out (`CubicV2` does not), Pose easing describes the segment leaving the key, rotations blend by normalised linear interpolation, `Weight = 0` container Poses leave lower-priority tracks in control while identity Poses override them, and edit-mode preview must wait for a registered track to load.
- **[VFX recipes](skills/rodex-art/references/production/vfx-recipes.md)** adds the typed recipe workflow, a beat timing table, phase-frozen capture and a LightEmission caveat for pale maps, and replaces the tutorial's enable-then-disable bursts with `Emit`.
- The Lune harness simulates `ParticleEmitter:Emit`. New specs cover R6Rig signs and sockets, R6Clip validation and building, and VFXKit validation and scheduling, with six new mutants. Python tests pin the exporter's joint table to the Studio values.
- Findings from a review of the [SyphoDev Roblox skills](https://github.com/SyphoDev-yt/roblox-ai-skills) were re-measured in Studio before use and are credited where they appear.

## 3.9.1 — 2026-12-04

- **The socket audit keeps intended stand offsets.** The Luau socket audit in [R6 animation](skills/rodex-art/references/production/r6-animation.md#fixing-existing-animations-in-studio) stripped every limb translation, which would remove a stand's `hip_offset` and `extend`. A KeyframeSequence with the attribute `IntendedOffsets = true` is still listed but never stripped. Export step 8 and the stand recipe tell you to set it on stand clips and to compare the listed offsets with the spec.

## 3.9.0 — 2026-12-04

- **Floating stands keep their legs forward.** [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py) adds a `hang` leg form and a `hang(forward, side, twist)` helper. A `hang` leg is a torso-space direction, so it rides the body's lean and twist. Before, a floating leg could only follow a world direction, so a stand pitched into a punch kept its legs vertical and looked as if it stood on air. A leg that mixes `hang` with other forms in one clip raises an error.
- [R6 animation](skills/rodex-art/references/production/r6-animation.md) adds Floating stand attacks. Hold straight legs forward of the hips, 20–35° at rest, which reads as bent knees. Swing them 55–75° from the torso at contact, and keep both feet about 15° ahead of the hips on every frame in profile. The Floating stand preset, the weak-points table and the review checklist are updated to match.
- **Grounded attacks aimed at someone.** [R6 animation](skills/rodex-art/references/production/r6-animation.md) adds Attacks aimed at someone. These rules hold for any strike, a stand's included: a split-stance triangle that never steps, a compact face guard, a two-stage pull-back routed low and out, a 2–3 frame eased hit with set torso turn, pitch, tilt and drop, a held follow-through, chaining from the previous twist, a dip before idle, and front, profile and over-the-shoulder review cameras. Legs explains why the outer-edge hip pivot makes sideways-placed feet fail on a low torso. Floating stand attacks are now used only when asked for.
- `r6_bake.py` adds `stance(forward, side, turn, twist)`, a grounded leg given as fixed angles that can turn with the hips. Added a tested [double punch](skills/rodex-art/scripts/examples/double_punch.py) (rear cross, lead punch) built on the new rules. The floating stand double punch example was removed after the user rejected it.
- **Floating stand punches pull the shoulder back.** The R6 guide now makes the compact pull-back the default for punches: the torso turn carries the shoulder back while the arm keeps pointing forward, so the fist faces the target. A swing down and behind the body is kept for heavy attacks. Punches add a bounce and recoil after contact. Floating stand legs trail back, away from the target, and hold that pose through attacks with `stance(-28, side, yaw / 3)` instead of swinging on every hit. A new optional `hip_offset` spec key moves both hip joints in torso space, so a floating stand's whole legs can sit further forward and up. A new optional per-key `"extend"` slides an arm out of its shoulder along its own direction, so a stand's punch reaches further. A tested floating [stand double punch](skills/rodex-art/scripts/examples/stand_double_punch.py) shows all three.
- **Approved stand punch recipe.** [R6 animation](skills/rodex-art/references/production/r6-animation.md) replaces Floating stand attacks with the recipe the user approved: held trailing legs moved by `hip_offset`, horizontal pull-backs, hits that slide the arm out with `extend`, a bounce, exact frames and values, a seven-step workflow and an approved key-pose sheet. `r6_bake.py` adds `limb_angles()` and `pose_report()` to check arm and leg angles against the recipe before rendering.
- **Floating stands keep moving.** `r6_bake.py` adds `float_loop()`, a seamless idle loop for floating characters in which the body bobs and turns, the chest pitches, the arms drift, the legs flutter and the head follows, each on its own phase. `breathe()` adds `sway`. Added [`stand_idles.py`](skills/rodex-art/scripts/examples/stand_idles.py): three floating stand idles (arms crossed, fists up, arm out) with recipe legs. A looping render is in [images/stand-idles-loop.jpg](skills/rodex-art/references/production/images/stand-idles-loop.jpg).
- The [reference library](skills/rodex-art/references/production/r6-reference-library.md) adds a battlegrounds M1 showcase, a JoJo stand kit and a stand giveaway clip, and re-reads the cross punch and Shmolp punch tutorial entries.
- The floating stand idle in [`idle_poses.py`](skills/rodex-art/scripts/examples/idle_poses.py) now holds its legs 20–32° forward. Before, one leg swung back.
- The [reference library](skills/rodex-art/references/production/r6-reference-library.md) entry for the Moon Animator punch tutorial was re-read from frames. The legs there are whole straight legs swung forward from the hip, not shins with knee offsets.

## 3.8.0 — 2026-12-03

- **R6 limbs are rigid again.** [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py) no longer moves arm and leg blocks out of their sockets to suggest elbows and knees. Every limb now only rotates about its real Motor6D pivot (shoulder: the arm's inner face, 0.5 studs below its top; hip: the leg's outer top edge), as in game, so no frame shows a gap at the shoulder or hip and the pose no longer changes shape between keys. Planted legs are solved every frame so the sole stays on the floor at any hip height, and `bake()` reports each leg's largest contact error. `rig_from_mesh()` puts the bone heads on the pivots and locks limb and head location. Specs from 3.7 still run (bend hints and reach lengths are ignored) but need their torso heights raised by about 0.4 studs.
- `r6_bake.py` adds `breathe()`, which turns one pose into a looping idle that only breathes (chest tilt, arms floating out slightly, head settling a few frames later), and a tested [`idle_poses.py`](skills/rodex-art/scripts/examples/idle_poses.py) with a hand-on-hip player stance and a floating stand idle.
- [R6 animation](skills/rodex-art/references/production/r6-animation.md) replaces the two-segment model with Rigid limbs (pivot table, stance height versus leg splay, roll and pitch lifting a hip, suggesting a bend with the whole limb), Posing rigid limbs with arm and leg angle presets, a pose library drawn from A Universal Time stand and spec renders, Idle and held poses, and a Luau socket audit that finds and strips limb translation in existing KeyframeSequences. The Luau authoring formula keeps only the rotation for limbs and the head.
- The heavy punch, front kick, M1 chain and target specs are re-authored for rigid limbs and re-tested in Blender: no socket gaps, planted feet within 0.03 studs of the floor except on intended steps and lifts.
- [R6 animation](skills/rodex-art/references/production/r6-animation.md) gains a Combat systems section drawn from 11 battlegrounds, stand-game and combat-system videos. It covers timing contrast, M1 chain structure and finishers (knockback, launch, downslam), heavy and weapon attacks, block, parry and guard break, dashes, double jump and wall movement, stands and barrages, and readability effects and cinematic beatdown cameras. It adds a Blender walk build order and loop-seam method.
- The [R6 reference library](skills/rodex-art/references/production/r6-reference-library.md) adds a Combat system showcases section with timestamped observations for those videos, and a Blender walk tutorial.
- [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py) adds `rig_from_mesh()`, which turns a joined R6 mesh into the armature `bake()` expects: it centres and turns the mesh, builds seven bones and weights each mesh island rigidly. Its part classifier is unit-tested.
- Added a tested three-hit [M1 chain spec](skills/rodex-art/scripts/examples/m1_combo.py): lead jab, rear cross and an uppercut finisher with a held follow-through. Its strikes lean 28–33° into the target, and the uppercut sinks, rises and arches with the off arm flung back as a counterweight.
- [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py) adds `copy_rig()` for a second rig (a target or a stand) placed and turned in world space. Added a tested [target reaction spec](skills/rodex-art/scripts/examples/m1_combo_target.py) for the M1 chain: head-snap and twist reactions on the contact frames, a doubled-over stun, then an uppercut launch, a backward rotation and a landing with a bounce. The chain now shuffles one stud forward before the uppercut so the finisher reaches the target.
- `r6_bake.py` adds `ease_in` segments (accelerating into a key, for falls and landings) and `retime()`, which moves a spec's keys through a (posing frame, game frame) map. The M1 chain and its target are retimed from 62 to 40 frames (1.33 s) with the same map. Strikes take 2 frames (2.5 for the uppercut), the finisher's static hold becomes a moving accent, and the target's landing accelerates into the floor instead of hanging.
- R6 animation adds "Rhythm at fight speed": retime instead of re-posing, a frame budget for a three-hit chain, accenting climaxes without stopping, gravity timing for launched bodies, and re-checking contacts after a retime.
- R6 animation adds "Animating the target": placing the target from the measured reach, closing the distance for short-range finishers, reacting on the contact frame, checking contact on the mesh, launch and landing, and rigid limbs on a limp body.
- R6 animation adds a table of weak points found when testing the chain, with fixes: upright strikes, a finisher without lift, a hanging off arm, off-arm flips, sliding feet, feet lifting after a torso change, and release pops. The review checklist adds a "commit to the pose" check.

## 3.7.1 — 2026-12-02

- Added an eight-layer build method (core, body, dark twin, motion, contact, debris, tail, light) and a flipbook section to [VFX recipes](skills/rodex-art/references/production/vfx-recipes.md), and rewrote the explosion recipe as a worked example.

## 3.7.0 — 2026-12-02

- Added [`r6_bake.py`](skills/rodex-art/scripts/r6_bake.py), a Blender script that bakes a smooth R6 animation from a few key poses using two-segment limbs, a monotone cubic with ease-out strikes and `through` breakdown keys, planted feet, quaternion continuity and a per-bone pop report. Keys are authored at 30 fps and baked at 60 fps by default for smoother playback. Its interpolation is unit-tested without Blender.
- Added two tested specs: the 53-frame [heavy punch](skills/rodex-art/scripts/examples/heavy_punch.py) and a 40-frame rear-leg [front kick](skills/rodex-art/scripts/examples/front_kick.py) (weight shift, knee chamber, waist-height extension, exaggerated impact, re-chamber, landing).
- [R6 animation](skills/rodex-art/references/production/r6-animation.md) points to the script and adds lessons from the kick: breakdown keys on arcs, stable elbow and knee hints, and pacing for large swings.

## 3.6.1 — 2026-12-02

- [R6 animation](skills/rodex-art/references/production/r6-animation.md) adds a Blender step that bakes every frame from smoothly interpolated pose controls (monotone cubic, ease-out strike, per-frame two-segment solve), plus a "no pops" review check.
- The heavy punch phase table is retimed to 53 frames and corrects the arm placement from the reference: the cocked fist stays at chest height with the elbow behind the body, the hit arm is straight at shoulder height, the torso squares up instead of tipping hard, and the guard elbow drops to the ribs.

## 3.6.0 — 2026-12-02

- [R6 animation](skills/rodex-art/references/production/r6-animation.md) now teaches the two-segment model. Each limb block is the forearm or shin, its top sits at the implied elbow or knee, and the invisible upper arm or thigh spans the gap to the socket. Includes a two-bone solver, a heavy punch phase table, the stance and guard pose, and Blender lessons on joined-mesh rigs, world-space arm targets, quaternion sign continuity, Blender 5 layered actions and keeping tilted feet on the floor.
- Added the [R6 reference library](skills/rodex-art/references/production/r6-reference-library.md). It registers ten punch and technique videos with timestamped observations, a procedure for studying and adding references, and seven lessons drawn across them: four core poses, slow load and fast strike, a hard torso tip on the hit, planted feet in a leg triangle, a long follow-through, a dip before idle and a leading head.
- The R6 reference library now covers kicks, weapon swings, idles, walks and runs, jumps and ragdoll knock-backs, with 11 more videos and lessons per type. R6 animation gains an "Other action types" table and ball-bounce easing for locomotion.
- The heavy punch phase table now includes the hit tip, a follow-through and the retract-and-dip recovery, over 64 frames.
- Added field lessons from a Roblox stand-combat game: server-side item lists and grant-before-destroy, hit windows for client-owned dashes, procedural `Motor6D.Transform` poses and rig checks, one tween per property, and a Toolbox backdoor pattern for audits.


## 3.5.1 — 2026-12-02

- Added a step-by-step beam slash workflow to [VFX recipes](skills/rodex-art/references/production/vfx-recipes.md): layered slash particles, a curved beam ring with a sweep script, ground wind, a highlight flash, debris and weapon wind.

## 3.5.0 — 2026-12-02

- Added [VFX recipes and replication](skills/rodex-art/references/production/vfx-recipes.md) to the art skill. It covers emitter shapes and properties checked against the ParticleEmitter reference, Studio template organization, a server relay with validation and rate limiting, and recipes for impacts, slashes, explosions, lightning, beams, auras, ice, portals and holographic effects drawn from a study of 21 community videos.
- Added [R6 animation](skills/rodex-art/references/production/r6-animation.md) to the art skill. It shows how to imply elbows and knees on rigid R6 limbs by keying position as well as rotation, gives walk and run timing and phase tables, and covers Animation Editor, Luau KeyframeSequence authoring and Blender workflows with a review checklist.

## 3.4.0 — 2026-12-02

- Copy reference scripts directly into Studio Explorer. Lune now exports reference, benchmark and engine-test places.
- Removed explanatory comments from the Luau scripts and preserved tooling directives.

## 3.3.0 — 2026-12-02

- The engineering skill now guides Explorer organization with a shop example covering shared functions, server modules, private templates, client controllers and the live world.
- The UI skill defaults to hand-authoring editable screens in Studio. It covers templates for dynamic lists, behavior scripts and verifying the source hierarchy after Play. Scripted GUI construction is opt-in.

## 3.2.0 — 2026-12-01

- Refreshed the [Roblox platform map](skills/rodex-research/references/current-platform.md) against Creator Docs and engine release 749. Updated the test harness API index from Studio 749.
- Corrected shipping guidance for gradients, shadows, corners and strokes, distinguished pass trials from permanent ownership, and clarified DataStore budget scopes.
- Updated the claims registry with source passages for previously manual documentation checks. Release announcements remain separately identified where API descriptions lag the rollout.

## 3.1.1 — 2026-12-01

- Added [touch and controller test steps and results](skills/rodex-ui/references/shop-card-effects.md#touch-and-controller-results) for the specimen card. Studio reported one activation per tap or Xbox A press, with the item halo and reveal verified in both directions.

## 3.1.0 — 2026-12-01

- Added [Studio layout recipes](skills/rodex-ui/references/studio-layout-recipes.md) for edge HUDs, scrolling shops, rewards and trades, with measurements and a workflow for checking the rendered result.
- Added [timestamped gameplay studies](skills/rodex-ui/references/gameplay-ui-study.md) of collection, appearance editing and contextual interaction.
- Added [ShopCardEffects and a playable specimen card](skills/rodex-ui/references/shop-card-effects.md) with hover and press feedback, a tinted item halo, a reveal sweep and reduced-motion support.

## 3.0.0 — 2026-12-01

- Renamed the plugin, marketplace and eight skills from Rodexbot to Rodex. See the [upgrade instructions](SETUP.md#upgrading-from-rodexbot) for existing installations and saved prompts.
- Added six [first-playable routes](skills/rodex-design/references/game-design/first-playables.md), a [tested equipment example](skills/rodex-engineering/references/equipment.md), and focused code review and purchase-flow audits.
- Integrated field checks for collision gaps, automatic-door routes, HUD and projected-marker alignment, loading readiness, current Play logs and cloned Tool templates.
- Preserved comparisons with historical plugin versions and added a validation check for malformed skill descriptions.

## 2.4.1 — 2026-12-01

- Added repository contributor instructions in [AGENTS.md](AGENTS.md) and a one-line [CLAUDE.md](CLAUDE.md) that directs readers to them.

## 2.4.0 — public release, 2026-12-01

- Merged the 2.3.0 and 2.4.0 development work into `main`. The Mac install now uses the repository marketplace and tagged release. A clean Codex installation exposed all eight skills.
- Added an original [desktop and phone Studio fixture](benchmark/results/ui-holdout/README.md) to compare predicted layout and color with observed output. The layout check now counts missing or replaced GUI objects against the expected total.
- Fixed duplicate purchase grants after long receipt histories, refused newer save schemas, made failed migrations leave the original record unlocked when it was unlocked before the attempt, and bounded NPC movement retries. Receipt IDs are retained by default. Games that set a history cap defer new receipts when capacity is reached.
- Runs the full Python and Luau checks on pull requests and on `main`, with the Linux release tools verified by SHA-256. Open Cloud clients send credentials only on their original request.

### October 18 development changes

- Added a reference-UI replication workflow (`skills/rodexbot-ui/references/replication/`): intake and measurement sheet, style cookbook with the exact values of the captured shop, StyleKit spec reference, image-piece rules, and Roblox UI facts labelled by source (official docs, captures, community).
- Added `StyleKit` (`roblox/src/shared/StyleKit.luau`): builds UI from JSON or Luau specs with tokens, styles, modifier shorthands (corners, stacked strokes, gradients, layouts, shadows) and recipes (shine strip, tiled pattern, layered outlined text, drop shadow). It also serializes UI to the capture format. Property types are generated from Roblox reflection data (`scripts/gen_stylekit_types.luau`). Covered by 13 Lune specs, including layout, and 6 new mutants.
- Added `skills/rodexbot-ui/scripts/uitool.py`, which covers:
  - measuring images: grid, zoom, sample, palette, stroke runs, gradient fitting, UDim2 conversion;
  - an offline preview renderer and reference comparison (delta E and SSIM, per-element worst regions);
  - capture → spec and token extraction;
  - procedural image pieces with 9-slice and tile metadata and alpha bleeding;
  - sprite-sheet packing;
  - an Open Cloud asset uploader that defaults to a dry run.
- Extended the Lune layout model: list alignment, `Wraps`, scrolling-canvas sizing, child-order ties, and accumulated rotation. Rebuilding the three captured UIs through StyleKit reproduces all 300 GUI rectangles within 1 px. This is an in-sample check; see `benchmark/results/ui-replication/`.
- Registered 14 UI and Open Cloud claims with official quotes. 43 of 43 recorded quotes are present in the current Creator Docs source.
- Not done: no Studio render, real upload, or analysis of the user's own `UI Reference` folder, which was not accessible to this session.

## 2.3.0 — 2026-10-11

- Added tested Luau reference modules in a Rojo template (`roblox/`): validated and rate-limited remotes, session-locked player data, idempotent developer-product fulfillment, and NPC lifecycle. 54 Lune specs run in a deterministic simulated DataModel, and 21 seeded defects are all detected by `scripts/mutation_check.py`.
- Added executable QA: `scripts/qa.py` (StyLua, selene, strict `luau-analyze`, Lune specs, Rojo build and placement checks, mutation checks) with pinned tool versions; engine specs and an Open Cloud Luau-execution adapter (not yet run: needs credentials).
- Added a baseline-vs-treatment benchmark (`benchmark/`): 12 tasks with hidden behavioral checks, a weighted rubric, stored reference and naive solutions that validate the checks, a randomized multi-trial runner with Claude Code (flags checked) and Codex (unverified) adapters, paired bootstrap and sign-flip statistics, and blinded human review. No live agent comparison has been run.
- Added `docs/claims/claims.json` and `scripts/check_claims.py`: 31 API-, limit- and policy-sensitive claims with anchors, official sources, verification dates and drift and staleness checks. 17 were re-verified against the Creator Docs source on 2026-10-11.
- Sharpened all eight skill descriptions and the router table for routing (shop, camera and NPC splits). Added 40 routing scenarios and an evaluator (lexical proxy run; live model evaluation not yet run).
- Added Claude Code support (`.claude-plugin/plugin.json` and a single-plugin marketplace) reusing the same skills. The validator checks both manifests agree.
- Consolidated four prose verification records into `docs/history/verification-records.md` and moved historical plans and specs to `docs/history/`. Added `docs/VALIDATION.md`.
- Corrected the ProcessReceipt description: Roblox has no time-based retry after `NotProcessedYet`.

## 2.2.0 — 2026-10-03

- Integrated ten portable production guides into the existing eight roles, with selective routing for creative direction, ownership, actions, world composition, interfaces, motion/VFX, inspection, reference adaptation and validation.
- Added the complete 280-file Anime Bros audit, dated evidence reports and a provenance manifest without bundling game source or assets. Preserved authorship, binary inspection and historical-test limits.
- Strengthened authored player moments, actual-view critique, timing/request identity, temporary-state restoration and visibility-aware layout checks.
- Added supplemental workspace findings and farming lifecycle patterns; preserved existing growth and simulator UI coverage rather than duplicating it.
- Distinguished live, exported and saved revisions, including a later live-build handoff with no refreshed source mirrors.

## 2.1.0 — 2026-09-29

- Added a simulator UI reference from three user-supplied StarterGui screens, with complete typed records for 609 instances and 31 image asset mappings.
- Documented exact fonts, scaled strokes, gradients, hidden categories, layouts, duplicate-name nodes and the full trade animation source.
- Added five Studio screenshots and faithful-reproduction guidance; distinguished visual fixtures, inspected scripts and untested runtime behavior.
- Added archive integrity checks and a retrieval/application review for the UI skill.

## 2.0.0 — 2026-09-29

- Renamed the plugin to `rodexbot`; kept the existing GitHub repository and submodule path.
- Consolidated 24 skill entry points into eight roles with selective topic references and interface prompts.
- Preserved specialist coverage, added a complete migration table and bounded role/subagent handoff contracts inspired by Claudeblox.
- Added dated research covering 49 official documents, 18 DevForum topics, and observable UI examples from eight experiences.
- Corrected failed-load save eligibility, client interaction trust boundaries, script placement and analytics API assumptions.
- Added current platform navigation, optional community techniques, UI inventory/modal/focus recipes, and source freshness guidance.
- Generalized router validation to the manifest name and added identity/path tests; recorded structural and application verification separately from Studio runtime.

## 1.3.0 — 2026-09-29

- Added `roblox-world-building`, `roblox-npc`, `roblox-art-direction`, and `roblox-playtesting` with focused triggers and conditional references.
- Adapted Claudeblox room blueprints, environmental layers, NPC behavior, scene review, and structural/gameplay QA into harness-neutral guidance.
- Added Studio capability discovery, scoped edit recovery, production handoffs, and fresh release evidence without bundling a runtime or control bridge.
- Extended architecture, automation, polish, release, routing, and compatibility guidance.
- Recorded pinned upstream provenance, retained the MIT notice, and added fresh-context application scenarios and verification evidence.

## Prior maintenance

- Added explicit trigger boundaries to all packaged skills and adjacent-skill precedence to the router.
- Added compatibility guidance for remote validation, profile release, and connection cleanup.
- Clarified the plugin as manual-use guidance and kept local structural validation as optional maintainer tooling.
- Deferred hooks and slash-command metadata until the marketplace runtime exposes supported contracts.

## 1.2.0

- Added full Roblox development workflow coverage across design, implementation, debugging, polish, release, and live operations.
