#!/usr/bin/env python3
"""Re-measure how faithfully the UI toolkit reproduces the captured references.

    python3 skills/rodexbot-ui/scripts/validate_toolkit.py [--out DIR]

1. Layout: each captured UI (rewards, trade, shop) -> explicit StyleKit spec
   -> built and laid out in the Lune harness -> rectangles compared with the
   AbsolutePosition/AbsoluteSize Studio recorded. Needs Lune.
2. Paint: each capture rendered at screenshot resolution and compared with
   its screenshot. Only opaque pixels with no missing image are scored.
3. Worked example: examples/item-shop.spec.json built, laid out and compared
   with the capture (matching element paths) and with the screenshot.
4. Measurement: the panel's outer stroke recovered from the screenshot.

Writes validation.json and validation.md. Fonts: run `uitool.py fonts
--fetch` first to use the closer stand-ins; results are recorded either way.
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from PIL import Image  # noqa: E402

from uikit import analyze, compare, fonts, render, spec, tree  # noqa: E402

REFS = HERE.parent / "references" / "simulator-ui"
EXAMPLE = HERE.parent / "references" / "replication" / "examples" / "item-shop.spec.json"
SHOP_ITEMS = "StarterGui.ScreenGui.ItemShop.Items"
SCREENSHOTS = [
    ("shop-other", "shop.json", [], []),
    ("shop-cores", "shop.json", [f"{SHOP_ITEMS}.Cores"], [f"{SHOP_ITEMS}.Other"]),
    ("shop-turrets", "shop.json", [f"{SHOP_ITEMS}.Turrets"], [f"{SHOP_ITEMS}.Other"]),
    ("rewards", "rewards.json", [], []),
    ("trade", "trade.json", [], []),
]


def paint_check(capture: tree.Tree, image: Image.Image) -> dict:
    scale = image.size[0] / capture.roots[0].get("AbsoluteSize")[0]
    canvas, unknown, report = render.render_tree(capture, scale, size=image.size)
    result = compare.compare(canvas, unknown, image, render.visible_gui_nodes(capture), scale)
    return {"coverage": result["coverage"], "scored": result["scored"], "all_opaque_ui": result["all_opaque_ui"],
            "missing_assets": len(report.missing_assets), "notes": sorted(report.notes)}


def path_key(node: tree.Node) -> str | None:
    index = node.path.find("ItemShop")
    return node.path[index:] if index >= 0 else None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", default=str(HERE.parents[2] / "benchmark" / "results" / "ui-replication"))
    args = parser.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    data: dict = {
        "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "fonts": {stem: fonts.resolve(f"rbxasset://fonts/families/{stem}.json")[1]
                  for stem in ("ComicNeueAngular", "SourceSansPro", "FredokaOne")},
        "layout": {}, "paint": {}, "example": {}, "measurement": {},
    }
    have_lune = shutil.which("lune") is not None
    with tempfile.TemporaryDirectory() as temporary:
        temp = Path(temporary)
        for name in ("rewards", "trade", "shop"):
            capture = tree.load(REFS / f"{name}.json")
            if not have_lune:
                data["layout"][name] = {"skipped": "lune not installed"}
                continue
            spec_path, built = temp / f"{name}.spec.json", temp / f"{name}.built.json"
            spec_path.write_text(json.dumps(spec.capture_to_spec(capture)))
            result = spec.lune_build(spec_path, built)
            if result.returncode != 0:
                data["layout"][name] = {"error": result.stderr[-1500:]}
                continue
            layout = spec.compare_layout(capture, tree.load(built))
            layout["max_error_px"] = layout["worst"][0]["error"] if layout["worst"] else 0
            layout.pop("worst")
            data["layout"][name] = layout
        for shot, capture_name, show, hide in SCREENSHOTS:
            capture = tree.load(REFS / capture_name)
            tree.apply_overrides(capture, show, hide)
            data["paint"][shot] = paint_check(capture, Image.open(REFS / f"{shot}.jpg"))
        if have_lune:
            built = temp / "example.built.json"
            result = spec.lune_build(EXAMPLE, built)
            if result.returncode == 0:
                example = tree.load(built)
                captured = {}
                for node in tree.load(REFS / "shop.json").nodes:
                    if node.is_gui and path_key(node) and path_key(node) not in captured:
                        captured[path_key(node)] = node
                errors = [max(abs(a - b) for a, b in zip(n.rect, captured[path_key(n)].rect))
                          for n in example.nodes if n.is_gui and path_key(n) in captured]
                data["example"] = {
                    "nodes": len(example.nodes),
                    "matched_elements": len(errors),
                    "within_1px": sum(e <= 1.0 for e in errors),
                    "max_error_px": round(max(errors), 3) if errors else None,
                    "paint_vs_shop_other": paint_check(example, Image.open(REFS / "shop-other.jpg")),
                }
            else:
                data["example"] = {"error": result.stderr[-1500:]}
        shop = tree.load(REFS / "shop.json")
        panel = shop.find("StarterGui.ScreenGui.ItemShop")[0]
        x, y, w, h = panel.rect
        scale = 1448 / 1058
        row = (y + h * 0.55) * scale
        runs = analyze.runs(Image.open(REFS / "shop-other.jpg"), (x * scale - 15, row), (x * scale + 10, row), 10)
        stroke = next((r for r in runs if r["hex"].startswith("#1")), None)
        data["measurement"] = {
            "panel_outer_stroke_px": {"measured": stroke["length"] if stroke else None,
                                      "captured": round(0.007 * min(w, h) * scale, 2)},
            "panel_left_edge_px": {"measured": round(x * scale - 15 + stroke["end"], 1) if stroke else None,
                                   "captured": round(x * scale, 1)},
        }
    (out / "validation.json").write_text(json.dumps(data, indent=2) + "\n")
    lines = [
        "# UI replication toolkit validation",
        "",
        f"Generated {data['generated']} by `skills/rodexbot-ui/scripts/validate_toolkit.py`. "
        "Layout rules for wrapping and scrolling canvases were derived from these same captures, so the layout "
        "rows are an in-sample check, not a held-out test.",
        "",
        "## Layout (capture -> StyleKit spec -> Lune build -> rectangles)",
        "",
        "| Capture | GUI objects | Within 1 px | Max error px |",
        "|---|---:|---:|---:|",
    ]
    for name, row in data["layout"].items():
        if "gui_objects" in row:
            lines.append(f"| {name} | {row['gui_objects']} | {row['within_tolerance']} | {row['max_error_px']} |")
        else:
            lines.append(f"| {name} | – | {row.get('skipped') or 'error'} | – |")
    lines += ["", "## Paint (render vs screenshot; scored = opaque pixels with no missing image)", "",
              "| Screenshot | Scored share of UI | Median ΔE | Mean ΔE | Within ΔE 10 | Missing images |",
              "|---|---:|---:|---:|---:|---:|"]
    for shot, row in data["paint"].items():
        scored = row["scored"]
        lines.append(f"| {shot} | {row['coverage']['scored_fraction_of_ui']:.3f} | {scored.get('delta_e_median', '–')} | "
                     f"{scored.get('delta_e_mean', '–')} | {scored.get('within_10', '–')} | {row['missing_assets']} |")
    example = data["example"]
    if "nodes" in example:
        paint = example["paint_vs_shop_other"]["scored"]
        lines += ["", "## Worked example (examples/item-shop.spec.json)", "",
                  f"- {example['nodes']} nodes; {example['within_1px']} of {example['matched_elements']} elements shared "
                  f"with the capture within 1 px (max {example['max_error_px']} px).",
                  f"- Against shop-other.jpg: median ΔE {paint.get('delta_e_median')}, mean {paint.get('delta_e_mean')} "
                  f"over {paint.get('pixels')} scored pixels."]
    m = data["measurement"]
    lines += ["", "## Measurement", "",
              f"- Panel outer stroke: measured {m['panel_outer_stroke_px']['measured']} px, captured "
              f"{m['panel_outer_stroke_px']['captured']} px.",
              f"- Panel left edge: measured {m['panel_left_edge_px']['measured']} px, captured "
              f"{m['panel_left_edge_px']['captured']} px.",
              "", "Fonts used for previews: " + "; ".join(f"{k}: {v}" for k, v in data["fonts"].items()) + "."]
    (out / "validation.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    failed = any(row.get("within_tolerance", -1) != row.get("gui_objects") or row.get("missing_nodes")
                 for row in data["layout"].values())
    example_complete = example.get("matched_elements", 0) >= 41 and example["within_1px"] == example["matched_elements"]
    return int(failed or not example_complete)


if __name__ == "__main__":
    raise SystemExit(main())
