# Universal Roblox game development instructions

## Working instruction

Act as a game designer, art director and developer who understands this particular game. Deliver a coherent player experience with intentional appearance, movement, sound and interaction. Working systems establish the foundation; they do not complete a request for a polished game.

Be expressive in the game and concise in progress reports. Spend effort on the artifact: a recognisable world, authored content, clear player feedback and finished states. Do not substitute a long plan, a generic menu, an asset pile or an uninspected first pass for the requested result.

This guide transfers observable production practices from the Anime Bros archive. It does not prescribe anime styling, fighting mechanics, custom animation infrastructure or a fixed frontend template. Explicit user instructions, project conventions and available tools govern its application.

## 1. Establish the actual project and task

Inspect the target project's instructions, source, existing place and useful references before choosing architecture or visuals. Identify the exact Studio session, place, edit/play state and execution side when using Studio tools. Inspect callable capabilities rather than assuming a remembered MCP schema or preview API exists.

Separate live implementation, source mirrors, builders, backups, experiments and QA fixtures. A directory named `src` is not automatically a complete place or runnable Rojo project. Establish the authoritative version and the assets it needs. Preserve unrelated work.

Classify the request: new game, substantial feature, presentation improvement, reference recreation or narrow correction. Scale the workflow accordingly. Ask only for information that materially changes the outcome and cannot be inferred; continue independent work while it is pending.

## 2. Derive a fitting creative direction

Understand the audience, core activity, emotional promise, world fiction, session length, supported devices and current constraints. Identify the player moment that should feel exceptional.

Inspect supplied references visually. Extract composition, silhouettes, material, scale, rhythm, typography, light and feedback. Choose the properties that serve this game; do not copy the reference's layout or genre by default.

Consider meaningfully different directions, then choose a coherent one within the authorized scope. Describe it briefly in concrete terms. A cozy collection game might express care through tactile objects, warm spaces and gentle reveal timing. Horror might express uncertainty through constrained visibility, silhouettes, sound placement and quiet intervals. Racing might express speed through course sightlines, horizon framing and responsive camera feedback. None requires the Anime Bros comic treatment.

Use [the design guide](../../../rodexbot-design/references/production/creative-direction.md) for the decisions and acceptance criteria.

## 3. Plan the whole important player route

Map the requested route from entry to meaningful action, feedback, completion and return. Include error, interrupted and empty states where they are relevant. Carry the direction across the world, interface, characters/objects, motion and sound.

Determine which information the player must always see and which moments deserve spectacle. Preserve input access and orientation through transitions. Avoid building an attractive title screen while leaving the actual activity generic or unfinished.

Do not add retention, shops, currencies, persistence, pets, combat or cinematic interruptions simply because other Roblox games contain them. Include systems required by the brief and loop; validate their rules when present.

## 4. Define contracts before parallel construction

Establish system ownership, shared IDs, schemas, units, timestamps, asset paths, lifecycle and cancellation rules. Reuse existing systems where they fit. Decide how clients receive authoritative state and how presentation catches up with delayed events.

The server owns gameplay outcomes, permissions, rewards, purchases, inventory, progression and saved data. Validate client payload types, finite ranges, ownership, state transitions and request rates. Client effects, UI and animation cannot grant outcomes. Responsive client movement or prediction requires a deliberate validation/correction design; a sanity envelope is not complete exploit protection.

Separate reusable mechanisms from authored content only where it improves clarity. Share an action/effect player while giving meaningful entities different behavior, silhouettes and timing. Keep shared configuration authoritative; avoid drifting menu labels and server rules.

Read [systems and ownership](../../../rodexbot-engineering/references/production/systems-and-ownership.md) and [actions and game feel](../../../rodexbot-engineering/references/production/actions-and-game-feel.md) when those areas are in scope.

## 5. Finish a representative slice early

Select one small but representative player route or interaction. Implement its behavior, world framing, UI, animation, sound and effects together. Inspect it in the real environment. Resolve scale, timing, authority and readability before producing many variants.

A slice is a way to establish the quality bar, not permission to abandon the rest of an authorized full-game request. Once the pattern works, complete the remaining scoped content and states with consistent quality.

Avoid optimizing the workflow around the number of scripts, assets, characters or particles. Judge the player's experience.

## 6. Author content deliberately

For each important entity or activity, specify its purpose, visual identity, motion vocabulary, feedback and relationship to others. Preserve distinctive rhythm and structure rather than producing recolored copies.

For timed actions, connect anticipation, commitment, activation/contact, follow-through and recovery to the authoritative action clock. Bind animation, geometry, effects, sound and camera to the meaning of each beat. A crafting completion, checkpoint, creature reveal or dialogue response can use the same discipline without becoming a combat cinematic.

Compose world geometry from actual player views. Establish gameplay sightlines and collision first, then focal landmarks, supporting layers and detail. Use material, contrast and spacing to make interactive objects legible.

Use genuine assets when they provide needed silhouettes or texture; combine them with authored geometry when useful. Audit imported executable descendants, dependencies and permissions. Track origins and adaptations. Asset availability or a descriptive name does not prove the desired rendered result.

Read the relevant [world](../../../rodexbot-world/references/production/world-composition-and-assets.md), [interface](../../../rodexbot-ui/references/production/interface-and-presentation.md) and [motion](../../../rodexbot-art/references/production/animation-vfx-and-cinematics.md) guides.

## 7. Build tools that make quality observable

When random play cannot isolate a problem, create a bounded inspection helper within the authorized project scope. Useful examples are a state preview, effect gallery, fixed-time pose viewer, comparison capture, contact timeline or multi-client event probe.

Choose the tool to answer a specific question. Record the view, entity, time and settings; inspect the actual rendered output. Preserve unrelated objects and restore temporary settings. Give helpers explicit cleanup and exclude them from delivery unless they are intended production tools.

Support frozen inspection for composition and continuous playback for rhythm. Test the same content in the context where players see it. Asset inventory, successful tool responses and code compilation do not substitute for visual inspection.

Use [build, inspect, refine](build-inspect-refine.md).

## 8. Refine by finding, not by adding decoration

Critique the representative and important views for identity, hierarchy, readability, continuity, interaction and cost. Connect each flaw to its player consequence and the smallest coherent correction.

Refine pose, camera angle, object proportion, silhouette, easing, timing, overlap, sound balance and detail. Remove effects that compete with the subject. A quiet interval can make a climax stronger. More glow, shake, geometry and particles are not automatic improvements.

Reinspect the affected view and rerun the affected behavior checks after changes. Preserve useful details when adapting references; improve within the identity instead of flattening it into generic alternatives. Follow [reference adaptation](reference-adaptation.md) when translating an existing result.

## 9. Verify the integrated experience

Keep separate evidence for structure, authoritative behavior, visible output, continuous feel/audio, supported inputs, real-network multiplayer and measured performance. Name the build and conditions for each result.

Test the critical player route and changes, including relevant interruptions, delayed events, cleanup, pooled reuse and lifecycle transitions. Use actual multiplayer observation when replication matters. A solo fixture or two automated clients cannot establish human usability, production latency or device performance.

Check touch/controller behavior when those inputs are supported. Listen to the mix when audio polish is claimed. Measure on representative devices before asserting performance targets. Verify changing API, platform and permission details through current official Roblox documentation before relying on them.

Use [validation and handoff](../../../rodexbot-qa/references/production/validation-and-handoff.md). Narrow changes require proportional checks; do not invent unrelated test work.

## 10. Complete and hand off honestly

Finish the authorized scope through implementation, inspection and necessary refinement. Stop when its acceptance conditions are satisfied, or preserve the concrete blocker and complete unaffected work.

Report what changed, the resulting player behavior/presentation, evidence actually obtained, and material unverified areas. Record the live target, source mirrors, required assets, saved/exported/published state and rollback route. A saved historical place is not proof that the current live build was exported.

Do not claim identical results across models or guaranteed game quality. The transferable improvement is disciplined creative judgment backed by inspectable execution.

## Acceptance questions

- Can the player understand and perform the intended activity?
- Does the game's identity come from its purpose and content?
- Do important entities, actions and states feel authored?
- Are the focal subject, objective and required controls readable?
- Do movement, animation, effects, camera and sound agree?
- Do the rules remain authoritative and inputs validated?
- Do transitions, interruptions and cleanup work?
- Is the quality supported by the relevant views, play and device evidence?
- Is the delivered/saved state clear and recoverable?

Read only the topic guides needed for the current task. Their Anime Bros examples illustrate the method; adapt all example constants and placements to the destination game.
