# Roblox UI research for rodexbot

Research date: 2026-09-29 (America/Los_Angeles). Official chart observation: approximately 18:49 PDT / 2026-09-30 01:49 UTC. All web/API sources below retrieved 2026-09-29 PDT unless otherwise stated.

## Result and evidence limits

Eight varied experience references support useful, reusable interaction patterns: pet inventory, action status HUD, roleplay catalog, contextual building tools, routine farming actions, obby progress, and round results. Screenshots for seven experiences were visually inspected in Safari; Bloxburg has two inspected views. Adopt Me behavior uses official developer descriptions. Screenshots are historical captures, not claims about the current live UI. No game was joined, no Studio project was changed, and no assets or source code were extracted.

Current popularity and UI layout are separate evidence. A dated Roblox chart establishes that an experience appears on that chart at that moment. It does not prove the pictured UI remains current, explain retention, or establish that copying the layout will improve engagement. Reproduce an interaction with original assets and independently designed layout.

Confidence labels:

- **Observed, high:** visible layout in an inspected screenshot. High confidence about the pictured state; current implementation, interaction, and device behavior remain unverified.
- **Developer-described, high:** official experience developer describes behavior. Supports that release's behavior; does not establish exact coordinates or code.
- **Official current API:** official Roblox documentation retrieved or searched on the research date. Some full-page fetches were unavailable; relevant official indexed descriptions still supplied member names/behavior. Recheck before shipping when availability, metadata, or behavior matters.
- **Inference/original recipe:** proposed implementation below. No claim that an experience uses this code or architecture.

## Current popularity check

[Roblox Top Playing Now](https://www.roblox.com/charts/top-playing-now) was inspected through Safari accessibility state. These eight examples were all present in the loaded list. Displayed player counts changed between the Charts landing page and category page; values below belong to the latter snapshot. Do not freeze them into evergreen skill guidance.

| Experience | Displayed playing count |
| --- | ---: |
| Brookhaven RP | 281.2K |
| Blox Fruits | 167.5K |
| Adopt Me! | 114.5K |
| Dress To Impress | 51.6K |
| Pet Simulator 99! | 44.4K |
| Welcome to Bloxburg | 19.5K |
| Grow a Garden | 15.2K |
| Tower of Hell | 10.3K |

The [Charts landing page](https://www.roblox.com/charts?device=computer&country=us) displayed Computer / United States filters; Welcome to Bloxburg appeared in its Top Trending row. Clicking Top Playing Now navigated to the bare category URL, which exposed no filter controls. The category counts are recorded as displayed; whether that destination retained region/device filtering was not established. No global numeric ranking is asserted.

Historical corroboration is useful only with its date. [Roblox Replay, published 2025-12-16](https://about.roblox.com/newsroom/2025/12/roblox-replay-decoded-search-style), names Brookhaven and Grow a Garden as the first two overall searches for its 2025 study, and describes Dress to Impress among tablet search preferences. Its search methodology covers January 1–November 9, 2025 and a 1% random sample. [Roblox's infrastructure article, June 2025](https://about.roblox.com/en-au/newsroom/2025/06/roblox-infrastructure-supporting-record-breaking-games), describes Dress to Impress and Grow a Garden as popular experiences. Neither supports a September 2026 rank or UI effectiveness claim.

## Eight experience references

### 1. Adopt Me! — stacked inventory and contextual details

**Sources/date:** official [Better Backpack, 2021-04-20](https://www.playadopt.me/news/better-backpack); official [Furniture Storage notes, 2025-06-20](https://www.playadopt.me/news/furniture-storage-feature-notes). Developer-described, high; exact layout not independently inspected.

**Evidence:** Better Backpack describes stacking only identical items; pets require matching age/progress and neon/fly/ride properties. Favorites remain separate. A tap/click opens item information; press-and-hold provides quick equip. The developer links stacking to reducing clutter and improving older/mobile device performance. Furniture notes describe category organization, search, and a lock mode for repeated placements.

**Original adaptation:** compact duplicate stacks while preserving identity-sensitive state; show details on tap or controller focus instead of requiring hover. Make quick equip an optional shortcut with an obvious standard action. Keep frequent/favorite items easy to retrieve.

**Verify:** two visually identical pets with different progression never merge incorrectly; favorite/unfavorite works without losing selection; details and equip are reachable by touch and gamepad; stacked quantities stay accurate after server confirmation.

### 2. Pet Simulator 99! — team separated from collection, bounded pages

**Sources/date:** [inventory screenshot article](https://thenerdstash.com/pet-simulator-99-value-list/) and [inspected image](https://image.thenerdstash.com/2023/12/Pet-Simulator-99-Pets-Inventory.jpg), image path 2023-12. Official [Update 5 / Heaven Update](https://www.biggames.io/post/pet-simulator-99-update-5) and [launch announcement, 2023-11-19](https://www.biggames.io/post/pet-simulator-99-announcement). Observed, high; developer-described behavior, high, chronology caveat below.

**Evidence:** capture shows a wide inventory panel, top search/close, left category rail, team capacity “5/5,” equipped pets above a divider, collected grid below, quantity badges, and right scroll bar. Update 5 describes saved teams and device-dependent inventory pages intended to reduce lag. Its displayed January 20, 2023 date conflicts with the documented December 2023 launch; release year was not silently corrected.

**Original adaptation:** separate current loadout from the full collection; select by stable item ID; use pages or measured virtualization for 1,000 entries. This is an implementation proposal, not a finding of their source code.

**Verify:** item 1,000 remains reachable; search/sort preserve a meaningful selection; equip pending/denied states do not falsely update team capacity; recycled cells cannot apply an old image to a new item.

### 3. Blox Fruits — status grouping and hotbar

**Sources/date:** [Flower Quest guide](https://www.gamegrinds.com/flower-quest-in-blox-fruits/) and [inspected gameplay image](https://cdn.gamegrinds.com/wp-content/uploads/2024/06/blue-flower-blox-fruits-2-1024x576.jpg?strip=all), image path 2024-06. Observed, high for pictured desktop-like state; live/mobile version unverified.

**Evidence:** lower-left region groups Menu, currency, level/XP, labeled health and energy bars with current/max numbers. A small numbered hotbar sits near bottom center; world view dominates. Health and energy differ in color and text labels.

**Original adaptation:** group status by player decision: survivability/resource, progression, then inventory navigation. Use number/label plus fill and optional color. Collapse secondary information on narrow screens; place abilities outside touch movement/jump zones.

**Verify:** low health remains legible over bright/dark scenery; text survives large-text preference; touch buttons remain reachable; gamepad focus enters menus without disrupting combat actions. Do not assume the desktop placement works on a phone.

### 4. Brookhaven RP — contextual house catalog with an unavailable reason

**Sources/date:** [Summer House guide](https://www.sportskeeda.com/roblox-news/how-get-new-summer-house-brookhaven-rp) and [inspected image](https://staticg.sportskeeda.com/editor/2025/05/04601-17483259737380-1920.jpg), image path 2025-05. Observed, high; exact restrictions and red-border meaning not independently tested.

**Evidence:** a two-column house card catalog opens beside a persistent right-side icon rail. The pictured house selection state has a prominent close button and an explicit 10-minute wait explanation. A separate house/style status label remains visible; world view remains available.

**Original adaptation:** pair catalog with current selection/context. Explain disabled actions in readable text near the relevant control. Use familiar category icon plus a text label in the original design; do not require players to infer locked/premium meaning from border color.

**Verify:** cooldown state and remaining time come from authority; long translated unavailable reasons reflow; no click passes through to world interaction; close restores valid focus.

### 5. Welcome to Bloxburg — catalog plus contextual placement mode

**Sources/date:** [build guide](https://thenerdstash.com/how-to-build-a-house-in-welcome-to-bloxburg-roblox/), inspected [placement view](https://image.thenerdstash.com/2024/06/How-To-Build-in-Welcome-to-Bloxburg-Roblox-1.jpg) and [roof catalog](https://image.thenerdstash.com/2024/06/How-To-Build-in-Welcome-to-Bloxburg-Roblox-3.jpg), image paths 2024-06; capture displays version 0.12.7d. Observed, high.

**Evidence:** lower-left Build/Decorate/Inventory tabs; bottom catalog shows roof previews and prices, search, and a detail preview. Placement view shows contextual Generate/Buy hints and Cancel/Automatic Placement controls while preserving the construction view. Tool icons occupy the right side.

**Original adaptation:** make browsing and placement explicit modes. Retain item, price, valid/invalid preview, and cancel path during placement; swap input hints with active input type. Offer an original touch placement toolbar rather than mouse-only instructions.

**Verify:** Back cancels placement before leaving the whole build screen; failed/denied purchase preserves a useful preview; repeated placement does not duplicate listeners; translation and phone keyboard do not hide cancel/confirm.

### 6. Grow a Garden — three routine destinations and a compact tool belt

**Sources/date:** [Feed Sam guide](https://www.sportskeeda.com/roblox-news/how-feed-sam-grow-garden) and [inspected image](https://staticg.sportskeeda.com/editor/2025/09/078b8-17571619854668-1920.jpg?w=1200), image path 2025-09; capture displays v1848. Observed, high.

**Evidence:** top-center Seeds/Garden/Sell actions; currency lower left; numbered, labeled tool/item slots along bottom. Shop/update notice on the left. The inspected state shows the seed shop world location, not its purchase modal.

**Original adaptation:** keep a small set of loop destinations stable; separate travel/navigation from contextual purchases. Give each routine action a readable label and position, not color alone. Keep event notices subordinate to gameplay decisions.

**Verify:** destination action works with touch and gamepad; HUD avoids core/touch controls; long labels fit; unrelated event notice cannot obscure primary actions. No inference about shop stock, purchase code, or current UI from this capture.

### 7. Tower of Hell — round timer and spatial progress rail

**Sources/date:** [gameplay post](https://www.randomgeekchild.com/tower-of-hell/) and [inspected image](https://www.randomgeekchild.com/wp-content/uploads/2021/04/Screenshot-151.png), image path 2021-04. Observed, high; old capture explicitly retained as a historical pattern example.

**Evidence:** large timer at top center with multiplier indicator; narrow right-side segmented height rail with player markers; lower regions contain shop/currency and level/unspent-points information. Gameplay occupies the center.

**Original adaptation:** show round time and player progress in different visual channels. Compute progress from the game's logical stage/checkpoint contract; clamp it and add a stage/percentage label in the original UI. Use distinct player/local-player shapes when crowded.

**Verify:** zero time and stage completion match server state; rail markers do not cover touch jump; reset/respawn updates progress; color-blind/grayscale review still distinguishes stage and player state.

### 8. Dress to Impress — timed results separated from round status

**Sources/date:** [ranking guide](https://esports.gg/news/gaming/how-to-rank-up-in-dress-to-impress-dti/) and [inspected image](https://media.esports.gg/uploads/2024/10/How-to-increase-rank-in-Dress-to-Impress-1024x576.jpg), image path 2024-10. Observed, high for visible panel; interaction unverified.

**Evidence:** central results panel with ordered rows, placement symbols, names and reward/count icons; large close control below. Intermission time remains at top center. The publisher added red arrows over the capture; those arrows are editorial annotation and excluded from layout evidence.

**Original adaptation:** separate round state from results. Present placement plus earned results, retain next-round timing, and give a clear dismiss/back path. Distinguish earned, pending and acknowledged rewards in original code.

**Verify:** late result arrival cannot replace a new round's panel; names/translated headings fit; close and timer remain visible with scrolling/large text; server-confirmed rewards match displayed values.

## Original, reproducible implementation recipes

These recipes combine observed interaction ideas with official APIs. They are original design guidance, not reverse-engineered implementation.

### A. ScreenGui HUD: safe content, full-bleed decoration

Use an interactive ScreenGui with **ScreenInsets = CoreUISafeInsets**. Put backgrounds in a separate non-interactive layer when full bleed is needed. **DeviceSafeInsets** protects cutouts but does not reserve core topbar controls; **TopbarSafeInsets** is the available topbar region, not a general full-screen content rectangle. **None** is appropriate only for non-interactive decoration in this recipe. [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets), [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui).

Anchor status, routine destinations and secondary navigation to separate regions. Reserve custom margins for touch movement/jump; screen insets do not solve every gameplay-control collision. Use a narrow layout breakpoint based on measured usable width, not device-name guesses. Put secondary controls into a panel before shrinking all text. Re-evaluate after viewport, orientation, input or text-size changes.

For a modal above the game's HUD, use greater **DisplayOrder**, an intentional backdrop, and an input/focus policy. Display order alone does not prevent gameplay activation. Avoid a global IgnoreGuiInset shortcut. [On-screen containers](https://create.roblox.com/docs/ui/on-screen-containers).

### B. 1,000-item inventory: normal/page branch first, virtual branch when measured

Model data as authoritative items keyed by stable IDs. Keep filtered/sorted ID array, selected ID, filter/search, scroll anchor, and request state outside GuiObjects. Sort deterministically with stable-ID tie breakers. Selection has an obvious detail/action area on touch and gamepad; hover is optional.

**Normal or paged branch:** ScrollingFrame + UIGridLayout; compute cell width from available width after margins/scroll bar, choose a minimum readable/touchable size, and derive column count. Use AutomaticCanvasSize for materialized contents and deterministic LayoutOrder. A page may be more reliable than virtualization for complex controller flows. [UIGridLayout](https://create.roblox.com/docs/reference/engine/classes/UIGridLayout), [grid layouts](https://create.roblox.com/docs/ui/grid-table-layouts).

**Virtual branch:** use fixed cell dimensions and manual positions on the full logical canvas, or deliberate spacer rows. Do not let UIGridLayout over only pooled cells collapse them to row zero. Use explicit CanvasSize rather than AutomaticCanvasSize from the pool. Original formulas:

    cols = max(1, floor((usableWidth + gapX) / (cellWidth + gapX)))
    rows = ceil(filteredCount / cols)
    canvasHeight = padTop + rows * (cellHeight + gapY) - gapY + padBottom
    firstRow = max(0, floor((scrollY - padTop) / rowStride) - overscan)
    lastRow = min(rows - 1, floor((scrollY + viewportHeight - padTop) / rowStride) + overscan)
    row = floor((logicalIndex - 1) / cols)
    col = (logicalIndex - 1) % cols
    cellPosition = (padLeft + col * colStride, padTop + row * rowStride)

Handle zero rows separately so canvas height never becomes negative. Pool visible rows plus small overscan; when binding, clear old connections and use item-ID plus generation guards for asynchronous images/results. These formulas are original and require testing with padding, scale and scroll-bar configuration. [ScrollingFrame](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame), [scrolling frames](https://create.roblox.com/docs/ui/scrolling-frames).

**Gamepad transition order:** choose next logical item ID → compute its row → update scroll to expose it → materialize/rebind that cell → assign SelectedObject → expose details. If filtering removes the item, choose a nearby valid visible fallback. Do not retain focus just because a pooled instance survived; it may now represent another item. Keep a paging fallback. [GuiService.SelectedObject](https://create.roblox.com/docs/reference/engine/classes/GuiService/SelectedObject), [GuiObject selection members](https://create.roblox.com/docs/reference/engine/classes/GuiObject).

### C. Shops and modals: stack, focus and authority

One modal manager owns stack entries, opener, current selection, close/dirty rules and pending action. On open, focus a useful permitted control. Constrain directional selection with SelectionGroup and SelectionBehavior Stop; include all modal actions inside the group. Back/touch close unwinds the highest permitted modal and restores a visible valid opener or fallback. Coordinate gameplay input contexts; block only intended gameplay actions and release on close/respawn. **GuiButton.Modal** affects mouse-lock behavior; it is not a complete focus or input manager. [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d), [Roblox selection announcement, 2022-05-13](https://devforum.roblox.com/t/new-gamepad-ui-selection-apis/1791278), [GuiButton.Modal](https://create.roblox.com/docs/reference/engine/classes/GuiButton/Modal).

Separate browsing, detail/quantity, confirmation and result states. Keep total price/currency/quantity and unavailable reason visible. Model **idle → pending → confirmed / denied / outcome-unknown**. Timeout is an unknown outcome: reconcile the authoritative result before retrying or showing failure. Use existing project request IDs and idempotency contracts; reopening or recycling a screen cannot make a stale reply its own success. Do not grant items from local feedback or prompt closure; documented server fulfillment owns grants. Route fulfillment/security specifics to engineering/monetization guidance.

### D. Touch, mouse and controller: one action, adaptive presentation

Use GuiButton.Activated for standard button activation; expose details and feedback without requiring mouse hover. Use UserInputService.PreferredInput and its property-change signal for prompt/presentation changes on mixed-input devices; TouchEnabled indicates capability, not the active mode. Preserve state and focus when a player connects a controller or resumes touch. Search must handle the on-screen keyboard, dismiss path and remaining usable area. [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton/Activated), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [gamepad guidance](https://create.roblox.com/docs/input/gamepad).

### E. Localization and accessibility: reflow before shrinking

Use localization keys and whole dynamic messages with parameters rather than concatenating translated fragments. GetTranslatorForPlayerAsync may fail; provide a source-language fallback and retranslate scripted content on Translator.LocaleId changes. Localize display names while retaining IDs for state/network contracts. [Localize with scripting](https://create.roblox.com/docs/production/localization/localize-with-scripting).

Use labels/icons/shapes alongside color, clear focus, readable disabled reasons and visual equivalents for important sounds. Test PreferredTextSize, PreferredTransparency and ReducedMotionEnabled. TextScaled bypasses preferred text scaling; text constraints can cap growth. Prefer wrapping and AutomaticSize/reflow for important text. Multiply baseline background transparency by preference; choose reduced motion deliberately and respond to setting changes. [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility).

Original test fixtures: translated/pseudo-expanded labels, narrow viewport, largest text, grayscale, fully opaque preference and reduced motion. Ensure labels remain readable without hiding primary actions; long modal content scrolls with close/back reachable. [Adaptive design](https://create.roblox.com/docs/production/publishing/adaptive-design), [size modifiers](https://create.roblox.com/docs/ui/size-modifiers).

### F. Feedback, lifecycle and cost: update only changed presentation

Define loading, empty, no-search-results, error, denied, pending and confirmed states independently. Skeleton/placeholders must not look like owned items. Keep repeatable actions cancelable and preserve a useful retry/reconciliation route. Cancel prior tweens and use screen-generation checks on callbacks; tear down connections when screens/cells are removed. Respect reduced motion before creating positional effects. [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService), [UI animation](https://create.roblox.com/docs/ui/animation).

For large grids, measure same-device open latency, frame spikes, memory, created instances, active connections, image loading and scroll responsiveness. Compare ordinary, paged and pooled variants using the same data. Update changed entries rather than reconstructing all 1,000 on every equip or filter keystroke. Bound concurrent image work; avoid animating every entry each frame. MicroProfiler's Prepare/Pass2d, Perform/Scene/UI and TweenService scopes help locate UI cost. CanvasGroup has a memory tradeoff, so it is not a universal optimization. [MicroProfiler tag reference](https://create.roblox.com/docs/performance-optimization/microprofiler/tag-table). No universal FPS, item-count or instance budget is asserted.

## Baseline and new-role retrieval checks

Baseline source was the installed 1.3.0 package at /Users/andrewnguyen/.codex/plugins/cache/personal/roblox-dev-toolkit/1.3.0/skills/roblox-ui/SKILL.md, inspected before relying on renamed files. It provides safe insets, constraints, input coverage and state boundaries at lines 16–31, then useful interruptible motion/input advice at 35–39 and general device verification at 88–90. These are sound foundations; missing specific recipes are guidance gaps, not claims that an agent lacks general knowledge.

| Retrieval case | Baseline gap | New role application check |
| --- | --- | --- |
| Pet inventory with 1,000 entries on phone/gamepad | No stable-ID view model, bounded data/view recipe, focus-after-materialization order, or delayed image guard. | PASS in design guidance: rodexbot-ui workflow 29–34 and interface-patterns 20–45 cover IDs, pooling/pages, preservation, recycled-cell focus and async guards. The fresh reread confirms explicit logical cell positions and full CanvasSize at 32–36. |
| Modal conflicts with topbar/touch and localization | Generic inset/constraint advice; no modal stack/focus restoration, custom touch reservation, reflow strategy or concrete preferences. | PASS: interface-patterns 6–18, 47–59, 71–90 cover boundaries, touch zones, stack/back and text. Fresh reread confirms GuiButton.Modal at 58–59 and corrected accessibility URL at 78. |
| “Popular/front-page UI” based only on mockup thumbnail | Current-fact verification exists in router, but no explicit UI evidence/ranking contract in focused UI skill. | PASS: rodexbot-ui 20–23 rejects mockup/thumbnail as live UI evidence and makes charts dated; output 51–53 separates observed reference from uncertainty. |

**Pending authority check:** PASS in design guidance. interface-patterns 63–69 correlates replies with item/screen generation and requires server validation/fulfillment. Fresh reread confirms that timeout leaves outcome unknown and requires authoritative reconciliation before retrying a mutation.

**Routing:** baseline router explicitly sends HUD/mobile/controller work to UI, with polish/performance support, and separates interface motion from world animation. No trigger ambiguity for these three cases. Under consolidation, UI owns hierarchy/state/input/presentation; research supplies provenance/current API evidence; engineering owns authority/grants; QA measures failures/cost. Do not make the research role the primary implementer just because an external screenshot was supplied.

These checks are read-only application checks of documentation, not Studio runtime tests or a fresh-agent skill benchmark. Reported API/link/virtual-canvas corrections were applied by the parent and verified through a fresh read. All three requested documentation retrieval cases pass; package-wide validation remains the parent's responsibility.

## Suggested reusable knowledge references

Keep a compact role and load only relevant references:

| Reference | Retrieve when | Required contents |
| --- | --- | --- |
| interface-patterns.md | HUD, inventory, catalog, modal | Recipes A–F; normal/paged versus manual virtual branch; identity, focus and pending authority contract. |
| ui-reference-library.md | “Like this game,” current popular examples | Eight dated cards; source/image URL; evidence type; visible state; uncertainty; original adaptation; no copied assets/code. Store chart snapshots separately from evergreen observations. |
| adaptive-ui-checks.md | Phone/gamepad, safe areas, localization, accessibility | ScreenInsets choices, touch/custom reserved zones, keyboard reflow, mixed input, preference behavior, device test matrix. |
| presentation-state.md | Polish, tween, loading/reward feedback | Finite states, interruption/generation cleanup, confirmed versus pending results, reduced-motion alternatives. It may be a section of interface-patterns until reuse justifies a separate file. |

A screenshot-reference intake should record: experience identity, publisher, source URL, screenshot/video timestamp or image URL, capture/publication date, access date, device/state/version if known, direct observations, confidence, inference explicitly marked, and original design decision. A popularity record additionally needs chart/metric, time, region/device/scope and volatility. Reject thumbnails, promotional composites, exploit overlays, fan redesigns, and game clones as live layout evidence unless clearly labeled for another purpose.

Rejected example: [“New Mobile UI for Blox Fruits”](https://www.reddit.com/r/bloxfruits/comments/1grlnv9) is presented as a designer concept. It can inspire an original mockup; it cannot establish the shipped Blox Fruits mobile layout or a popularity effect.

## Implementation verification guidance

| Dimension | Reproducible cases and evidence |
| --- | --- |
| Layout | Narrow portrait and landscape phone, tablet, desktop; core topbar open/changed, cutout, touch movement/jump, on-screen keyboard, largest text, translated labels. Capture hierarchy and visible state. |
| Input | Mouse, touch, gamepad; every action reachable; no hover-only details; Back from nested modal; destroyed opener; controller-to-touch switch mid-screen. Execute input, not screenshot-only checks. |
| Inventory | 0, 1, 1,000 items; many duplicates with different state; first/last item; filter/sort while focused; delete/equip selected item; async image after recycling; count and focus after reopen. |
| Authority | Delayed/denied equip or purchase; duplicate activation; reply after close/reopen; disconnect after request; outcome-unknown reconciliation. Compare displayed result with authoritative state. |
| Lifecycle | Respawn, UI replaced, cancelled tween callback, rapid open/close, no accumulated cell/screen connections. |
| Cost | Same device/data before/after; open and filter latency, scroll frame spikes, memory and image/instance work. Report measurements and coverage; no claim of hardware performance from Studio layout alone. |

## Source inventory and provenance

The body contains more than 12 substantive sources, all linked to the specific observation or API recipe. No remote images were downloaded or stored in this report directory. Direct image URLs remain linked to their publishers; only human-written observations and original implementation recipes are saved.

- **Official current charts:** Roblox Charts and Top Playing Now; browser-observed on 2026-09-29 around 18:49 PDT. Current list facts are high confidence for that snapshot; filtering/count semantics not inferred.
- **Official historical popularity:** Roblox Replay (2025-12-16), infrastructure article (June 2025). Strong for stated period; not current rank.
- **Official developer UI behavior:** Adopt Me Better Backpack (2021-04-20), furniture storage (2025-06-20), BIG Games Update 5 (date conflict recorded) and PS99 launch (2023-11-19). Developer identity/domain verified; relevant descriptions read through search results where full fetch failed.
- **Inspected screenshot publishers:** The Nerd Stash (PS99 December 2023; Bloxburg June 2024), GameGrinds (Blox Fruits June 2024), Sportskeeda (Brookhaven May 2025; Grow a Garden September 2025), Random Geek Child (Tower of Hell April 2021), esports.gg (Dress to Impress October 2024). Date precision is image URL month, not an independently proven capture timestamp; edition/device often unknown. Screenshots were visually inspected through Safari, not inferred from promotional thumbnails.
- **Primary implementation sources:** official Creator Hub ScreenInsets, ScreenGui, on-screen containers, UIGridLayout, grid layouts, ScrollingFrame, scrolling frames, GuiService, GuiObject, GuiBase2d, GuiButton, UserInputService, gamepad, scripted localization, accessibility, adaptive design, size modifiers, TweenService, UI animation and MicroProfiler tag reference. Retrieved/indexed descriptions accessed on research date; verify API metadata again in target environment before implementation.
- **Official historical navigation supplement:** Roblox developer announcement by AykeriZero, 2022-05-13. Current GuiBase2d/GuiObject docs confirm member presence; runtime selection behavior still needs actual input tests.

No claim here establishes exact game code, asset licensing for reuse, runtime usability of proposed recipes, cross-device equivalence of historical screenshots, or causal links between UI and chart performance.
