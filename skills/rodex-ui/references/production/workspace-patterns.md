# Editable previews and generated UI

Read this when a Studio-editable preview, runtime builder and portable UI
package already coexist or the user requests a generator. For new screens, follow [Studio authoring](../ui/guide.md#author-a-screen-in-studio). Identify the source of lasting edits before changing the
visible tree.

## Content ownership

Record which layer owns each property: installed native shell, catalog/data,
generated card/detail section, responsive layout or controller state. Make
lasting changes in that owner. A runtime layout may overwrite a dragged
position; rebuilt cards may overwrite edited text. Synchronize previews after
changing their construction/data source.

An edit preview can show one category while runtime supports several. State
that coverage explicitly. When module construction is cached, use the project's
supported fresh preview instance or restarted session to inspect source edits;
do not mistake stale cached output for a failed implementation.

## Verify both entry paths

Inspect the installed preview and, when portability is requested, a source-only
bootstrap without prebuilt visual children. Confirm required modules/assets,
startup ownership and duplicate-install behavior. Keep builders idempotent or
reconcile owned objects; do not clear unrelated UI.

Exercise open → details → Back → close → launcher reopen, including rapid
close/open and modal focus restoration. Check the final item and its action at
the bottom of a narrow/short scrolling viewport, not only the first row.
Restore preview, device and test settings afterward.

The shop examples distinguish unavailable sample products from implemented
commerce. Keep the target game's authoritative adapter as a separate integration
gate; a completed visual package cannot demonstrate fulfillment.

## Evidence basis

These patterns are extracted from the workspace READMEs for
`projects/cartoon-shop-ui/` and its nested `reference-shop/`, whose records
separate installed previews, generated source, portable packages and runtime
checks. The former reports blocked simulated gamepad Back; both preserve
physical-input and real-commerce gaps. These are historical examples, not
current tests or a required glossy/comic shop style.
