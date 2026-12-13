# Interface and presentation production

Use this guide for menus, setup screens, HUDs, results, previews, feedback, camera, animation, VFX, and audio that share an experience. Choose the visual language from the actual audience, genre, references, and device constraints. Expressive production may be quiet, cozy, precise, theatrical, or intense. Angled comic panels and neon effects are Anime Bros choices, not a reusable default.

## Inputs and acceptance

Inspect the existing player route, screen hierarchy, input bindings, state owner, assets, camera, supported devices, and project instructions. Read references visually: composition, typography, contrast, material, density, motion, framing, and hierarchy matter more than a genre adjective.

Write a short direction with:

- The player's next decision and information priority.
- The intended mood and recognizable visual properties.
- Primary/supporting/quiet layers; where attention should go.
- Screen states and transitions, input modes, safe areas, and accessibility needs.
- Representative acceptance views/actions and the requested scope.
- Known asset, tool, performance, audio, or device verification constraints.

A source implementation can show an intended identity; actual captures and motion establish what players see. Keep those conclusions separate.

### Compact Anime Bros evidence

The inherited UI defines Bangers display type, Oswald numerals, Gotham body/weight roles, slot colors, brush/halftone/crack/speed textures, and a damage-color progression (Theme:10-97). MainMenu uses deliberately unequal panels with a dominant battle panel, live fighter render, moving selection cursor, contextual ticker, help overlay, and secondary coming-soon labels (MainMenu:12-33, 73-107, 140-184). CharSelect, HUD, Results, and Transition carry the same shape/type/motion grammar.

The portable lesson is to carry a few purposeful decisions across the whole route. The evidence does not make these fonts, textures, palette, panel count, or composition appropriate for another game.

## Ownership and state contract

Keep presentation client-owned and outcomes authoritative. A button sends intent; the screen displays pending, confirmed, denied, or unavailable state according to the project's contract.

Define each screen's responsibilities and lifecycle:

| Interface | Contract to decide |
| --- | --- |
| Entry/menu | Primary route, genuine available destinations, help/settings, focus, return behavior |
| Setup | Stable selection IDs, permitted options, host/guest permissions, readiness, empty/full states |
| HUD | Decision-critical facts, target/entity identity, status, feedback priority, gameplay control exclusion zones |
| Announcement | Trigger owner, layering, lifetime, interruption, coexistence with screen transitions |
| Results/completion | Authoritative result data, outcome interpretation, next action, return deadline |
| Persistent overlay | Input-mode legend/status, occupied screen space, lifecycle and layout reservation |
| Preview | Disclosed mock states, deterministic capture, cleanup/restoration, isolation from live state |

Give screens a consistent small API such as create/show/hide/update/destroy when that fits the existing code. Keep the snapshot/view-model independent from the visual tree. Avoid per-screen copies of permissions or gameplay values.

Anime Bros evidence: UI:60-79 passes a context with guiParent and send; Data:65-203 reads replicated attributes and coalesces change notifications; UI:154-183 maps phase changes to screens; CharSelect:273-281 sends rule intent; Results:87-92 sends host return intent. UI:11 leaves music ownership with the integration client. This explicit single owner avoids competing music transitions.

## Execution sequence

1. **Establish the route and identity.** Draw the important states and choose task-specific hierarchy, type, color roles, shape, image treatment, and motion.
2. **Build the shared primitives needed now.** Reuse existing helpers for text, borders, buttons, portraits, safe canvases, and cleanup. Preserve room for distinct screen composition.
3. **Resolve one representative screen at real size.** Include real or disclosed example content, focus/activation feedback, small-screen behavior, and a primary transition.
4. **Connect read-only data and validated intent.** Implement host/guest, loading/empty/error, denied action, and recovery states required by the actual route.
5. **Carry the direction across the requested screens.** A polished entry alone does not finish the experience.
6. **Author the important feedback sequence.** Align gameplay, animation, UI, effect, audio, and camera roles without transferring authority.
7. **Inspect, diagnose, revise, and re-inspect.** Correct the largest observed mismatch before adding decoration.
8. **Finish with evidence and bounded gaps.** Report what was rendered, exercised, heard, measured, and still unverified.

## Layout, safe areas, and supported inputs

Reserve interaction zones before placing the HUD. Account for device cutouts, core controls, virtual sticks, action clusters, persistent overlays, long names, translated text, and focus navigation.

Use relative layout with deliberate size/text constraints where appropriate. Recompose for a narrow viewport when the original hierarchy no longer fits; a fixed aspect-ratio canvas alone does not prove phone usability. Distinguish touch capability from the user's current input mode. The [quick decisions](../interface-patterns.md#quick-decisions) table maps each choice to the Studio properties that implement it.

Use semantic actions shared across keyboard, mouse, touch, and gamepad. Make focus visible, preserve Back/confirm behavior, and restore a useful selection when changing screens or input modes. Hover is an enhancement; activation and selection must work without it. Release held input when focus or owner is lost, including touches that slide off a button.

### Compact Anime Bros evidence

Kit:436-483 separates full-bleed backdrops from safe content; 419-434 uses an aspect-locked stage. The continuation reserves a bottom strip in Kit:458-463, CoreInput:87-96, and HUD:41-46. Controls:40-64 changes the persistent legend for input type and wraps from eight columns to four at narrower widths. CoreInput:128-143 and 178-192 tracks touches and uses global release events. Kit:496-530 connects activation plus pointer and selection feedback; UI:205-236 manages menu shortcuts and gamepad default selection.

These mechanisms express layout intent. Historical validation.json:47-51 records one landscape emulator inspection, while 58-62 leaves real touch/gamepad unverified. Do not promote that into comprehensive input or portrait coverage.

Use one shared reservation/measurement contract for persistent overlays. Here, Controls writes ReservedHeight, but other modules repeat width thresholds and offsets rather than consuming it. This creates a maintenance seam to address when extending the system.

## Asset integration and authored previews

Prefer intended project assets, fitted to purpose. Inspect provenance, shape, scale, compatibility, framing, and imported executable content. Author or adapt missing material when requested; do not substitute a generic placeholder for a central character, object, or action without reporting the gap.

For item/character previews:

- Reuse the asset identity seen in gameplay.
- Choose full/bust/detail framing deliberately; use pose, light, crop, angle, and negative space to support the decision.
- Limit animated previews to places that need motion.
- Strip unrelated scripts/sounds from cosmetic clones.
- Define cleanup and replacement for model, animation, world/camera, and subscriptions.
- Inspect missing/late assets and placeholder behavior.

Anime Bros evidence: Kit:616-646 clones Assets.Rigs and strips source containers, BillboardGuis, and sounds; 664-698 defines shots; 674-678 makes static portraits cheaper by intention; 700-766 destroys replaced models/players and exposes render methods. These are observed choices, not measured performance results.

Preview:17-68 supplies host/guest/ready/empty, fight, and results mock states; 72-111 constructs edit-time screens with animations and sound disabled. This makes composition inspectable without a full match. Preview mutates shared Kit flags; a portable implementation must restore temporary flags or isolate the preview session. Mock state proves the view shown, not server integration.

## Animation workflow: preserve semantics, author motion

Choose the playback path that fits the project, publication/asset access, rigs, replication, and tooling. Reuse a working animation system unless the requested outcome demands a change. Verify current Roblox playback and permission requirements before choosing a new path.

Create a coverage map based on actual actions: locomotion, idle, jump/fall/land, interaction/cast, reactions, interruption, recovery, celebration/defeat, and key UI preview poses as relevant. Animation count is a coverage observation, not a quality target.

For each important action, review anticipation, release, contact, impact, follow-through, and recovery. Match gameplay windows to the observed movement, with explicit retiming where needed. Use distinct silhouettes, rhythm, direction, and contact shapes; recoloring one routine is insufficient when the design requires different performances.

Record:

- Clip/rig identity, duration, looping, speed, keyed joints, and markers.
- Blend/layer priority and which owner may drive the joints.
- Facing and asymmetric prop rules.
- Hit-stop/cinematic behavior for clip time and transition blends.
- Interruption and completion semantics.
- Live, preview, and static-pose behavior.
- Cleanup and destroyed-rig handling.

### Compact Anime Bros evidence

AnimPlayer:3-49 documents an unpublished-place custom pose player with base/action layers, cross-fades, mirroring, markers, and preview support. It directly drives Motor6D state; it is not an Animator-track implementation. 420-505 selects runtime/edit/WorldModel/FK modes and disables competing animation; 507-564 binds joints/cosmetic attachments; 738-800 advances markers and action completion; 873-914 applies poses; 938-959 tears down.

The baseline export labels 41 clips authored and six Toolbox-derived/adapted. The R15 export relabels every clip authored R15 adaptation. Preserve the original origin alongside adaptation metadata; an adaptation label is not evidence that all source material was originally authored by the adapting agent.

Conversion preserved all 47 durations, loops, and 36 markers in static comparisons. It expands six tracks to fifteen with sampled original poses and procedural elbow/knee/wrist/ankle heuristics (convert-animations:22-79). Critique articulation, reach, silhouette, feet, props, contact, and both directions afterward. Counts and numeric validity cannot establish motion quality.

## Effects, sound, camera, and scene feedback

Name the role of each layer: tell, trajectory, contact, confirmation, warning, reward, or ambience. Author primary shapes first, then add accents, particles, light, surface response, sound, and camera only where they support readability.

Every effect needs trigger, owner, lifetime, cap, cancellation, missing-anchor behavior, and cleanup. Prediction can present an attempted action; confirmed hits/rewards must follow authoritative outcome. Give pooled handles a generation identity so an old caller cannot stop a reused object.

Avoid uniformly dense feedback. Preserve fighters, interactable silhouettes, traversal edges, and decision-critical UI. Selective removal can improve expression more than adding glow.

### Compact Anime Bros evidence

VFX:4-13 defines a template attribute contract; 125-225 prepares layers; 284-324 releases/stops; 466-497 uses one active updater; 624-643 returns generation-safe handles. It has a retained-pool cap of five per key, not a demonstrated cap on all concurrent active effects. SFX:15-18 and 129-212 bounds voices/repeat rate; 223-263 handles music and volume. ArenaAmbience uses scoped tags and bounded mover/flicker/blink lists, with a slower update path for some signals.

polish-effects:7-44 reduces broad particle cores, light, size, emission, and opacity; 47-58 adds a directional lightning stroke. The comment at 30 describes preserving impact shape while avoiding an opaque bloom. Source proves an intended readability correction, not the quality of the final rendered effect.

CoreCamera:25-75 fits all active fighters using viewport aspect, smooths framing, biases action above the HUD, and adds impact shake/zoom. HUD:194-264, 278-317, and 340-400 stages announcement, KO, and cinematic sequences. These are identity-specific mechanisms; another genre may need steady framing and restrained transitions instead.

Measure representative client cost before adding density or claiming optimization. Test rapid repeated actions, effect overlap, particle coverage, sound stacking, respawn, missing anchors, and low-end device behavior. Provide appropriate reduced-motion/intensity and audio controls; source hooks are not proof that a usable settings flow exists.

## Critique loop and completion

Inspect the rendered primary route and secondary states in scope. Evaluate fit, hierarchy, identity, coherence, readability, craft, input usability, completeness, and cost. Observe important motion and hear the mix when available.

For each mismatch, record the view/action, observed problem, player consequence, owning module/asset, smallest correction, and verification needed. Prioritize broken flow, unreadable information, incorrect contact, and obstructed gameplay before preference-level decoration.

Finish when the requested identity and route are coherent across the important states/devices, relevant technical checks are observed, and correctable major mismatches within scope are resolved. Do not infer:

- Smooth motion from static numeric data or still images.
- Touch/gamepad usability from a desktop click route.
- Audio mix quality from asset loading.
- Performance from comments such as cheap or pool constants.
- Complete functionality from decorative coming-soon destinations.
- Release readiness from zero console errors.

Anime Bros source contains clearly labeled coming-soon menu panels (MainMenu:15-32). validation.json:57-62 preserves audio, physical input, movement authority, scope, and soak gaps. A handoff should retain those limits.

## Handoff checklist

Deliver the direction, screen/state map, input and safe-area contract, content/asset identities and provenance, animation/effect timing, owner/lifetime rules, exact paths, representative captures when available, checks actually performed, and material unfinished work. Engineering needs payloads and authoritative triggers; world needs tags/anchors and playfield exclusion zones; QA needs repeatable scenarios and expected outcomes.

See [systems and ownership](../../../rodex-engineering/references/production/systems-and-ownership.md) for authority/migration contracts and [the continuation evidence ledger](../../../../docs/research/anime-bros/CLAUDE_CONTINUATION_REVIEW.md) for exact files. This guide derives from observable archive content and the existing creative/art-direction guidance and Rodex role contracts. It does not reveal private reasoning or claim a fresh live visual/audio/device test.
