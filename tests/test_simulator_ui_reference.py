"""Integrity checks for the captured UI evidence, not Roblox runtime tests."""

import json
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1] / "skills/rodexbot-ui/references/simulator-ui"


class SimulatorReferenceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.capture = json.loads((ROOT / "capture.json").read_text())
        cls.screens = {
            name: json.loads((ROOT / f"{name}.json").read_text())["nodes"]
            for name in ("rewards", "trade", "shop")
        }
        cls.nodes = [node for nodes in cls.screens.values() for node in nodes]

    def test_all_nodes_have_unambiguous_identity_and_connected_parents(self):
        ids = {node["id"] for node in self.nodes}
        self.assertEqual(len(ids), 609)
        self.assertEqual(len(self.nodes), len(ids))
        for name, nodes in self.screens.items():
            self.assertEqual(len(nodes), self.capture["nodeCounts"][name])
            catalog = (ROOT / f"{name}-catalog.md").read_text()
            for node in nodes:
                self.assertIn(f'| `{node["id"]}` |', catalog)
                if "/" in node["id"]:
                    self.assertEqual(node["parent"], node["id"].rsplit("/", 1)[0])
                    self.assertIn(node["parent"], ids)
                else:
                    self.assertEqual(node["class"], "ScreenGui")
                    self.assertEqual(node["parent"], "StarterGui")

    def test_every_queried_property_has_value_or_explicit_read_failure(self):
        for node in self.nodes:
            expected = set(self.capture["propertySchema"][node["class"]])
            actual = set(node["properties"]) | set(node["unreadable"])
            self.assertEqual(expected, actual, node["id"])
            self.assertFalse(set(node["properties"]) & set(node["unreadable"]))

    def test_duplicate_named_siblings_are_preserved(self):
        cards = [n for n in self.nodes if n["path"].endswith("Items.Other.OtherTemplate")]
        self.assertEqual(len(cards), 2)
        self.assertNotEqual(cards[0]["id"], cards[1]["id"])
        strokes = [n for n in self.nodes if n["path"] == "StarterGui.ScreenGui.ItemShop.UIStroke"]
        self.assertEqual(len(strokes), 2)
        self.assertEqual({n["properties"]["ZIndex"] for n in strokes}, {1, 5})

    def test_assets_fonts_and_sequences_are_complete(self):
        assets = (ROOT / "assets.md").read_text()
        image_ids = set()
        for node in self.nodes:
            properties = node["properties"]
            if properties.get("Image"):
                image_ids.add(properties["Image"])
                self.assertIn(properties["Image"], assets)
            if "FontFace" in properties:
                self.assertEqual(set(properties["FontFace"]), {"type", "family", "style", "weight"})
            for value in properties.values():
                if isinstance(value, dict) and value.get("type") in ("ColorSequence", "NumberSequence"):
                    points = value["keypoints"]
                    times = [point["time"] for point in points]
                    self.assertEqual(times, sorted(times))
                    self.assertEqual((times[0], times[-1]), (0, 1))
        self.assertEqual(len(image_ids), 31)

    def test_authored_visibility_strokes_and_script_are_preserved(self):
        for node in self.nodes:
            if node["class"] == "ScreenGui":
                self.assertTrue(node["properties"]["Enabled"])
            if node["class"] == "UIStroke":
                self.assertEqual(node["properties"]["StrokeSizingMode"]["value"], "Enum.StrokeSizingMode.ScaledSize")
            if node["path"] in ("StarterGui.ScreenGui.ItemShop.Items.Cores", "StarterGui.ScreenGui.ItemShop.Items.Turrets"):
                self.assertFalse(node["properties"]["Visible"])
        scripts = [node for node in self.nodes if node["class"] == "LocalScript"]
        self.assertEqual(len(scripts), 1)
        self.assertEqual(scripts[0]["properties"]["Source"].rstrip(), (ROOT / "trade-animation.luau").read_text().rstrip())
        self.assertNotIn("(truncated)", scripts[0]["properties"]["Source"])

    def test_screenshots_are_actual_jpeg_files(self):
        for name in ("rewards", "trade", "shop-other", "shop-cores", "shop-turrets"):
            data = (ROOT / f"{name}.jpg").read_bytes()
            self.assertTrue(data.startswith(b"\xff\xd8"))
            self.assertTrue(data.endswith(b"\xff\xd9"))


if __name__ == "__main__":
    unittest.main()
