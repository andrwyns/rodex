# Version 4 adaptation and saved-place review

Audit date: 2026-10-03. Scope: all 32 original `v4-adaptation/` files, the project-root README and the one binary file in `claude-continuation/`: **34 original files**.

This is retrospective archive inspection. No archived installers/tests/helpers were executed, no live Studio sessions were opened or changed, and historical runtime outcomes were not rerun. Source was read directly or reconstructed through full-content equivalence and complete changed hunks against reviewed baselines. Declarative tables and JSON were parsed in full; the PNG was viewed. Binary inspection is described separately below.

## Project/version boundaries

The project README identifies `src/` and `revival/` as a revival of the original Anime Bros place, with the separate “100x cooler” place used for comparison. The continuation and later feature passes target the separate place. The Version 4 report identifies a further donor/reference session and a selective adaptation into the later target.

These branches do not form one interchangeable filesystem deployment. The old saved R15 place predates later ultimate/fluid/Version 4 changes. The Version 4 report explicitly records no save, export or publish in that pass. Historical final-state records identify particular builds; this audit does not establish the current open Studio state.

## Decisions supported by the files

1. **Compare before replacing.** `assets/inspect-template.luau:2` defines a selected property allowlist, while its serializer preserves types and stable hierarchy paths. The full manifests cover 55 donor templates and 706 nodes. The comparison finds 46 equal templates and nine differing templates.
2. **Preserve working consumers.** `assets/restore-variants.luau:1` guards the target place and creates separate Version4 variants. It checks collisions, source availability and executable descendants, and applies typed deltas to clones before adopting them.
3. **Read back the result.** All nine readback manifests equal their donor selected-property/hierarchy/attribute/tag records after normalizing variant root names and references. This audit independently recomputed that archive comparison. No selected-property read failures are recorded.
4. **Restore useful detail selectively.** `runtime/RestoreNormalVfx.luau` preserves ordinary swing/release sound timing, restores particle-rich sword strokes and anticipation/contact responses, limits repeated summon models and gives loops explicit durations.
5. **Split shared spectacle from local rhythm.** `runtime/UltimateSequence.luau:265` declares the fields owned by cinematic sculptures; derived arena cues omit those duplicates. Contact bursts use individual action timestamps. Ground cracks require appropriate real ground; effect light contribution is independently reduced.
6. **Own delayed work.** `runtime/SmashClient.luau:327` checks action serial, actor membership, generation and phase before callbacks. Ultimate handles are tracked and cleaned up on cancellation/removal.
7. **Tie refinements to contacts.** `runtime/UltimateEffects.luau:31` defines contact timestamps; the final effects use action-local elapsed time to punctuate beats, join a dragon body, stagger summons and move a fist into its slam. Director deltas adjust individual camera shots rather than applying a uniform distance.
8. **Make inspection possible.** `qa-preview.luau` creates isolated module copies, fixed-time poses and a rendered preview in the actual arena. `runtime/VFX.luau:840` supports finite seek operations and generation-safe handles. A seek does not replay past particle bursts.
9. **Critique the combined picture.** The report and final source omit an unrelated lightning pillar from Luffy's arena sequence and reduce combined lighting after a rendered finisher obscured the arena.

These decisions support adaptable instructions about authoring, ownership, selective fidelity, inspection and refinement. They do not reveal an agent's hidden reasoning or establish the author of every inherited body.

## Data and evidence checked during this audit

The full normal-presentation literal tables were parsed without executing Luau. Both baseline and final maps contain eight entity keys and 20 slots each. There are 152 nonultimate slots and 238 final normal VFX cues. Of those normal slots, 140 differ in at least one presentation field; processing 152 slots did not mean changing every slot. All eight Ultimate entries remain equal between those normal-overlay tables.

All donor/target/readback manifest values were parsed and compared. Equality is limited to the explicit readable property schema. Internal Roblox mesh payloads, every engine property and live asset permissions are outside that claim.

The QA chronology is retained:
- `qa-first-run.json`: failure. Server gameplay cases reported acceptance, but both clients recorded a nil callback and zero observed expected attack cues.
- `qa-final-run.json`: success after correction; it records 71 lifecycle checks per client and 78 expected observed non-ground cues. Its maximum recorded cue delta is about 20.36 ms.
- `qa-final-after-light-pass.json`: final recorded success; 73 lifecycle checks per client, 77 non-ground cues per client, no captured errors, 75 successful cinematic content loads per client. Its maximum recorded cue delta is about 19.34 ms.

These are historical local automated-test results, not real-network guarantees. Repeated same-key cue matching in the probe selects the nearest timestamp with tolerance; it is not a unique event-ID verifier for every repeated cue. Ground-only cues are excluded from that expected-cue check. Frame intervals are roughly 68 ms at the 95th percentile on the shared test machine; they do not certify a target device budget or consistent smoothness.

The viewed `luffy-final.png` shows the black fist/arm as a central silhouette, fine white arcs and red contact marks, a detailed shrine/urban backdrop and luminous ground response. It also contains very bright white characters/road regions. The capture is a frame-level composition record; it cannot establish continuous motion quality, human play feel or a listened audio mix. Historical report claims of additional inspected views remain report claims, since those extra captures are not all stored here.

## Saved R15 place: binary inspection

File: `claude-continuation/Anime Bros 100x cooler - R15.rbxl`, 1,719,115 bytes.

Read the complete binary and validated chunk framing/end offset. Decompressed every compressed chunk using the local Python Zstandard runtime. Parsed all instance class records, hierarchy referents, names, string/bool properties and every embedded script Source. The archive contains:
- 117 instance classes and 6,520 instances.
- 2,231 chunks: one shared-string chunk, 117 instance chunks, 2,111 property chunks, one hierarchy chunk and one end chunk.
- 167 script source containers: 162 ModuleScripts, three LocalScripts and two Scripts, including backup copies and a stock-looking R15 template Animate script.
- 35 Sound, 681 MeshPart, 662 ParticleEmitter and 115 PointLight instances across the full saved scene, not just a runtime effect library.

Of the 167 Source bodies, 150 match separately reviewed Luau or JSON source snapshots after normalizing line endings and outer whitespace. Seventeen unmatched containers reduce to nine distinct bodies: eight fighter definitions, their eight identical pre-R15 backup copies, and the template Animate script. The eight definitions were fully compared to reviewed fluid fighter files; the different lines concern cooldown tuning, added ledge/dash actions, Gojo's projectile configuration and Yuji's counter. The Animate script was read separately; it is an inherited character animation implementation, not a recommended universal custom animation strategy.

The binary preserves assets and original fighter definitions omitted from the continuation's loose export. Its source and hierarchy can explain the implementation relationship. It was **not** loaded or played in Studio. All property chunks were decompressed, but engine geometry payloads and every typed property were not semantically reconstructed or visually rendered. Do not equate these structural counts with visible polish, runtime safety or a complete current-place audit.

Binary decoding was informed by the serializer maintainers' [rbx-dom format specification](https://dom.rojo.space/binary.html) and [compatibility notes](https://dom.rojo.space/compatibility.html). These are community implementation documents, not official Roblox format guarantees. Source-derived game conclusions above come from the local archive.

## Complete scope ledger

| Original file | Role | Inspection |
| --- | --- | --- |
| `v4-adaptation/assets/COMPARISON.txt` | Comparison scope, source/target mapping, asset limits and handoff | Full text/source read |
| `v4-adaptation/assets/differences.json` | Full leaf/property deltas for nine differing templates | Full JSON parsed; records compared |
| `v4-adaptation/assets/donor-manifest.json` | Typed hierarchy/property/attribute/tag donor snapshot | Full JSON parsed; records compared |
| `v4-adaptation/assets/inspect-template.luau` | Stable-path serializer with explicit property allowlist and type encoding | Full text/source read |
| `v4-adaptation/assets/restore-variants.luau` | Target-guarded clone/delta recipe with executable-content checks | Full text/source read |
| `v4-adaptation/assets/target-before-manifest.json` | Equivalent selected-property snapshot of the target baseline | Full JSON parsed; records compared |
| `v4-adaptation/assets/template-mapping.json` | All 55 source-to-destination key mappings | Full JSON parsed; records compared |
| `v4-adaptation/assets/template-summary.json` | Per-template geometry, textures, attributes and emission budgets | Full JSON parsed; records compared |
| `v4-adaptation/assets/variants-verified.json` | Independent typed readback of nine restored variants | Full JSON parsed; records compared |
| `v4-adaptation/donor/VFX.luau` | Older pooled effect player and template playback contract | Full text/source read |
| `v4-adaptation/final-state.json` | Historical final rig/template/compiler/helper inventory | Full JSON parsed; records compared |
| `v4-adaptation/luffy-final.png` | Rendered finisher capture | Image viewed |
| `v4-adaptation/qa-client.luau` | Two-client cue, camera/UI/actor handoff, lifecycle and cancellation probe | Full text/source read |
| `v4-adaptation/qa-final-after-light-pass.json` | Recorded successful final integration after visual changes | Full JSON parsed; records compared |
| `v4-adaptation/qa-final-run.json` | Subsequent successful integration before final light adjustment | Full JSON parsed; records compared |
| `v4-adaptation/qa-first-run.json` | Failed integration with nil callback and missing cue evidence | Full JSON parsed; records compared |
| `v4-adaptation/qa-preview.luau` | Isolated fixed-time cinematic pose/effect preview helper | Full text/source read |
| `v4-adaptation/qa-server.luau` | Server test orchestration and authoritative acceptance assertions | Full text/source read |
| `v4-adaptation/REPORT.txt` | Pass summary, target identity, adaptation decisions and evidence limits | Full text/source read |
| `v4-adaptation/runtime/MoveVfx.luau` | Final declarative presentation overlay for every fighter/action slot | Full literal tables parsed and compared |
| `v4-adaptation/runtime/RestoreNormalVfx.luau` | Normal-action detail restoration recipe; not runtime gameplay rules | Full text/source read |
| `v4-adaptation/runtime/SmashClient.luau` | Final cue routing, elapsed timing, ownership and cancellation integration | Reviewed baseline plus complete changed hunks |
| `v4-adaptation/runtime/UltimateDirector.luau` | Final director with closer and individually timed camera shots | Reviewed baseline plus complete changed hunks |
| `v4-adaptation/runtime/UltimateEffects.luau` | Final contact accents, silhouette refinements and cleanup | Reviewed baseline plus complete changed hunks |
| `v4-adaptation/runtime/UltimateSequence.luau` | Source choreography plus derived filtered arena VFX/SFX timelines | Full text/source read |
| `v4-adaptation/runtime/VerifyVfxHandles.luau` | Isolated seek/intensity/light/stale-handle/pool lifecycle assertions | Full text/source read |
| `v4-adaptation/runtime/VFX.luau` | Final pooled player with seek, immediate destroy and independent light intensity | Reviewed baseline plus complete changed hunks |
| `v4-adaptation/target/SmashClient.luau` | Pre-adaptation client, normalized equal to fluid gameplay source | Full-content equivalence to reviewed fluid source |
| `v4-adaptation/target/UltimateDirector.luau` | Pre-adaptation director, equal to fluid cinematic source | Full-content equivalence to reviewed fluid source |
| `v4-adaptation/target/UltimateEffects.luau` | Pre-adaptation effects, equal to fluid cinematic source | Full-content equivalence to reviewed fluid source |
| `v4-adaptation/target/UltimateProfiles.luau` | Baseline shared cinematic timing and identity profiles | Full text/source read |
| `v4-adaptation/target/VFX.luau` | Pre-adaptation effect player, normalized equal to fluid VFX source | Full-content equivalence to reviewed fluid source |
| `README.md` | Revival project identity, usage, source/export/save boundaries | Full text read |
| `claude-continuation/Anime Bros 100x cooler - R15.rbxl` | Saved earlier place with scene/assets/embedded source | All chunks decompressed; source/hierarchy inspected as described above |

## Reusable instructions derived

Use [build, inspect, refine](../../../skills/rodexbot/references/production/build-inspect-refine.md) for observable production and [reference adaptation](../../../skills/rodexbot/references/production/reference-adaptation.md) for selective preservation. The main [Roblox guide](../../../skills/rodexbot/references/production/game-development.md) applies their principles to other genres. Do not carry over this archive's roster names, plane, timings, fixture settings, place IDs or unchecked API assumptions.

## Plugin edition

This report preserves the dated workspace review. Original project paths identify source artifacts in the author's workspace; those game files and assets are not bundled in Rodexbot. See [the production guide index](../../production-guide.md) for the portable instructions. Historical tests are evidence from the archive, not tests rerun by installing this plugin.

## Later handoff observation during plugin integration

On 2026-10-03 the workspace's fluid-push/HANDOFF.md acquired an evening update attributed by the note to a Claude session. It states that the active Studio place is newer than **every** fluid and v4 runtime mirror and that none of the source mirrors was refreshed. Do not reinstall those exports over the live place. This update describes hotbar placement, fresh-press ledge controls, swept ledge grabs, per-fighter hit families, timeline-based ultimate attack phases and further visual revisions. Its numerical retunes are reported live values, not replacements for the audited code or universal recommendations.

The note reports coordinator live regression checks, numerical kick-pose checks and an unfinished second VFX round. It also states that an independent gameplay code review and playtest critique remained incomplete. This plugin update read that note; it did not inspect the newer live implementation or reproduce those checks. The source hashes and line anchors above identify the **earlier 280-file audit**. The audit manifest records the changed handoff separately so old evidence is not presented as fresh proof.

Transferable decision: before using any source mirror, reconcile live/editor/export identity and the newest handoff. Preserve later authorized work, distinguish reported changes from inspected source, and reopen affected acceptance cases instead of applying old passing results to a new build.
