# Scene Review and Capture Contract

## Review Rubric

| Dimension | View-based question |
| --- | --- |
| Palette | Do dominant, secondary, and accent colors reinforce one intention? |
| Focal hierarchy | Does entry view lead first to the intended objective or landmark? |
| Scale | Do props, openings, and silhouettes fit avatar scale and room purpose? |
| Negative space | Are routes and deliberate pauses legible, rather than arbitrary clutter/emptiness? |
| Readability | Can players distinguish traversable space, hazards, prompts, and exits at supported quality levels? |
| Atmosphere | Do materials, lighting, effects, props, and audio direction express the intended mood consistently? |

Inspect entry view, objective approach, interaction distance, and transition to
adjacent areas. Screenshots support visible appearance at their actual view
and quality setting. Data-model queries support dimensions/settings; they do
not reveal occlusion, contrast, or visual attention by themselves. Audio design
can be reviewed as a specification, but an unheard mix remains unverified.

Keep review queries non-mutating. Existing-view capture may be used when its
tool contract is non-mutating. Camera movement, temporary lights, and staging
belong to separately authorized capture, not read-only review.

## Finding Contract

Each finding records:

- Severity: progression/readability blocker, material usability issue, or polish.
- Room and view ID; screenshot or inspected property evidence.
- Exact instance path(s); intended blueprint/genre outcome.
- Observed mismatch and concrete player consequence.
- Owner: world building, polish, UI, or the relevant gameplay workflow.
- Smallest correction and view/route to recheck after it.

Example: an inspected prop occupies a doorway clearance volume. Link its
actual path and bounds, the opening's expected dimensions, and the affected
route. Assign placement correction to world building. Until the route is
walked, describe a predicted obstruction rather than an observed stuck player.

Return `NEEDS CHANGES`, `CLEAR WITHIN REVIEWED SCOPE`, or `INCOMPLETE` with
coverage and limitations. Missing views or uncertain judgments cannot become
an unrestricted visual pass.

## Showcase Capture

1. Resolve target place/build and requested output directory. Discover the
   actual capture interface. Prefer explicit position/look target/FOV over
   inferred orientation; inspect any existing marker schema.
2. Compose for the requested use: gameplay context, clear landmark, or detail.
   Preserve truthful game appearance; disclose staged lighting or hidden UI.
3. For authorized camera/light changes, snapshot affected settings and restore
   them on success, failure, or cancellation. Read back restored values against
   the snapshot; report any unresolved restoration and affected setting.
   If markers are absent, propose
   views or use supported explicit coordinates; do not fabricate captures.
4. Capture within requested scope. Preserve earlier outputs; use distinct names
   rather than clearing an entire screenshot directory.
5. Inspect actual files or returned images and verify expected count, framing,
   visual distinction, nonempty output, place/build identity, and missing shots.
   Record output paths or image references according to the provider. A unique
   filename alone does not prove a unique image. Keep a short shot manifest.

Publishing images or uploading assets is a separate external action governed
by the user's authorization.
