"""Compare offline predictions with original Studio captures at two viewport sizes."""

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / "benchmark" / "results" / "ui-holdout"
FIXTURE = ROOT / "benchmark" / "fixtures" / "ui-holdout" / "tide-station.spec.json"
sys.path.insert(0, str(ROOT / "skills" / "rodexbot-ui" / "scripts"))

try:
    from PIL import Image
    from uikit import compare, render, spec, tree
except ImportError as error:
    MISSING = str(error)
else:
    MISSING = None


@unittest.skipIf(MISSING, f"UI toolkit dependencies missing: {MISSING}")
@unittest.skipUnless(shutil.which("lune"), "requires Lune")
class StudioHoldoutTests(unittest.TestCase):
    def test_desktop_and_phone(self):
        measured = json.loads((EVIDENCE / "studio-rects.json").read_text())
        self.assertEqual(set(measured["viewports"]), {"desktop", "phone"})
        expected = {node["path"]: node for node in measured["nodes"]}
        with tempfile.TemporaryDirectory() as temp:
            for device, viewport in measured["viewports"].items():
                with self.subTest(device=device):
                    out = Path(temp) / f"{device}.json"
                    run = spec.lune_build(FIXTURE, out, viewport)
                    self.assertEqual(run.returncode, 0, run.stderr)
                    data = json.loads(out.read_text())
                    self.assertFalse(data["warnings"], data["warnings"])
                    predicted = tree.load(data)
                    gui = [node for node in predicted.nodes if node.is_gui]
                    self.assertCountEqual([(n.path, n.cls) for n in gui],
                                          [(n["path"], n["class"]) for n in measured["nodes"]])
                    for node in gui:
                        deviation = max(abs(x - y) for x, y in zip(node.rect, expected[node.path][device]))
                        self.assertLessEqual(deviation, 1.0, node.path)

                    with Image.open(EVIDENCE / f"{device}.jpg") as screenshot:
                        scale = screenshot.width / viewport[0]
                        self.assertLessEqual(abs(screenshot.height - viewport[1] * scale), 2)
                        canvas, unknown, _ = render.render_tree(predicted, scale, size=screenshot.size)
                        # Score the card and its gauge separately so the empty sea cannot hide a bad render.
                        for path, fraction in (("TideStation.Sea.Readout", 0.90), ("TideStation.Sea.Readout.Gauge", 0.95)):
                            with self.subTest(region=path):
                                x, y, width, height = expected[path][device]
                                box = tuple(round(value * scale) for value in (x, y, x + width, y + height))
                                left, top, right, bottom = box
                                metrics = compare.compare(canvas[top:bottom, left:right], unknown[top:bottom, left:right],
                                                          screenshot.crop(box))
                                self.assertEqual(metrics["scored"]["pixels"], (right - left) * (bottom - top))
                                self.assertGreaterEqual(metrics["scored"]["within_10"], fraction, metrics["scored"])


if __name__ == "__main__":
    unittest.main()
