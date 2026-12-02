"""Tests for the UI replication toolkit in skills/rodex-ui/scripts.

Synthetic cases pin down rendering and measurement rules; the captured
simulator UIs (with their screenshots) guard against regressions on real data.
"""

import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "skills" / "rodex-ui" / "scripts"
REFERENCES = ROOT / "skills" / "rodex-ui" / "references" / "simulator-ui"
sys.path.insert(0, str(SCRIPTS))

try:
    import numpy as np
    from PIL import Image, ImageDraw

    from uikit import analyze, assets, atlas, compare, fonts, paint, pieces, render, spec, tree
    import uitool

    MISSING = None
except ImportError as error:  # pragma: no cover - depends on the environment
    MISSING = f"UI toolkit needs Pillow and numpy ({error})"


def color3(hex_value):
    r, g, b = (int(hex_value[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return {"type": "Color3", "hex": hex_value, "r": r, "g": g, "b": b}


def enum(value):
    return {"type": "EnumItem", "value": value}


def gui(node_id, parent, cls, rect, **props):
    x, y, w, h = rect
    props.setdefault("Visible", True)
    props.update({
        "AbsolutePosition": {"type": "Vector2", "x": x, "y": y},
        "AbsoluteSize": {"type": "Vector2", "x": w, "y": h},
        "AbsoluteRotation": 0,
    })
    return {"id": node_id, "parent": parent, "class": cls, "name": node_id, "path": node_id, "properties": props}


def component(node_id, parent, cls, **props):
    return {"id": node_id, "parent": parent, "class": cls, "name": cls, "path": node_id, "properties": props}


def screen(*nodes, size=(200, 100)):
    root = gui("1", None, "ScreenGui", (0, 0) + size)
    return tree.load({"nodes": [root, *nodes]})


def rendered(capture, scale=1.0):
    canvas, unknown, report = render.render_tree(capture, scale=scale)
    image = np.asarray(paint.to_image(canvas, (0, 0, 0)), dtype=np.int32)
    return image, canvas, unknown, report


@unittest.skipIf(MISSING, MISSING or "")
class RenderTests(unittest.TestCase):
    def test_background_corners_and_visibility(self):
        capture = screen(
            gui("1/1", "1", "Frame", (20, 20, 100, 50), BackgroundColor3=color3("ff8000"), BackgroundTransparency=0),
            component("1/1/1", "1/1", "UICorner", CornerRadius={"type": "UDim", "scale": 0.5, "offset": 0}),
            gui("1/2", "1", "Frame", (150, 20, 20, 20), BackgroundColor3=color3("ffffff"), Visible=False),
        )
        image, *_ = rendered(capture)
        self.assertEqual(tuple(image[45, 70]), (255, 128, 0))
        self.assertEqual(tuple(image[21, 21]), (0, 0, 0))  # pill corner: 0.5 scale of the 50 px side
        self.assertEqual(tuple(image[30, 160]), (0, 0, 0))  # Visible = false

    def test_scaled_border_stroke_positions(self):
        stroke = dict(ApplyStrokeMode=enum("Enum.ApplyStrokeMode.Border"), Color=color3("000000"), Transparency=0,
                      StrokeSizingMode=enum("Enum.StrokeSizingMode.ScaledSize"), Thickness=0.1, Enabled=True)
        for position, expected in (("Outer", (10, 15)), ("Inner", (15, 20)), ("Center", (12, 18))):
            capture = screen(
                gui("1/1", "1", "Frame", (15, 15, 100, 60), BackgroundColor3=color3("ffffff"), BackgroundTransparency=0),
                component("1/1/1", "1/1", "UIStroke", BorderStrokePosition=enum(f"Enum.BorderStrokePosition.{position}"), **stroke),
            )
            image, *_ = rendered(capture)
            row = image[45, :, 0]
            # 0.1 x min(100, 60) = 6 px of stroke on the left edge.
            black_inside = [x for x in range(15, 40) if row[x] < 128]
            if position == "Outer":
                self.assertEqual(black_inside, [])
                self.assertEqual(tuple(image[45, 10]), (0, 0, 0))
            else:
                self.assertEqual(min(black_inside), 15)
                self.assertAlmostEqual(len(black_inside), 6 if position == "Inner" else 3, delta=1)

    def test_gradient_rotation_multiplies_fill(self):
        gradient = {"type": "ColorSequence", "keypoints": [
            {"time": 0, "value": color3("ff0000")}, {"time": 1, "value": color3("0000ff")}]}
        capture = screen(
            gui("1/1", "1", "Frame", (0, 0, 100, 100), BackgroundColor3=color3("ffffff"), BackgroundTransparency=0),
            component("1/1/1", "1/1", "UIGradient", Color=gradient, Rotation=90, Enabled=True),
            gui("1/2", "1", "Frame", (100, 0, 100, 100), BackgroundColor3=color3("808080"), BackgroundTransparency=0),
            component("1/2/1", "1/2", "UIGradient", Color=gradient, Rotation=-90, Enabled=True),
        )
        image, *_ = rendered(capture)
        self.assertGreater(image[1, 50, 0], 240)  # rotation 90: keypoint 0 at the top
        self.assertGreater(image[98, 50, 2], 240)
        self.assertGreater(image[98, 150, 0], 110)  # rotation -90: keypoint 0 at the bottom, times grey
        self.assertLess(image[98, 150, 0], 140)

    def test_zindex_clipping_and_hollow_text_outline(self):
        capture = screen(
            gui("1/1", "1", "Frame", (10, 10, 50, 50), BackgroundColor3=color3("ff0000"), BackgroundTransparency=0, ZIndex=2),
            gui("1/2", "1", "Frame", (30, 30, 50, 50), BackgroundColor3=color3("00ff00"), BackgroundTransparency=0, ZIndex=1),
            gui("1/3", "1", "Frame", (100, 10, 40, 40), BackgroundTransparency=1, ClipsDescendants=True),
            gui("1/3/1", "1/3", "Frame", (120, 30, 60, 60), BackgroundColor3=color3("0000ff"), BackgroundTransparency=0),
            gui("1/4", "1", "TextLabel", (150, 50, 50, 50), Text="O", TextTransparency=1, TextSize=40,
                BackgroundTransparency=1, TextColor3=color3("ffffff")),
            component("1/4/1", "1/4", "UIStroke", ApplyStrokeMode=enum("Enum.ApplyStrokeMode.Contextual"),
                      Color=color3("ffff00"), Thickness=4, Transparency=0, Enabled=True),
        )
        image, *_ = rendered(capture)
        self.assertEqual(tuple(image[40, 40]), (255, 0, 0))  # higher ZIndex sibling on top
        self.assertEqual(tuple(image[45, 130]), (0, 0, 255))
        # The blue child spans x 120-180; its parent clips at x 140. Probe at
        # x 145, which no other element covers.
        self.assertEqual(tuple(image[40, 145]), (0, 0, 0))  # clipped by ClipsDescendants
        yellow = (image[50:100, 150:200, 0] > 200) & (image[50:100, 150:200, 2] < 80)
        self.assertGreater(int(yellow.sum()), 30)  # outline drawn although the text is invisible

    def test_missing_images_are_reported_and_masked(self):
        capture = screen(gui("1/1", "1", "ImageLabel", (10, 10, 40, 40), Image="rbxassetid://123456",
                             BackgroundTransparency=1, ImageTransparency=0))
        _image, _canvas, unknown, report = rendered(capture)
        self.assertIn("rbxassetid://123456", report.as_dict()["missing_assets"])
        self.assertTrue(unknown[30, 30])

    def test_nine_slice_keeps_corners(self):
        source = Image.new("RGBA", (30, 30), (0, 0, 255, 255))
        ImageDraw.Draw(source).rectangle([0, 0, 9, 9], fill=(255, 0, 0, 255))
        out = render.nine_slice(source, (10, 10, 20, 20), 120, 60, 1.0, Image.NEAREST)
        self.assertEqual(out.getpixel((9, 9))[:3], (255, 0, 0))
        self.assertEqual(out.getpixel((10, 10))[:3], (0, 0, 255))
        self.assertEqual(out.getpixel((119, 59))[:3], (0, 0, 255))


@unittest.skipIf(MISSING, MISSING or "")
class AnalyzeTests(unittest.TestCase):
    def setUp(self):
        self.image = Image.new("RGB", (200, 100), (40, 80, 160))
        draw = ImageDraw.Draw(self.image)
        draw.rectangle([50, 20, 149, 79], fill=(20, 20, 20))
        draw.rectangle([56, 26, 143, 73], fill=(255, 200, 0))

    def test_runs_measure_borders(self):
        result = analyze.runs(self.image, (40, 50), (100, 50))
        lengths = [(r["hex"], r["length"]) for r in result]
        self.assertEqual(lengths[0], ("#2850a0", 10.0))
        self.assertEqual(lengths[1], ("#141414", 6.0))
        self.assertEqual(lengths[2][0], "#ffc800")

    def test_gradient_fit_and_palette(self):
        ramp = Image.new("RGB", (101, 10))
        for x in range(101):
            ImageDraw.Draw(ramp).line([(x, 0), (x, 9)], fill=(round(255 * x / 100), 0, 0))
        points = analyze.fit_gradient(ramp, (0, 5), (100, 5), tolerance=3)
        self.assertLessEqual(len(points), 3)
        self.assertEqual(points[0], [0.0, "#000000"])
        self.assertEqual(points[-1][1], "#ff0000")
        colors = {c["hex"] for c in analyze.palette(self.image, k=3)}
        self.assertTrue({"#2850a0", "#ffc800", "#141414"} <= colors)

    def test_udim_conversion(self):
        out = analyze.to_udim2((50, 20, 100, 60), (0, 0, 200, 100), anchor=(0.5, 0.5), offset_scale=2)
        self.assertEqual(out["Position"], [0.5, 0, 0.5, 0])
        self.assertEqual(out["Size"], [0.5, 0, 0.6, 0])
        self.assertEqual(out["SizeOffset"], [0, 50.0, 0, 30.0])
        self.assertAlmostEqual(out["AspectRatio"], 100 / 60, places=3)

    def test_measures_real_screenshot_border(self):
        """The shop panel's outer stroke (0.007 ScaledSize, #1d1d1d) measured from the screenshot."""
        capture = tree.load(REFERENCES / "shop.json")
        shop = capture.find("StarterGui.ScreenGui.ItemShop")[0]
        x, y, w, h = shop.rect
        scale = 1448 / 1058
        row = (y + h * 0.55) * scale
        result = analyze.runs(Image.open(REFERENCES / "shop-other.jpg"), (x * scale - 15, row), (x * scale + 10, row), 10)
        stroke = next(r for r in result if r["hex"].startswith("#1"))
        expected = 0.007 * min(w, h) * scale
        self.assertAlmostEqual(stroke["length"], expected, delta=1.0)
        self.assertAlmostEqual(x * scale - 15 + stroke["end"], x * scale, delta=1.5)


@unittest.skipIf(MISSING, MISSING or "")
class CaptureTests(unittest.TestCase):
    def test_layout_counts_missing_and_replaced_gui_objects(self):
        rect = (0, 0, 30, 20)
        first = gui("1/1", "1", "Frame", rect)
        expected = screen(first, gui("1/2", "1", "TextLabel", rect), gui("1/3", "1", "Frame", rect))
        actual = screen(first, gui("1/2", "1", "Frame", rect))
        layout = spec.compare_layout(expected, actual)
        self.assertEqual(layout["gui_objects"], 3)
        self.assertEqual(layout["within_tolerance"], 1)
        self.assertAlmostEqual(layout["fraction"], 1 / 3, places=3)

    def test_font_cache_upgrade_preserves_existing_settings(self):
        with tempfile.TemporaryDirectory() as directory, patch.dict(os.environ, clear=True):
            home = Path(directory)
            with patch.object(Path, "home", return_value=home):
                current = home / ".cache" / "rodex" / "fonts"
                legacy = home / ".cache" / "rodexbot" / "fonts"
                self.assertEqual(fonts.cache_dir(), current)
                legacy.mkdir(parents=True)
                self.assertEqual(fonts.cache_dir(), legacy)
                os.environ["RODEXBOT_FONT_DIR"] = str(home / "custom")
                self.assertEqual(fonts.cache_dir(), home / "custom")
                os.environ["RODEX_FONT_DIR"] = str(home / "new")
                self.assertEqual(fonts.cache_dir(), home / "new")

    def test_render_matches_shop_screenshot_where_scorable(self):
        capture = tree.load(REFERENCES / "shop.json")
        reference = Image.open(REFERENCES / "shop-other.jpg")
        with tempfile.TemporaryDirectory() as empty, patch.dict(os.environ, {"RODEX_FONT_DIR": empty}):
            fonts.resolve.cache_clear()
            fonts.load.cache_clear()
            canvas, unknown, _report = render.render_tree(capture, 1448 / 1058, size=reference.size)
            result = compare.compare(canvas, unknown, reference, render.visible_gui_nodes(capture), 1448 / 1058)
            fonts.resolve.cache_clear()
            fonts.load.cache_clear()
        self.assertGreater(result["scored"]["pixels"], 20000)
        self.assertLess(result["scored"]["delta_e_median"], 4.0)

    def test_spec_and_tokens_from_capture(self):
        capture = tree.load(REFERENCES / "shop.json")
        document = spec.capture_to_spec(capture)
        count = 0
        stack = [document["root"]]
        while stack:
            node = stack.pop()
            count += 1
            stack.extend(node.get("children", []))
        self.assertEqual(count, 364)
        header = next(c for c in document["root"]["children"][0]["children"] if c["name"] == "Header")
        self.assertEqual(header["BackgroundColor3"], "#ffc800")
        tokens = spec.extract_tokens(capture)
        self.assertIn("#ffc800", {c["hex"] for c in tokens["palette"]})
        self.assertTrue(all(s["sizing"] == "ScaledSize" for s in tokens["strokes"]))
        self.assertIn([0.4034, 0.0], next(g for g in tokens["gradients"] if g["rotation"] == -66)["transparency"])

    @unittest.skipUnless(shutil.which("lune"), "lune not installed")
    def test_stylekit_rebuilds_captured_layouts(self):
        """Capture -> spec -> StyleKit in the Lune harness -> same absolute rectangles."""
        with tempfile.TemporaryDirectory() as temporary:
            for name in ("shop", "rewards", "trade"):
                capture = tree.load(REFERENCES / f"{name}.json")
                spec_path = Path(temporary) / f"{name}.spec.json"
                out_path = Path(temporary) / f"{name}.rebuilt.json"
                spec_path.write_text(json.dumps(spec.capture_to_spec(capture)))
                result = spec.lune_build(spec_path, out_path)
                self.assertEqual(result.returncode, 0, result.stderr[-2000:])
                layout = spec.compare_layout(capture, tree.load(out_path))
                self.assertEqual(layout["missing_nodes"], 0, name)
                self.assertEqual(layout["fraction"], 1.0, (name, layout["worst"][:3]))


@unittest.skipIf(MISSING, MISSING or "")
class PieceTests(unittest.TestCase):
    def test_pieces_manifest_and_bleed(self):
        with tempfile.TemporaryDirectory() as temporary:
            manifest = pieces.build({"scale": 2, "pieces": [
                {"name": "panel", "type": "panel", "size": [64, 48], "radius": 10, "fill": "#ff0000",
                 "borders": [{"color": "#3366ff", "width": 3}]},
                {"name": "studs", "type": "studs", "cell": 16, "count": [2, 1]},
            ]}, Path(temporary))
            panel = manifest["pieces"]["panel"]
            self.assertEqual(panel["use"]["ScaleType"], "Slice")
            self.assertEqual(panel["use"]["SliceScale"], 0.5)
            x0, y0, x1, y1 = panel["use"]["SliceCenter"]
            w, h = panel["pixels"]
            self.assertTrue(0 < x0 < x1 < w and 0 < y0 < y1 < h)
            image = np.asarray(Image.open(Path(temporary) / "panel.png"), dtype=np.int32)
            transparent = image[..., 3] == 0
            self.assertTrue(transparent.any())
            # Transparent pixels carry the bled edge colour (#3366ff), not black.
            self.assertGreater(int(image[transparent][:, 2].min()), 200)
            self.assertEqual(manifest["pieces"]["studs"]["use"]["ScaleType"], "Tile")
            self.assertEqual(json.loads((Path(temporary) / "manifest.json").read_text()), manifest)
            with self.assertRaises(ValueError):
                pieces.build({"scale": 8, "pieces": [{"name": "big", "type": "glow", "size": [200, 200]}]}, Path(temporary))

    def test_atlas_rects_and_extrusion(self):
        with tempfile.TemporaryDirectory() as temporary:
            paths = []
            for name, color, size in (("a", (255, 0, 0, 255), (20, 10)), ("b", (0, 255, 0, 255), (8, 8))):
                path = Path(temporary) / f"{name}.png"
                Image.new("RGBA", size, color).save(path)
                paths.append(path)
            sheet, data = atlas.pack(paths, max_size=64, padding=2)
            a, b = data["sprites"]["a"], data["sprites"]["b"]
            self.assertEqual(a["ImageRectSize"], [20, 10])
            ax, ay = a["ImageRectOffset"]
            self.assertEqual(sheet.getpixel((ax, ay)), (255, 0, 0, 255))
            self.assertEqual(sheet.getpixel((ax - 1, ay - 1)), (255, 0, 0, 255))  # extruded edge
            bx, by = b["ImageRectOffset"]
            self.assertTrue(bx >= ax + 20 + 2 or by >= ay + 10 + 2)
            with self.assertRaises(ValueError):
                atlas.pack(paths, max_size=16)


@unittest.skipIf(MISSING, MISSING or "")
class UploadTests(unittest.TestCase):
    def test_upload_flow_with_fake_transport(self):
        calls, sleeps = [], []
        responses = [
            (429, {"Retry-After": "1"}, b"{}"),
            (200, {}, b'{"path": "operations/abc"}'),
            (200, {}, b'{"path": "operations/abc", "done": false}'),
            (200, {}, json.dumps({"path": "operations/abc", "done": True, "response": {
                "assetId": "987", "assetType": "ASSET_TYPE_DECAL",
                "moderationResult": {"moderationState": "MODERATION_STATE_REVIEWING"}}}).encode()),
        ]

        def transport(method, url, headers, body):
            calls.append((method, url, headers, body))
            return responses.pop(0)

        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "studs.png"
            Image.new("RGBA", (4, 4), (255, 255, 255, 255)).save(path)
            uploader = assets.AssetUploader("secret-key", {"userId": "42"}, transport, sleeps.append)
            result = uploader.upload(path, poll_seconds=10, interval=1)
            self.assertEqual(result["assetId"], "987")
            self.assertEqual(sleeps[0], 1.0)
            method, url, headers, body = calls[1]
            self.assertEqual((method, url), ("POST", "https://apis.roblox.com/assets/v1/assets"))
            self.assertEqual(headers["x-api-key"], "secret-key")
            self.assertIn(b'name="request"', body)
            self.assertIn(b'"assetType": "Decal"', body)
            self.assertIn(b'"userId": "42"', body)
            self.assertIn(b'name="fileContent"; filename="studs.png"', body)
            self.assertEqual(calls[2][1], "https://apis.roblox.com/assets/v1/operations/abc")
            manifest = Path(temporary) / "manifest.json"
            manifest.write_text(json.dumps({"pieces": {"studs": {"file": "studs.png"}}}))
            tokens = assets.update_manifest(manifest, [result])
            self.assertEqual(tokens, {"asset": {"studs": "rbxassetid://987"}})

    def test_errors_and_dry_run_never_expose_the_key(self):
        def failing(method, url, headers, body):
            return 403, {}, b'{"message": "invalid credential: secret-key"}'

        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "x.png"
            Image.new("RGB", (2, 2)).save(path)
            uploader = assets.AssetUploader("secret-key", {"groupId": "7"}, failing, lambda _s: None)
            with self.assertRaises(assets.UploadError) as caught:
                uploader.upload(path)
            self.assertNotIn("secret-key", str(caught.exception))
            os.environ["ROBLOX_API_KEY"] = "secret-key"
            try:
                output = io.StringIO()
                with redirect_stdout(output):
                    code = uitool.main(["upload", str(path), "--group-id", "7"])
            finally:
                del os.environ["ROBLOX_API_KEY"]
            self.assertEqual(code, 0)
            self.assertIn('"dry_run": true', output.getvalue())
            self.assertNotIn("secret-key", output.getvalue())
        with self.assertRaises(assets.UploadError):
            assets.creator_from("1", "2")


if __name__ == "__main__":
    unittest.main()
