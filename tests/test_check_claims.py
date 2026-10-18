"""Tests for the claims freshness checker."""

import json
import sys
import tempfile
import unittest
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import check_claims  # noqa: E402


def claim(**overrides):
    base = {
        "id": "c1", "area": "DataStore", "claim": "x",
        "locations": [{"file": "guide.md", "anchor": "UpdateAsync callbacks cannot yield"}],
        "sources": [{"url": "https://create.roblox.com/docs/x", "docs_source": "content/en-us/x.md", "quote": "cannot yield"}],
        "last_verified": "2026-10-01", "verified_by": "test", "status": "verified",
    }
    base.update(overrides)
    return base


class ClaimTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        (self.root / "guide.md").write_text("`UpdateAsync` callbacks\ncannot yield.\n".replace("`", ""))

    def tearDown(self):
        self.temporary.cleanup()

    def statuses(self, claims, today="2026-10-11"):
        registry = {"review_interval_days": 180, "claims": claims}
        return {r["id"]: r["status"] for r in check_claims.evaluate(registry, self.root, date.fromisoformat(today))}

    def test_fresh_claim_with_anchor_is_ok(self):
        self.assertEqual(self.statuses([claim()]), {"c1": "ok"})

    def test_old_verification_is_stale(self):
        self.assertEqual(self.statuses([claim()], today="2027-05-01"), {"c1": "stale"})

    def test_missing_date_is_unverified_not_ok(self):
        self.assertEqual(self.statuses([claim(last_verified=None)]), {"c1": "unverified"})

    def test_changed_guidance_is_drifted(self):
        (self.root / "guide.md").write_text("Use SetAsync everywhere.\n")
        self.assertEqual(self.statuses([claim()]), {"c1": "drifted"})

    def test_future_dates_duplicates_and_missing_sources_are_invalid(self):
        self.assertEqual(self.statuses([claim(last_verified="2030-01-01")]), {"c1": "invalid"})
        self.assertEqual(self.statuses([claim(sources=[])]), {"c1": "invalid"})
        results = check_claims.evaluate({"claims": [claim(), claim()]}, self.root, date(2026, 10, 11))
        self.assertEqual([r["status"] for r in results], ["ok", "invalid"])

    def test_repository_registry_is_valid_today(self):
        registry = json.loads((ROOT / "docs" / "claims" / "claims.json").read_text())
        today = date.today()
        results = check_claims.evaluate(registry, ROOT, today)
        self.assertTrue(all(r["status"] == "ok" for r in results), [r for r in results if r["status"] != "ok"])
        self.assertTrue(all(c["last_verified"] <= today.isoformat() for c in registry["claims"]))

    def test_quote_check_uses_local_docs(self):
        docs = self.root / "docs"
        (docs / "content" / "en-us").mkdir(parents=True)
        (docs / "content" / "en-us" / "x.md").write_text("The callback cannot\n yield at all.")
        self.assertIn("cannot yield", check_claims.normalize((docs / "content/en-us/x.md").read_text()))
        self.assertIsNotNone(check_claims.fetch("content/en-us/x.md", docs))
        self.assertIsNone(check_claims.fetch("content/en-us/missing.md", docs))


if __name__ == "__main__":
    unittest.main()
