# Simulator HUD recipes

Generic recipes re-expressed from 89 trending Roblox videos sampled on 2026-10-24
(four frames per video). Sizes and colours are visual estimates at 1080p from
compressed video, not values read from any game. Use them as starting points,
build with original art, and tune in Studio's Device Simulator. Safe areas,
input and accessibility rules are in [interface recipes](interface-patterns.md).

Labels: (Measured) Studio measurement, (Docs) Creator Docs, (Field note) seen in one project, (Unverified) footage observation or a starting value to tune.

## Rail layout

Most collect, steal and upgrade simulators place elements in the same zones (Unverified):

| Zone | Contents |
| --- | --- |
| Left rail | What the player owns: Pets, Index, Inventory, Rebirth as a 2×N grid, with the currency stack at bottom-left |
| Right rail | What the player could buy or claim: starter pack, boost passes, shop, free gift timer. Paid items sit nearest the top-right corner |
| Top centre | Mode tabs (Base, Shop) or one goal: race timer, `276 / 16,000` progress, area cleared % |
| Bottom centre | Hotbar, or a level bar with an upgrade row under it |
| Bottom corners | Countdowns: next event, day/night, boost expiry |
| Top right | Utility cluster: quests with a `!` badge, settings, a hide-UI toggle |

Build the rails in a core-safe ScreenGui. Use a vertical `UIListLayout` with about 8 px padding or a `UIGridLayout` 2×N, and anchor the bottom bar at `(0.5, 1)`. Make the HUD one module with toggleable, re-themable pieces; studios reuse one template across several games (Unverified).

Sources: [full simulator HUD](https://www.youtube.com/watch?v=upS5Shgugys&t=1084s) (left/right rails and timers), [area quest and right rail](https://www.youtube.com/watch?v=hA5iwvWtB8c&t=1674s), [index and hotbar](https://www.youtube.com/watch?v=TIKPzBBXuHk&t=983s), [template reuse](https://www.youtube.com/watch?v=BCqWtjy7POA&t=591s) (same HUD as the next link), [second game on that template](https://www.youtube.com/watch?v=Leg5qOvIVd0&t=1011s).

## Chunky rail button

- Square button about 90–110 px at 1080p. Size it from viewport height with `UIAspectRatioConstraint` 1 and a `UISizeConstraint` minimum (Unverified).
- `UICorner` about 0.2 scale; two-stop vertical `UIGradient`, lighter on top; `UIStroke` 3 px, near-black at about 40% transparency (Unverified).
- A large rendered icon overflows the tile by about 10% and is not clipped. The label sits on the bottom edge in a rounded display font with a 2 px dark stroke (Unverified).
- A red circle badge at the top-right shows a count or `!`; a small green chip shows progress such as `57%` on Rebirth. Every rail button should show a reason to open it (Unverified).
- Press feedback: scale to 0.92 over 0.08 s and back (Unverified). These are generic starting points; the captured simulator style in [simulator UI](simulator-ui/guide.md) uses `ScaledSize` strokes and a 0.86 / 0.07 s press. Skip the scale when reduced motion is on.

Sources: [right rail buttons with badges](https://www.youtube.com/watch?v=upS5Shgugys&t=1084s), [chop-forest right rail](https://www.youtube.com/watch?v=hA5iwvWtB8c&t=1674s).

## Currency stack

- Rows of icon (about 48 px) and number at bottom-left, or long pills with the icon overlapping the left end (Unverified).
- Each currency keeps one signature colour and icon everywhere: HUD, world signs and shop prices (Unverified).
- Abbreviate large values to at most four significant characters plus a suffix (K, M, B, T, Qa, Qi, Sx) (Unverified). Abbreviation is display only; the server keeps exact integers (see the [economy rules](../../rodex-design/references/monetization/guide.md#economy-balance-rules)).
- Floating `+gain` text above the stack rises and fades to show income. Per-second rates on items make income legible (Unverified).

Sources: [stacked currency and event timers](https://www.youtube.com/watch?v=SCXzX61JIdI&t=320s), [pill currencies and race-to-first bar](https://www.youtube.com/watch?v=L8bfPugtsnE&t=391s).

## Panels

- Window anatomy: coloured title bar with a heavy title, a red square close button overlapping the top-right corner, a dark or cream body, and a footer action row. Open one window at a time over a dimmed or blurred world (Unverified).
- Collection index: a grid of rarity-coloured tiles where unknown items are silhouettes labelled `???`, a completion counter such as `Unlocked: 19/55`, and a Claim All button with its count (Unverified).
- Sell grid: four columns; each tile shows weight, a selection check, income rate and sale value. The footer shows the selected total and a Sell button that activates on selection (Unverified).
- Odds modal for upgrades and rerolls: list every outcome with its percentage and resulting value, one row per tier, plus Cancel and Confirm buttons of equal size. The listed odds must come from the same server table the roll uses (Unverified).
- Cosmetic picker: grid on the left, preview pane with name, stat and price on the right. Locked tiles show a padlock and price; owned tiles a check (Unverified).
- Level bar: full-width bar with `Level N` at left and `current/next` at right, with three or four upgrade buttons under it whose colours escalate with price. A stat line that names each multiplier source (items, pass, rebirth) tells the player how to raise it (Unverified).

Sources: [upgrade odds modal](https://www.youtube.com/watch?v=sbC8filRzNk&t=844s) (odds table beside the creature), [sell panel](https://www.youtube.com/watch?v=8S6tAf-6RXg&t=707s), [level bar and upgrade row](https://www.youtube.com/watch?v=rLW2O-Hdb2E&t=1084s), [aura picker with preview](https://www.youtube.com/watch?v=Cfl5c44GZ4A&t=479s), [traits reroll with full odds list](https://www.youtube.com/watch?v=GX8gaC4Qt8k&t=264s).

## Text and colour conventions

- Simulator text: rounded display face (`FredokaOne`, `LuckiestGuy`) for labels and numbers, with a 2–3 px dark `UIStroke` at 0 transparency. Panels take a 3–4 px stroke darker than their fill, not pure black (Unverified). Gotham families now map to Montserrat (Docs), so use Montserrat or BuilderSans heavy weights for window titles (see [UI facts](replication/roblox-ui-facts.md)).
- Button colours, lighter stop on top: confirm green `#3BD14A→#1F9E2E`, cancel red `#FF4B4B→#C21F1F`, info blue `#3FA9FF→#1C6FD9`, premium gold `#FFD54A→#E89B00` (Unverified). Pair every colour with a label or icon.
- Rarity ladder: Common grey, Uncommon green, Rare blue, Epic purple, Legendary gold, Mythic red or pink, Secret rainbow or animated gradient. The top tiers also get the largest text on reveal cards (Unverified).
- Horror and story games use small thin text on translucent dark panels and leave the screen mostly empty (Unverified).

Sources: [hatch reveal card with rarity text](https://www.youtube.com/watch?v=UJEQbFuE8FQ&t=445s), [index silhouettes on rarity tiles](https://www.youtube.com/watch?v=TIKPzBBXuHk&t=983s).

## HUD weight by genre

HUD density in the sample ran story horror < job sim < competitive < simulator, in about 50 of 60 inspected videos (Unverified).

| Family | Look | Typical HUD |
| --- | --- | --- |
| Simulator | Saturated gradient tiles, thick outlines, giant numbers | Both rails, currency stack, goal bar, several timers |
| Competitive or arcade | Flat dark panels, team colours, thin sans text | Score bar with round timer, loadout, few offers |
| Job or shift sim | Quiet, instructions in the world | Quest line, one mood or pay meter, small hotbar |
| Soft social or roleplay | Pastel or grey rounded pills, icon-first | Collapsible icon rail, clock, toasts |
| Story horror | Near-empty, thin type | One objective line, dialogue box, key hints |

Give the single number the session revolves around (collapse chance, height, round score) the top-centre slot with a colour ramp. Horror and job games put rules on in-world signs instead of the HUD (Unverified).

Sources: [clean horror HUD](https://www.youtube.com/watch?v=WbkqRaooRzs&t=196s), [competitive FPS HUD](https://www.youtube.com/watch?v=t2ERTQWbh0k&t=1150s), [job-sim calm meter and quest line](https://www.youtube.com/watch?v=LT51fjGowb4&t=918s), [risk gauge at top centre](https://www.youtube.com/watch?v=kgVUg9NYue8&t=391s), [utility roleplay rail](https://www.youtube.com/watch?v=KwrtSUCyTf4&t=429s).

## Offers and input

- Observed: Robux price chips sit on ordinary rail and upgrade buttons rather than in a separate store, and a free option often sits beside the paid ones on the same row (Unverified). Keep the free route equally visible, show real prices, and avoid invented discounts or countdowns that do not reflect a real end time.
- PC key letters printed on buttons (Q, E, F) need touch equivalents. Bottom-right round ability buttons of about 110–130 px with a key chip in the corner serve both (Unverified).
- A hide-UI toggle in the utility cluster helps players and video creators capture clean footage (Unverified).

Sources: [paid automation row and height tracker](https://www.youtube.com/watch?v=kael-OrEoeM&t=597s), [party-game ability buttons](https://www.youtube.com/watch?v=MqGqN-ZJpro&t=325s), `memory_workspace/wiki/roblox/11-ui-and-ux/research/2026-10-24-trending-video-ui-teardown/README.md` and its batch 2–4 folders.
