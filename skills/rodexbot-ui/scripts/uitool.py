#!/usr/bin/env python3
"""Rodexbot UI replication toolkit: measure a reference, build, preview, compare.

Requires Python 3.10+, Pillow and numpy. `build`/`preview` also need Lune
(see scripts/install_luau_tools.sh); `upload` needs an Open Cloud API key.

Measure a reference image (pixel coordinates of that image):
    uitool.py grid ref.png --out grid.png [--logical 1058x789]
    uitool.py zoom ref.png X Y W H --out zoom.png [--factor 8]
    uitool.py sample ref.png X,Y [X,Y ...] [--radius 1]
    uitool.py palette ref.png [--rect X,Y,W,H] [--k 8]
    uitool.py runs ref.png X0,Y0 X1,Y1 [--threshold 12] [--px-per-logical S]
    uitool.py gradient ref.png X0,Y0 X1,Y1 [--tolerance 4] [--max 6]
    uitool.py region ref.png X,Y [--tolerance 10]
    uitool.py udim X,Y,W,H --parent X,Y,W,H [--anchor 0.5,0.5] [--px-per-logical S]

Specs and captures (capture = instance tree JSON with absolute rects):
    uitool.py tokens capture.json [--root PATH] [--out tokens.json]
    uitool.py spec-from-capture capture.json --out spec.json [--root PATH]
    uitool.py build spec.json --out capture.json [--viewport 1058x789] [--inset 0]
    uitool.py render capture.json --out preview.png [--match ref.png | --scale S] [--assets DIR]
    uitool.py compare capture.json ref.png --out sheet.png [--json metrics.json] [--assets DIR]
    uitool.py preview spec.json --out preview.png [--reference ref.png] [--viewport WxH]
    uitool.py diff studio.png ref.png --out sheet.png [--rect-a X,Y,W,H] [--rect-b X,Y,W,H]

Image pieces (original art for textures and decorations):
    uitool.py pieces pieces.json --out DIR
    uitool.py atlas a.png b.png ... --out atlas.png --json atlas.json
    uitool.py upload DIR/manifest.json [--user-id ID | --group-id ID] [--yes]
    uitool.py fonts [--fetch]

Exit codes: 0 ok, 1 a check or comparison threshold failed, 2 usage or setup error.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image  # noqa: E402

from uikit import analyze, atlas, compare, fonts, paint, pieces, render, spec, tree  # noqa: E402
from uikit import assets as cloud  # noqa: E402


def point(text: str) -> tuple[float, float]:
    x, y = text.split(",")
    return float(x), float(y)


def rect(text: str) -> tuple[int, int, int, int]:
    values = [int(round(float(v))) for v in text.split(",")]
    if len(values) != 4:
        raise argparse.ArgumentTypeError("expected X,Y,W,H")
    return tuple(values)  # type: ignore[return-value]


def size(text: str) -> tuple[int, int]:
    w, h = text.lower().split("x")
    return int(w), int(h)


def emit(data, out: str | None = None) -> None:
    text = json.dumps(data, indent=2)
    if out:
        Path(out).write_text(text + "\n")
        print(f"wrote {out}")
    else:
        print(text)


def strip_maps(result: dict) -> dict:
    return {k: v for k, v in result.items() if not k.startswith("_")}


def load_tree(path: str, show=(), hide=()) -> tree.Tree:
    loaded = tree.load(path)
    tree.apply_overrides(loaded, show, hide)
    return loaded


def render_capture(args, loaded: tree.Tree, reference: Image.Image | None = None):
    roots = [r for r in loaded.roots if r.cls in tree.LAYER_COLLECTORS]
    logical = roots[0].get("AbsoluteSize") if roots else None
    if logical is None:
        raise SystemExit("capture root has no AbsoluteSize; build it with `uitool.py build` or StyleKit.serialize")
    if reference is not None:
        out_size = reference.size
        scale = reference.size[0] / logical[0]
    else:
        scale = args.scale
        out_size = (round(logical[0] * scale), round(logical[1] * scale))
    store = render.AssetStore(args.assets)
    canvas, unknown, report = render.render_tree(loaded, scale=scale, assets=store, size=out_size,
                                                 placeholders=not getattr(args, "no_placeholders", False))
    return canvas, unknown, report, scale


def cmd_grid(args):
    image = Image.open(args.image)
    analyze.grid_overlay(image, args.divisions, size(args.logical) if args.logical else None).save(args.out)
    print(f"wrote {args.out}  (labels: scale|image px{'|logical px' if args.logical else ''})")


def cmd_zoom(args):
    analyze.zoom(Image.open(args.image), (args.x, args.y, args.w, args.h), args.factor).save(args.out)
    print(f"wrote {args.out}")


def cmd_sample(args):
    emit(analyze.sample(Image.open(args.image), [point(p) for p in args.points], args.radius))


def cmd_palette(args):
    emit(analyze.palette(Image.open(args.image), args.rect, args.k))


def cmd_runs(args):
    result = analyze.runs(Image.open(args.image), point(args.start), point(args.end), args.threshold)
    if args.px_per_logical:
        for row in result:
            row["logical"] = round(row["length"] / args.px_per_logical, 2)
            if args.owner_min_side:
                row["scaled_thickness"] = round(row["length"] / args.owner_min_side, 4)
    emit(result)


def cmd_gradient(args):
    emit({"keypoints": analyze.fit_gradient(Image.open(args.image), point(args.start), point(args.end), args.tolerance, args.max)})


def cmd_region(args):
    emit(analyze.region(Image.open(args.image), point(args.seed), args.tolerance))


def cmd_udim(args):
    anchor = point(args.anchor) if args.anchor else (0.0, 0.0)
    emit(analyze.to_udim2(args.rect, args.parent, anchor, args.px_per_logical))


def cmd_tokens(args):
    loaded = tree.load(args.capture)
    root = loaded.find(args.root)[0] if args.root else None
    emit(spec.extract_tokens(loaded, root), args.out)


def cmd_spec_from_capture(args):
    loaded = tree.load(args.capture)
    root = loaded.find(args.root)[0] if args.root else None
    emit(spec.capture_to_spec(loaded, root), args.out)


def cmd_build(args):
    result = spec.lune_build(Path(args.spec), Path(args.out), size(args.viewport), args.inset)
    sys.stdout.write(result.stdout)
    sys.stderr.write(result.stderr)
    return result.returncode


def cmd_render(args):
    loaded = load_tree(args.capture, args.show, args.hide)
    reference = Image.open(args.match) if args.match else None
    canvas, _unknown, report, _scale = render_capture(args, loaded, reference)
    backdrop = None if args.backdrop == "none" else paint.hex_color(args.backdrop)
    paint.to_image(canvas, backdrop).save(args.out)
    print(f"wrote {args.out}")
    emit(report.as_dict(), args.report)


def cmd_compare(args):
    loaded = load_tree(args.capture, args.show, args.hide)
    reference = Image.open(args.reference)
    canvas, unknown, report, scale = render_capture(args, loaded, reference)
    result = compare.compare(canvas, unknown, reference, render.visible_gui_nodes(loaded), scale)
    compare.diff_sheet(canvas, reference, result).save(args.out)
    print(f"wrote {args.out}")
    data = strip_maps(result)
    data["render"] = report.as_dict()
    emit(data, args.json)
    if args.max_delta_e is not None and data["scored"].get("delta_e_mean", 1e9) > args.max_delta_e:
        print(f"FAIL: mean delta E {data['scored'].get('delta_e_mean')} > {args.max_delta_e}")
        return 1
    return 0


def cmd_preview(args):
    with tempfile.TemporaryDirectory() as temporary:
        capture_path = Path(args.capture_out) if args.capture_out else Path(temporary) / "capture.json"
        result = spec.lune_build(Path(args.spec), capture_path, size(args.viewport), args.inset)
        sys.stdout.write(result.stdout)
        if result.returncode != 0:
            sys.stderr.write(result.stderr)
            return 2
        common = dict(capture=str(capture_path), assets=args.assets, show=args.show, hide=args.hide,
                      scale=args.scale, no_placeholders=args.no_placeholders)
        if args.reference:
            return cmd_compare(argparse.Namespace(**common, reference=args.reference, out=args.out, json=args.json,
                                                  max_delta_e=None))
        return cmd_render(argparse.Namespace(**common, out=args.out, match=None, backdrop=args.backdrop, report=None))


def cmd_diff(args):
    a, b = Image.open(args.a), Image.open(args.b)
    if args.rect_a:
        x, y, w, h = args.rect_a
        a = a.crop((x, y, x + w, y + h))
    if args.rect_b:
        x, y, w, h = args.rect_b
        b = b.crop((x, y, x + w, y + h))
    result = compare.compare_images(a, b)
    left = result["_maps"]["left"]
    canvas = paint.new_canvas(left.shape[1], left.shape[0])
    canvas[..., :3] = left
    canvas[..., 3] = 1
    compare.diff_sheet(canvas, b, result).save(args.out)
    print(f"wrote {args.out}")
    emit(strip_maps(result), args.json)


def cmd_pieces(args):
    manifest = pieces.build(json.loads(Path(args.spec).read_text()), Path(args.out))
    emit(manifest)


def cmd_atlas(args):
    emit(atlas.write([Path(p) for p in args.files], Path(args.out), Path(args.json), args.max_size, args.padding))


def cmd_upload(args):
    target = Path(args.target)
    if target.suffix == ".json":
        manifest = json.loads(target.read_text())
        files = [target.parent / piece["file"] for piece in manifest["pieces"].values() if not piece.get("assetId")]
    else:
        files = [target]
    env_user, env_group = cloud.env_creator()
    try:
        creator = cloud.creator_from(args.user_id or env_user, args.group_id or env_group)
    except cloud.UploadError as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    if not args.yes:
        emit({"dry_run": True, "note": "nothing was sent; re-run with --yes to upload (images go to Roblox moderation)",
              "requests": cloud.plan(files, creator)})
        return 0
    key = os.environ.get("ROBLOX_API_KEY", "")
    if not key:
        print("error: ROBLOX_API_KEY is not set (needs the assets API with Read and Write)", file=sys.stderr)
        return 2
    uploader = cloud.AssetUploader(key, creator)
    results = []
    for path in files:
        result = uploader.upload(path)
        results.append(result)
        print(json.dumps(result))
    if target.suffix == ".json":
        emit({"tokens": cloud.update_manifest(target, results)})
    return 0


def cmd_fonts(args):
    if args.fetch:
        print("\n".join(fonts.fetch()))
    for stem in fonts.FAMILIES:
        path, note = fonts.resolve(f"rbxasset://fonts/families/{stem}.json")
        print(f"{stem:18s} {note}  [{path or 'PIL default'}]")


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("grid"); p.add_argument("image"); p.add_argument("--out", required=True)
    p.add_argument("--divisions", type=int, default=20); p.add_argument("--logical"); p.set_defaults(func=cmd_grid)
    p = sub.add_parser("zoom"); p.add_argument("image")
    for name in ("x", "y", "w", "h"):
        p.add_argument(name, type=int)
    p.add_argument("--out", required=True); p.add_argument("--factor", type=int, default=8); p.set_defaults(func=cmd_zoom)
    p = sub.add_parser("sample"); p.add_argument("image"); p.add_argument("points", nargs="+")
    p.add_argument("--radius", type=int, default=1); p.set_defaults(func=cmd_sample)
    p = sub.add_parser("palette"); p.add_argument("image"); p.add_argument("--rect", type=rect)
    p.add_argument("--k", type=int, default=8); p.set_defaults(func=cmd_palette)
    p = sub.add_parser("runs"); p.add_argument("image"); p.add_argument("start"); p.add_argument("end")
    p.add_argument("--threshold", type=float, default=12.0); p.add_argument("--px-per-logical", type=float)
    p.add_argument("--owner-min-side", type=float, help="owner's smaller side in image px, for ScaledSize thickness")
    p.set_defaults(func=cmd_runs)
    p = sub.add_parser("gradient"); p.add_argument("image"); p.add_argument("start"); p.add_argument("end")
    p.add_argument("--tolerance", type=float, default=4.0); p.add_argument("--max", type=int, default=6)
    p.set_defaults(func=cmd_gradient)
    p = sub.add_parser("region"); p.add_argument("image"); p.add_argument("seed")
    p.add_argument("--tolerance", type=float, default=10.0); p.set_defaults(func=cmd_region)
    p = sub.add_parser("udim"); p.add_argument("rect", type=rect); p.add_argument("--parent", type=rect, required=True)
    p.add_argument("--anchor"); p.add_argument("--px-per-logical", type=float); p.set_defaults(func=cmd_udim)

    p = sub.add_parser("tokens"); p.add_argument("capture"); p.add_argument("--root"); p.add_argument("--out")
    p.set_defaults(func=cmd_tokens)
    p = sub.add_parser("spec-from-capture"); p.add_argument("capture"); p.add_argument("--root")
    p.add_argument("--out", required=True); p.set_defaults(func=cmd_spec_from_capture)
    p = sub.add_parser("build"); p.add_argument("spec"); p.add_argument("--out", required=True)
    p.add_argument("--viewport", default="1058x789"); p.add_argument("--inset", type=int, default=0)
    p.set_defaults(func=cmd_build)

    def capture_options(p):
        p.add_argument("--assets", action="append", default=[], help="dir of <assetid>.png files or a JSON map")
        p.add_argument("--show", action="append", default=[], help="node path or id to force visible")
        p.add_argument("--hide", action="append", default=[], help="node path or id to force hidden")
        p.add_argument("--scale", type=float, default=1.0)
        p.add_argument("--no-placeholders", action="store_true")

    p = sub.add_parser("render"); p.add_argument("capture"); p.add_argument("--out", required=True)
    p.add_argument("--match"); p.add_argument("--backdrop", default="#6f8aa6"); p.add_argument("--report")
    capture_options(p); p.set_defaults(func=cmd_render)
    p = sub.add_parser("compare"); p.add_argument("capture"); p.add_argument("reference")
    p.add_argument("--out", required=True); p.add_argument("--json"); p.add_argument("--max-delta-e", type=float)
    capture_options(p); p.set_defaults(func=cmd_compare)
    p = sub.add_parser("preview"); p.add_argument("spec"); p.add_argument("--out", required=True)
    p.add_argument("--reference"); p.add_argument("--json"); p.add_argument("--viewport", default="1058x789")
    p.add_argument("--inset", type=int, default=0); p.add_argument("--capture-out"); p.add_argument("--backdrop", default="#6f8aa6")
    capture_options(p); p.set_defaults(func=cmd_preview)
    p = sub.add_parser("diff"); p.add_argument("a"); p.add_argument("b"); p.add_argument("--out", required=True)
    p.add_argument("--rect-a", type=rect); p.add_argument("--rect-b", type=rect); p.add_argument("--json")
    p.set_defaults(func=cmd_diff)

    p = sub.add_parser("pieces"); p.add_argument("spec"); p.add_argument("--out", required=True); p.set_defaults(func=cmd_pieces)
    p = sub.add_parser("atlas"); p.add_argument("files", nargs="+"); p.add_argument("--out", required=True)
    p.add_argument("--json", required=True); p.add_argument("--max-size", type=int, default=1024)
    p.add_argument("--padding", type=int, default=2); p.set_defaults(func=cmd_atlas)
    p = sub.add_parser("upload"); p.add_argument("target", help="pieces manifest.json or one image file")
    p.add_argument("--user-id"); p.add_argument("--group-id")
    p.add_argument("--yes", action="store_true", help="actually upload (default is a dry run)")
    p.set_defaults(func=cmd_upload)
    p = sub.add_parser("fonts"); p.add_argument("--fetch", action="store_true"); p.set_defaults(func=cmd_fonts)

    args = parser.parse_args(argv)
    return int(args.func(args) or 0)


if __name__ == "__main__":
    raise SystemExit(main())
