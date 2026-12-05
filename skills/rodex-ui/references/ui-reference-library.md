# Experience UI patterns

Reviewed 2026-09-29. The [full UI report](../../../docs/research/ui-reference-review.md)
contains inspected source/image links, dates, states, confidence and verification
cases. All eight appeared in an observed Top Playing Now snapshot that day;
chart scope/counts are dated. Historical screenshots do not establish current UI.

| Reference | Supported pattern | Original adaptation |
| --- | --- | --- |
| Adopt Me! developer notes | Identity-aware stacks, favorites and item details | Stack only interchangeable state; detail/equip reachable without hover |
| Pet Simulator 99 inventory capture | Equipped team separated from collection, search/categories | Stable IDs, explicit capacity/pending state, paged or measured virtual grid |
| Blox Fruits gameplay capture | Labeled status/resource bars and grouped hotbar | Group combat decisions; combine labels/numbers with color; adapt touch zones |
| Brookhaven house catalog capture | Contextual catalog with visible unavailable explanation | Show current context and authoritative cooldown/restriction reason |
| Bloxburg placement/catalog captures | Browse and placement modes with confirm/cancel | Retain item/price/preview; adaptive input hints and Back hierarchy |
| Grow a Garden gameplay capture | Stable routine destinations and tool belt | Label core loop actions; keep event notices subordinate |
| Tower of Hell historical capture | Round timer plus spatial progress rail | Separate time/progress; logical stage state and distinct local-player marker |
| Dress to Impress results capture | Ordered result rows while round timer remains visible | Separate round state/result panel; generation-safe results and confirmed rewards |

These observations support pictured states or described releases. They do not
prove game architecture, current mobile variants, UI effectiveness or reusable
asset rights. Use original art, naming and layout; reproduce the interaction
principle, not a protected asset or exact game screen.

## Reference intake

Record experience/publisher, source and direct image/video timestamp, captured
or published date (or honest date precision), access date, known device/version,
visible state, direct observations, confidence, inference and adaptation.
For popularity, also record chart/metric, observation time, region/device/scope
and volatility. A bare category page may not establish inherited filters.

Reject a thumbnail, promotional composite, fan redesign or exploit overlay as
evidence of shipped UI. It may be separately labeled inspiration. Treat source
date inconsistencies and editorial annotations explicitly rather than silently
correcting them. Search-only API descriptions need a matching current source
read before implementation.

## Production status reminders

Use current documented InputAction/InputContext/Binding concepts where they fit.
The Input Action Manager is released. InputActionLabel has a separate, non-publishable Studio beta. Use ordinary labels or images for shipping binding hints and recheck its rollout. [Input Action Manager](https://devforum.roblox.com/t/4965021) · [InputActionLabel](https://devforum.roblox.com/t/4779420)
StyleQuery has a later full-release update; use supported themes/conditions
without a rule changing the size that drives its own condition into oscillation.
See [DevForum UI/status topics](../../../docs/research/devforum-review.md).

## Adaptation check

Explain the player decision → choose an original hierarchy/state/input contract
→ implement with [interface recipes](interface-patterns.md) (simulator layouts:
[HUD recipes](simulator-hud-recipes.md)) → test layout and
actual controls → compare authoritative results and same-device cost. A visual
match alone does not establish navigation, entitlement or performance.
