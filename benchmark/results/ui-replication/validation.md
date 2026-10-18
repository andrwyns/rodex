# UI replication toolkit validation

Generated 2026-10-18T04:32:25+00:00 by `skills/rodexbot-ui/scripts/validate_toolkit.py`. Layout rules for wrapping and scrolling canvases were derived from these same captures, so the layout rows are an in-sample check, not a held-out test.

## Layout (capture -> StyleKit spec -> Lune build -> rectangles)

| Capture | GUI objects | Within 1 px | Max error px |
|---|---:|---:|---:|
| rewards | 77 | 77 | 0.0 |
| trade | 93 | 93 | 0.0 |
| shop | 130 | 130 | 0.0 |

## Paint (render vs screenshot; scored = opaque pixels with no missing image)

| Screenshot | Scored share of UI | Median ΔE | Mean ΔE | Within ΔE 10 | Missing images |
|---|---:|---:|---:|---:|---:|
| shop-other | 0.080 | 2.46 | 8.13 | 0.769 | 7 |
| shop-cores | 0.067 | 1.63 | 6.35 | 0.799 | 6 |
| shop-turrets | 0.067 | 2.06 | 6.61 | 0.799 | 6 |
| rewards | 0.004 | 8.93 | 29.3 | 0.513 | 9 |
| trade | 0.000 | – | – | – | 13 |

## Worked example (examples/item-shop.spec.json)

- 122 nodes; 41 of 41 elements shared with the capture within 1 px (max 0.0 px).
- Against shop-other.jpg: median ΔE 1.47, mean 4.78 over 22908 scored pixels.

## Measurement

- Panel outer stroke: measured 4.0 px, captured 4.49 px.
- Panel left edge: measured 398.2 px, captured 398.2 px.

Fonts used for previews: ComicNeueAngular: Comic Neue Bold (Angular cut unavailable); SourceSansPro: Source Sans 3; FredokaOne: Fredoka variable (Fredoka One's successor).
