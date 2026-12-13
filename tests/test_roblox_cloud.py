"""Offline tests for the Open Cloud adapter (no network, fake transport)."""

import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from roblox_cloud_test import CloudError, LuauExecutionClient, summarize  # noqa: E402


class FakeTransport:
    def __init__(self, responses):
        self.responses = list(responses)
        self.requests = []

    def __call__(self, method, url, headers, body):
        self.requests.append({"method": method, "url": url, "headers": headers, "body": body})
        status, payload = self.responses.pop(0)
        return status, json.dumps(payload).encode() if not isinstance(payload, bytes) else payload


class CloudClientTests(unittest.TestCase):
    def client(self, responses):
        transport = FakeTransport(responses)
        return LuauExecutionClient("secret-key", "111", "222", transport=transport, sleep=lambda _s: None), transport

    def test_publish_uses_saved_version_and_binary_body(self):
        client, transport = self.client([(200, {"versionNumber": 7})])
        with tempfile.NamedTemporaryFile(suffix=".rbxl") as handle:
            handle.write(b"<roblox!binary")
            handle.flush()
            self.assertEqual(client.publish_saved_version(Path(handle.name)), 7)
        request = transport.requests[0]
        self.assertEqual(request["method"], "POST")
        self.assertIn("/universes/v1/111/places/222/versions?versionType=Saved", request["url"])
        self.assertEqual(request["headers"]["Content-Type"], "application/octet-stream")
        self.assertEqual(request["headers"]["x-api-key"], "secret-key")

    def test_assets_publish_saves_unpublished_and_polls_the_operation(self):
        client, transport = self.client([
            (200, {"path": "operations/abc"}),
            (200, {"path": "operations/abc", "done": False}),
            (200, {"path": "operations/abc", "done": True,
                   "response": {"path": "assets/222", "revisionId": "9", "isPublished": False}}),
        ])
        with tempfile.NamedTemporaryFile(suffix=".rbxl") as handle:
            handle.write(b"<roblox!binary")
            handle.flush()
            self.assertEqual(client.publish_saved_asset_version(Path(handle.name)), 9)
        first = transport.requests[0]
        self.assertEqual(first["method"], "PATCH")
        self.assertTrue(first["url"].endswith("/assets/v1/assets/222"))
        self.assertTrue(first["headers"]["Content-Type"].startswith("multipart/form-data; boundary="))
        self.assertIn(b'"published": false', first["body"])
        self.assertIn(b'"assetType": "Place"', first["body"])
        self.assertIn(b"<roblox!binary", first["body"])
        self.assertTrue(transport.requests[2]["url"].endswith("/assets/v1/operations/abc"))

    def test_assets_publish_reports_operation_errors(self):
        client, _ = self.client([
            (200, {"path": "operations/abc"}),
            (200, {"path": "operations/abc", "done": True, "error": {"code": 3, "message": "bad place"}}),
        ])
        with tempfile.NamedTemporaryFile(suffix=".rbxl") as handle:
            with self.assertRaisesRegex(CloudError, "bad place"):
                client.publish_saved_asset_version(Path(handle.name))

    def test_task_lifecycle_polls_until_complete(self):
        path = "universes/111/places/222/versions/7/luau-execution-sessions/s/tasks/t"
        client, transport = self.client([
            (200, {"path": path, "state": "QUEUED"}),
            (200, {"path": path, "state": "PROCESSING"}),
            (200, {"path": path, "state": "COMPLETE", "output": {"results": ["{}"]}}),
        ])
        task = client.wait_for_task(client.create_task(7, "return 1"))
        self.assertEqual(task["state"], "COMPLETE")
        create = transport.requests[0]
        self.assertTrue(create["url"].endswith("/places/222/versions/7/luau-execution-session-tasks"))
        self.assertEqual(json.loads(create["body"]), {"script": "return 1", "timeout": "300s"})
        self.assertTrue(transport.requests[-1]["url"].endswith(path))

    def test_http_errors_do_not_expose_the_api_key(self):
        client, _ = self.client([(401, b"invalid credential: secret-key")])
        with self.assertRaises(CloudError) as raised:
            client.create_task(1, "return 1")
        self.assertNotIn("secret-key", str(raised.exception))
        self.assertIn("401", str(raised.exception))

    def test_polling_gives_up_after_the_deadline(self):
        path = "universes/1/places/2/versions/3/luau-execution-sessions/s/tasks/t"
        client, _ = self.client([(200, {"path": path, "state": "PROCESSING"})] * 5)
        with self.assertRaises(CloudError):
            client.wait_for_task({"path": path, "state": "QUEUED"}, max_seconds=9, interval=3)

    def test_logs_follow_page_tokens(self):
        path = "universes/1/places/2/versions/3/luau-execution-sessions/s/tasks/t"
        client, transport = self.client([
            (200, {"luauExecutionSessionTaskLogs": [{"messages": ["a", "b"]}], "nextPageToken": "n1"}),
            (200, {"luauExecutionSessionTaskLogs": [{"messages": ["c"]}]}),
        ])
        self.assertEqual(client.logs({"path": path}), ["a", "b", "c"])
        self.assertIn("pageToken=n1", transport.requests[1]["url"])

    def test_summary_requires_every_engine_test_to_pass(self):
        report = {"results": [{"name": "x", "status": "pass"}, {"name": "y", "status": "fail", "message": "boom"}],
                  "passed": 1, "total": 2}
        code, text = summarize({"state": "COMPLETE", "output": {"results": [json.dumps(report)]}})
        self.assertEqual(code, 1)
        self.assertIn("1/2 engine tests passed", text)
        code, _ = summarize({"state": "FAILED", "error": {"code": "SCRIPT_ERROR", "message": "x"}})
        self.assertEqual(code, 1)
        ok = {"results": [{"name": "x", "status": "pass"}], "passed": 1, "total": 1}
        self.assertEqual(summarize({"state": "COMPLETE", "output": {"results": [json.dumps(ok)]}})[0], 0)


if __name__ == "__main__":
    unittest.main()
