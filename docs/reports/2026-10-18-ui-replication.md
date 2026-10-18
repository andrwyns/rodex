# Rodexbot 2.4.0: reference-UI replication

Date: 2026-10-18. Branch: `claude/upbeat-knuth-fqxzd1`.

## Request and blocker

The request had two parts. First, examine the UI images in the user's
`C:\Users\Computer\Desktop\RobloxStudioGames\UI Reference` folder in detail.
Second, extend the plugin so any agent can replicate such UI from scratch:
natively in Roblox, or with uploaded image pieces when the user has an API
key.

**The folder was not accessible.** This session ran in a cloud container, and
no session on the user's computer was connected. Those images were not
analysed, and nothing in this change describes them. All the tooling was
built and validated on the five screenshots and three Studio captures already
in the repository (`skills/rodexbot-ui/references/simulator-ui`). To apply it
to the folder:

- commit the images to the repository; or
- run a session on that machine (`claude remote-control` or the desktop app)

and follow `skills/rodexbot-ui/references/replication/workflow.md`.

## Research

| Source | Access | Used for |
|---|---|---|
| Roblox Creator Docs, from the `Roblox/creator-docs` source at commit `70a0110` | Read directly | UIStroke, UIGradient, UICorner, UIShadow, CanvasGroup, 9-slice, image limits, fonts, Open Cloud Assets API, Studio MCP tools. 15 claims registered; 43/43 recorded quotes present today |
| DevForum (about 110 threads) | **Search snippets only.** devforum.roblox.com was blocked by the network proxy and unreachable through the fetch tool | Community workflow: mock up first, write a style guide, rebuild natively, use images only for art. Also scaling debates, shine and hover patterns, alpha bleeding, moderation pitfalls. Labelled [community] and treated as unverified |

## What was built

| Part | Location |
|---|---|
| Workflow, measurement sheet, cookbook (exact captured values), StyleKit reference, image-piece rules, sourced facts, validation limits | `skills/rodexbot-ui/references/replication/` |
| StyleKit builder and serializer; generated property types | `roblox/src/shared/StyleKit.luau`, `StyleKitTypes.luau`, `scripts/gen_stylekit_types.luau` |
| Offline spec builder | `roblox/tests/stylekit_build.luau` |
| `uitool.py`: measure, render, compare, tokens, pieces, atlas, upload | `skills/rodexbot-ui/scripts/` |
| Layout model extensions: list alignment, Wraps, scrolling canvases, ties | `roblox/tests/harness/Layout.luau` |
| Worked example (idiomatic spec of the shop) | `references/replication/examples/item-shop.spec.json` |
| Tests | `roblox/tests/unit/StyleKit.spec.luau` (13 specs, 6 mutants), `tests/test_uikit.py` (17 tests) |

## Results

From `benchmark/results/ui-replication/validation.md`:

- **Layout.** Capture → spec → Lune build reproduced all 300 GUI rectangles
  of the three captures within 1 px (max error 0.0). This is **in-sample**:
  wrapping, scrolling-canvas and tie rules were added to the harness to fix
  mismatches these captures exposed. Before the fixes, trade matched 59 of 93.
- **Paint.** Median delta E 1.6–2.5 on the three shop screenshots, over 7–8%
  of UI pixels. The rest are textures, icons or translucent areas, which
  cannot be scored without the original images or the scene behind.
- **Worked example.** All 41 shared elements matched within 1 px. The median
  delta E against the screenshot is 1.47.
- **Measurement.** The panel's outer stroke measured 4.0 px against 4.49 px
  captured, and the panel edge landed at exactly the captured position.

Defects found by these checks during the work:

1. The renderer hid text strokes when TextTransparency was 1. The official
   docs say stroke opacity is independent of it, and the shop's hollow
   white-outline title depends on that.
2. The `pattern` and `shine` recipes dropped AnchorPoint.
3. Price text `"$15000"` was parsed as a token reference. Token syntax is now
   `$group.name`, with a `$$` escape.
4. A test still treated 2026-10-11 as today's date.

## Commands run

```text
python3 -m unittest discover -s tests                 65 tests OK
python3 scripts/qa.py all --strict                    fmt, lint, types (both solvers), test (67 specs), build, mutation (27/27)
lune run scripts/gen_stylekit_types --check           current
python3 skills/rodexbot-ui/scripts/validate_toolkit.py  exit 0 (results above)
python3 benchmark/harness/run_benchmark.py validate   12/12 tasks unchanged after the Layout changes
python3 scripts/check_claims.py check | scan | sources  45 ok | 51 (ceiling unchanged) | 43/43 quotes
python3 scripts/validate_plugin.py                    OK
```

## Not done

- No Studio render or `screen_capture` comparison; no Studio session was
  connected.
- No real Open Cloud upload. No API key was used, `apis.roblox.com` is
  unreachable from here, and the uploader defaults to a dry run.
- Previews use substitute fonts, so text weight differs from Studio.
- Whether an Open Cloud Decal asset id loads directly in `ImageLabel.Image` is
  undocumented in the sources read. The guide says to verify it in Studio.
- No agent has yet been measured replicating a new reference with these
  tools. The benchmark has no UI-replication task.
