# Systems and ownership for Roblox production

Use this guide when designing, extending, integrating, or migrating a Roblox game. Adapt system names, simulation model, input methods, scale, and quality targets to the genre, audience, existing architecture, and tool access. The Anime Bros case provides evidence for a method; its fighter count, stage coordinates, move names, durations, and resource limits are not universal defaults.

## Inputs and decisions before implementation

Inspect the relevant project, local instructions, bootstrap, configuration, existing remotes, content schemas, world hierarchy, asset sources, and available checks. Determine what is already owned and working before creating a replacement.

Produce a compact ownership map:

| Concern | Decide and record |
| --- | --- |
| Gameplay outcomes | Authoritative state owner; permitted transitions; who applies damage, rewards, progression, inventory, purchases, and results |
| Simulation | Who simulates each entity; what clients predict; how acceptance, denial, correction, and reconciliation work |
| Replication | Which facts replicate as attributes, snapshots, events, or other existing mechanisms; stable identifiers and units |
| Presentation | Who owns input, UI, animation, effects, audio, and camera; which events predict an action and which confirm an outcome |
| Content | Authoritative definition schema; shared read-only tuning; cosmetic metadata; fallback policy |
| World | Exact paths/classes/tags, typed attributes, coordinates, collision assumptions, and readiness requirements |
| Lifecycle | Startup, replacement, respawn, leave, match end, cancellation, teardown, and stale asynchronous work |
| Persistence | Load success versus load failure, save eligibility, session ownership, migration/rollback, receipt durability when relevant |

Do not introduce persistence merely because a game might eventually need it. The reviewed continuation implements match state and presentation; it does not establish a durable economy or save system.

## Placement and dependency contract

Preserve the project's established framework and naming. Container choice follows execution and trust requirements, not habit.

| Responsibility | Typical placement to verify in the actual project |
| --- | --- |
| Server bootstrap, gameplay mutation, remote validation | ServerScriptService |
| Server-only templates and backups | ServerStorage; confirm which objects are scripts versus requireable modules |
| Shared safe definitions, utilities, asset templates, remotes | ReplicatedStorage |
| Client input, screen controllers, presentation playback | StarterPlayer/StarterPlayerScripts and client modules |
| Player-facing GUI instances | Author ScreenGuis in StarterGui in Studio Edit. Bind controllers to the live copy in PlayerGui. |
| Placed world objects, collision, active entities | Workspace |

Expose small interfaces with an explicit caller and owner. Shared modules can contain simulation helpers and tuning, but access from both sides does not make a client calculation authoritative. Never place secrets or trusted economic logic in replicated modules.

Avoid dependencies that obscure ownership. Inspect cycles and initialization order. Where callbacks bridge modules, document when the callback is installed and what state must exist first. A resilient optional presentation module is useful; a swallowed gameplay failure is dangerous. Guard cosmetic faults without disguising missing required systems.

### Compact Anime Bros evidence

The continuation retains a server Main, Fighters, Combat, Match, and Bots split. Fighters owns records, stock state, spawning, and KO; Combat validates requests and runs hitbox/projectile timelines; Match owns lobby/ready/rules/results; Bots uses the same move validator. Shared Motor moves a body and Shared Roster normalizes move definitions. SmashClient integrates input, predicted local action, views, camera, and optional presentation modules.

Evidence: Main:8-14 and 93-100; Fighters:12-17 and 180-240; Combat:177-232 and 235-295; Match:26-30 and 136-186; Bots:37-44; Motor:1-3; SmashClient:24-71. Exact files are linked in the [continuation evidence ledger](../../../../docs/research/anime-bros/CLAUDE_CONTINUATION_REVIEW.md).

This is an observed architecture, not a recommendation to adopt its exact module names or all of its coupling.

## Execution sequence

1. **Define the authority boundary.** Name each state mutation and its server owner. Choose the simulation model consciously: server simulation, client prediction with reconciliation, or another established project model.
2. **Write the interface before parallel or dependent work.** Record entity IDs, payload fields/types, units, timing conventions, facing/coordinate conventions, phase/state names, errors, and cancellation behavior. Include the objects the code expects from the world and asset owners.
3. **Extend one representative route.** Implement a small complete path through request, validation, state mutation, replication, feedback, and cleanup. Use the current architecture before adding frameworks or generic machinery.
4. **Integrate the seams.** Check sender and receiver schemas, naming, phase transitions, content lookups, world paths, and authoritative values. Use the shared source of truth wherever possible.
5. **Exercise rejection and replacement.** Check malformed/non-finite values, permissions, wrong phase, cooldown, replay, spam, leave/respawn, late responses, and interrupted action.
6. **Expand to requested scope.** Preserve variation in content and presentation without duplicating authoritative machinery.
7. **Verify and hand off.** Separate source inspection, syntax/structure checks, live behavior, multiplayer, device input, visual/audio quality, performance, and release evidence.

## Remote request contract

Every request should describe player intent, not trusted outcomes. The server chooses prices, rewards, targets or damage eligibility, inventory mutation, match results, and saved values.

For each request, validate:

- Payload shape, type, bounded length, finite numbers, ranges, enumerated IDs, and required fields.
- Player identity, ownership, permission, phase, entity lifetime, current state, cooldown, proximity/range, and permitted transition.
- Request rate and repeat/replay policy.
- Result delivery and client recovery when rejected or delayed.

Rate limits and sequence numbers solve different problems. A rate limiter controls workload; a sequence/replay policy distinguishes request generations. Neither proves a claimed target, entitlement, collision, or physical trajectory.

For prediction, attach enough identity to replies so an old denial cannot cancel a newer action. Clear pending state when the owner is replaced, teleported, respawned, or interrupted. Decide whether successful requests need explicit acknowledgement or whether the existing replication contract provides confirmation.

### Compact Anime Bros evidence

Main:19-65 applies a per-player token bucket, monotonic bounded integer sequence checks for gameplay requests, enumerated cosmetic forwarding, and move/guard/dodge payload checks. SmashClient:87-95 stores pending request identity; 611-645 ignores mismatched denial sequences and undoes current predictions. Combat:235-295 validates state, grounded grace, charge association, cooldown, meter, and recovery usage before changing server state.

These are useful protections within this design. The archive does not establish a complete adversarial security pass. Cosmetic messages still come from clients and are cosmetic only. Server-granted movement allowances must not be described as enforced motion.

## Time, interruption, and generation ownership

Any delayed task needs an owner and cancellation condition. Prefer the project's existing token, generation, handle, or serial convention.

Write down what happens when:

- A new match replaces the previous one.
- An action is interrupted or a character disappears.
- Hit-stop or a cinematic pauses action, pose blends, projectiles, and timers.
- A delayed effect fires after its action has been replaced.
- A pooled object is reused while an old handle still exists.
- A screen is hidden or destroyed while a tween/callback is pending.

Keep authoritative and visible timelines coherent. Animation markers may drive cosmetic cues; they must not grant gameplay outcomes. Decide whether a pause suspends cooldowns, invulnerability, charge, match clocks, effect time, or only selected timelines. Verify every selected clock rather than assuming a single freeze flag pauses the whole game.

### Compact Anime Bros evidence

Match uses matchId to cancel obsolete countdown/results tasks (99-115, 136-185). Combat moveSerial invalidates interrupted attack work (177-232); client view.moveSerial guards delayed VFX/SFX (239-273). VFX generation numbers protect pooled handles (566-643). The continuation freezes AnimPlayer clip time and cross-fade time together (738-800), and pauses non-owner pose/projectile presentation in SmashClient:690-737.

The sources do not demonstrate a universal pause: Combat:336-389 adjusts selected timers and projectiles, while Match:update still decrements the fight clock. Define the intended behavior rather than copying the case's choices.

## Content and world handoffs

Give each content owner a schema, not a vague request to make something attractive. Specify required fields, optional fields, units, conventions, fallback behavior, and missing-data diagnostics.

Keep a distinction between:

- **Gameplay definitions:** timings, legality, state changes, interaction windows, motion rules, and authoritative outcomes.
- **Presentation definitions:** animation, effect/sound keys, offsets, colors, camera response, and screen copy.
- **World contracts:** stable entity/object identifiers, collision surfaces, tags, anchors, spawn markers, and attributes.

Content normalization helps integration, but defaults should not make a missing signature feature appear complete. Record fallback use and replace important placeholders before artistic acceptance.

Anime Bros evidence: Shared Roster:57-125 fills missing move fields and fallback moves; Fighters:93-99 checks placed spawn markers; Motor:67 and 81-99 consumes SoftPlatform tags and collision groups; Combat:40-55 derives a stage collision rectangle. Bots:14-15 also hardcodes stage geometry, showing why world contracts should replace duplicated geometry assumptions in a portable project.

## Migration workflow

Use a migration only when the requested change needs it. Preserve behavior and recognizable successful work.

1. Inventory every affected rig, data source, runtime consumer, preview, fallback, and serialized/exported copy.
2. Save a versioned rollback source before mutation; record exact target identity and selected mode. Check that the backup itself is complete and usable.
3. Specify preservation invariants: IDs, durations, markers, appearance, attachment ownership, collider behavior, move semantics, and required references.
4. Convert a representative entity and action; inspect before bulk conversion.
5. Adapt all dependent consumers together: playback joint maps, mirroring, trails/auras, fallback rigs, UI renders, spatial offsets, collision/hurtbox assumptions, and documentation.
6. Compare old/new data and run targeted checks for the invariants. Inspect deformations, silhouettes, contact timing, accessories, both directions, and actual player framing.
7. Confirm rollback and export completeness. Keep historical validation and new validation separately dated.

Anime Bros conversion scripts explicitly guard the target place and use BeforeR15_20261002. convert-rigs:30-95 preserves head/clothing and rebinds cosmetic welds; 97-113 asserts 15 joints and replaces named templates. convert-animations:22-28 samples original key times plus a regular grid; 35-74 retargets and adds articulated heuristics; 76-82 preserves durations/markers in output.

Those scripts are archived implementation evidence, not safe general utilities to run blindly. They replace objects and source. The rig converter uses spatial/name heuristics; repeated polish execution compounds particle changes and appends lightning parts. Review idempotency and rollback before reuse.

## Critique and completion criteria

Complete the requested engineering slice when its owners and interfaces are explicit, intended state transitions work, rejected requests recover, replacements do not leak stale work, and the relevant verification has actually been observed.

For a handoff, include:

- Exact changed and dependent paths, schema/remote/world contracts, authoritative owner, and required initialization.
- Which behavior is implemented versus observed, exact checks/run context, representative cases, and failures.
- Existing limitations, missing assets, simulated setups, performance/device coverage, and rollback procedure.
- The smallest next check needed to close each material gap.

Do not call client-owned physics server-authoritative because damage is server-owned. In Anime Bros, Fighters:130-138 grants player network ownership, Motor:1-3 declares split simulation, and MovementGuard:1-2 explicitly limits its claim. validation.json:57-62 preserves movement/knockback, physical input, audio, and soak-test limitations.

## Pitfalls demonstrated by the archive

| Pitfall | Production correction |
| --- | --- |
| UI options duplicate server configuration | Derive allowed choices from the authoritative contract; test rejected choices visibly |
| Local return countdown duplicates server duration | Replicate a deadline or use one shared definition, including late join/transition timing |
| Partial patch export mistaken for the whole project | Inventory all consumers and place assets; compare snapshot coverage with current source |
| A fallback hides missing content | Report fallback use; require intended content for the acceptance route |
| Rig migration changes names while stale assumptions remain | Review comments, geometry, attachments, trails, hurtboxes, and preview behavior together |
| Cosmetic fault guards silently hide repeated breakage | Keep useful diagnostics and targeted visual/audio checks |
| Historical report treated as fresh proof | Label dates and contexts; rerun only when execution is authorized and needed |

Observed examples: Theme.TimeOptions:99 differs from Config.RULES.times:60; Results:14 uses 12 seconds while Config.RESULTS_TIME:55 uses 14; current CoreInput differs from before-scripts but is omitted from updated-scripts; Config:25 and Motor:12 still describe R6 after the R15 migration.

## Basis and limits

Derived from the complete assigned continuation text archive, root AGENTS.md, CODEX_CREATIVE_DIRECTION.md, CODEX_ART_DIRECTION.md, ANIME_BROS_LESSONS.md, and the Rodex engineering/UI/art role contracts. Guidance above is a production recommendation derived from observable source behavior, not access to private reasoning. Current Roblox APIs, capabilities, permissions, and limits must be checked against official documentation before a new implementation relies on them.

See [the evidence and per-file ledger](../../../../docs/research/anime-bros/CLAUDE_CONTINUATION_REVIEW.md) for scope, snapshot equality, historical claims, attribution limits, and exact paths. This documentation review did not execute the archived scripts or run the game.
