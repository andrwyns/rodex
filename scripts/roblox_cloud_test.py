#!/usr/bin/env python3
"""Run the engine specs in a real Roblox server through Open Cloud.

Steps (all documented Open Cloud endpoints, checked 2026-10-11 against the
Roblox/creator-docs OpenAPI sources):
  1. Build the engine test place with Lune
  2. POST /universes/v1/{universe}/places/{place}/versions?versionType=Saved
     (Place Publishing API, scope universe-places:write) -> versionNumber.
     "Saved" stores the version without publishing it to players.
     With --publish-api assets: PATCH /assets/v1/assets/{place} with
     published=false, then poll GET /assets/v1/operations/{id} -> revisionId.
     Checked 2026-12-13: the place publishing guide now documents only the
     Assets API route, while the universes endpoint is still in the BETA
     OpenAPI reference and the Assets API reference still says Update Asset
     only replaces Model content, so the default stays on universes.
  3. POST /cloud/v2/universes/{universe}/places/{place}/versions/{version}/
     luau-execution-session-tasks with roblox/tests/cloud_entry.luau
     (scope universe.place.luau-execution-session:write)
  4. Poll GET /cloud/v2/{task.path} until state is COMPLETE or FAILED, then
     read /logs.

Environment: ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_PLACE_ID. Use a
dedicated test experience: the engine specs write to a throwaway data store.
The API key is sent only in the x-api-key header and is never printed.

    python3 scripts/roblox_cloud_test.py --dry-run     # build and show requests only
    python3 scripts/roblox_cloud_test.py               # run (needs credentials)

Exit codes: 0 all engine tests passed, 1 tests failed or task failed,
2 configuration/tooling problem.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import time
import uuid
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any, Callable, Dict, Optional, Tuple

ROOT = Path(__file__).resolve().parents[1]
API = "https://apis.roblox.com"
TERMINAL_STATES = {"COMPLETE", "FAILED", "CANCELLED"}

Transport = Callable[[str, str, Dict[str, str], Optional[bytes]], Tuple[int, bytes]]


def urllib_transport(method: str, url: str, headers: Dict[str, str], body: Optional[bytes]) -> Tuple[int, bytes]:
    request = urllib.request.Request(url, data=body, method=method)
    for name, value in headers.items():
        request.add_unredirected_header(name, value)
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            return response.status, response.read()
    except urllib.error.HTTPError as error:
        return error.code, error.read()


class CloudError(RuntimeError):
    pass


class LuauExecutionClient:
    def __init__(self, api_key: str, universe_id: str, place_id: str, transport: Transport = urllib_transport,
                 sleep: Callable[[float], None] = time.sleep):
        self._key = api_key
        self.universe_id = universe_id
        self.place_id = place_id
        self._transport = transport
        self._sleep = sleep

    def _call(self, method: str, url: str, body: Optional[bytes] = None, content_type: Optional[str] = None) -> Any:
        headers = {"x-api-key": self._key}
        if content_type:
            headers["Content-Type"] = content_type
        status, payload = self._transport(method, url, headers, body)
        if status >= 400:
            raise CloudError(f"{method} {url} -> HTTP {status}")
        return json.loads(payload.decode("utf-8")) if payload else {}

    def publish_saved_version(self, place_file: Path) -> int:
        url = f"{API}/universes/v1/{self.universe_id}/places/{self.place_id}/versions?versionType=Saved"
        result = self._call("POST", url, place_file.read_bytes(), "application/octet-stream")
        if "versionNumber" not in result:
            raise CloudError(f"unexpected publish response: {result}")
        return int(result["versionNumber"])

    def publish_saved_asset_version(self, place_file: Path, max_seconds: float = 300, interval: float = 3) -> int:
        boundary = f"rodex-{uuid.uuid4().hex}"
        request = json.dumps({"assetId": int(self.place_id), "assetType": "Place", "published": False})
        content_type = "application/xml" if place_file.suffix.lower() == ".rbxlx" else "application/octet-stream"
        body = b"".join([
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n{request}\r\n".encode("utf-8"),
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{place_file.name}\"\r\n"
            f"Content-Type: {content_type}\r\n\r\n".encode("utf-8"),
            place_file.read_bytes(),
            f"\r\n--{boundary}--\r\n".encode("utf-8"),
        ])
        operation = self._call("PATCH", f"{API}/assets/v1/assets/{self.place_id}", body,
                               f"multipart/form-data; boundary={boundary}")
        path = operation.get("path")
        if not isinstance(path, str) or not path.startswith("operations/"):
            raise CloudError(f"unexpected publish response: {operation}")
        waited = 0.0
        while not operation.get("done"):
            if waited >= max_seconds:
                raise CloudError(f"{path} did not finish within {max_seconds}s")
            self._sleep(interval)
            waited += interval
            operation = self._call("GET", f"{API}/assets/v1/{path}")
        if "error" in operation:
            error = operation["error"] or {}
            raise CloudError(f"publish failed: {error.get('code')} {error.get('message')}")
        revision = (operation.get("response") or {}).get("revisionId")
        if revision is None or not str(revision).isdigit():
            raise CloudError(f"unexpected publish result: {operation}")
        return int(revision)

    def create_task(self, version: int, script: str, timeout: str = "300s") -> Dict[str, Any]:
        url = (f"{API}/cloud/v2/universes/{self.universe_id}/places/{self.place_id}"
               f"/versions/{version}/luau-execution-session-tasks")
        body = json.dumps({"script": script, "timeout": timeout}).encode("utf-8")
        return self._call("POST", url, body, "application/json")

    def wait_for_task(self, task: Dict[str, Any], max_seconds: float = 600, interval: float = 3) -> Dict[str, Any]:
        path = task["path"]
        waited = 0.0
        while task.get("state") not in TERMINAL_STATES:
            if waited >= max_seconds:
                raise CloudError(f"task {path} did not finish within {max_seconds}s (state {task.get('state')})")
            self._sleep(interval)
            waited += interval
            task = self._call("GET", f"{API}/cloud/v2/{path}")
        return task

    def logs(self, task: Dict[str, Any]) -> list:
        messages = []
        token = None
        while True:
            url = f"{API}/cloud/v2/{task['path']}/logs" + (f"?pageToken={token}" if token else "")
            page = self._call("GET", url)
            for chunk in page.get("luauExecutionSessionTaskLogs", []):
                messages.extend(chunk.get("messages", []))
            token = page.get("nextPageToken")
            if not token:
                return messages


def summarize(task: Dict[str, Any]) -> Tuple[int, str]:
    state = task.get("state")
    if state != "COMPLETE":
        error = task.get("error", {})
        return 1, f"task {state}: {error.get('code')} {error.get('message')}"
    results = (task.get("output") or {}).get("results") or []
    if not results or not isinstance(results[0], str):
        return 1, "task completed without the expected JSON result"
    report = json.loads(results[0])
    passed, total = report.get("passed", 0), report.get("total", 0)
    lines = [f"{r['status'].upper():5s} {r['name']}" + (f"\n      {r['message']}" if r.get("message") else "")
             for r in report.get("results", [])]
    lines.append(f"{passed}/{total} engine tests passed")
    return (0 if total > 0 and passed == total else 1), "\n".join(lines)


def build_place(output: Path) -> None:
    subprocess.run(["lune", "run", str(ROOT / "scripts" / "build_place"), str(ROOT / "roblox"), str(output), "--tests"], check=True)


def main(argv: Optional[list] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dry-run", action="store_true", help="build the place and print the planned requests")
    parser.add_argument("--place-file", help="use an existing .rbxl instead of building")
    parser.add_argument("--timeout", default="300s", help="task timeout (Open Cloud duration, default 300s)")
    parser.add_argument("--publish-api", choices=("universes", "assets"), default="universes",
                        help="endpoint that saves the test place version (default universes)")
    args = parser.parse_args(argv)

    script = (ROOT / "roblox" / "tests" / "cloud_entry.luau").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as temporary:
        place = Path(args.place_file) if args.place_file else Path(temporary) / "test.rbxl"
        if not args.place_file:
            try:
                build_place(place)
            except (OSError, subprocess.CalledProcessError) as error:
                print(f"test place build failed: {error}", file=sys.stderr)
                return 2
        if args.dry_run:
            print(f"place file: {place.stat().st_size} bytes")
            if args.publish_api == "assets":
                print("PATCH /assets/v1/assets/{place} (published=false); GET /assets/v1/operations/{id} until done")
            else:
                print("POST /universes/v1/{universe}/places/{place}/versions?versionType=Saved")
            print("POST /cloud/v2/universes/{universe}/places/{place}/versions/{version}/luau-execution-session-tasks"
                  f"  (script: {len(script)} chars, timeout {args.timeout})")
            print("GET  /cloud/v2/{task.path} until COMPLETE/FAILED; GET {task.path}/logs")
            print("DRY RUN: nothing was sent")
            return 0
        missing = [name for name in ("ROBLOX_API_KEY", "ROBLOX_UNIVERSE_ID", "ROBLOX_PLACE_ID") if not os.environ.get(name)]
        if missing:
            print(f"missing environment variables: {', '.join(missing)}", file=sys.stderr)
            return 2
        client = LuauExecutionClient(os.environ["ROBLOX_API_KEY"], os.environ["ROBLOX_UNIVERSE_ID"], os.environ["ROBLOX_PLACE_ID"])
        try:
            if args.publish_api == "assets":
                version = client.publish_saved_asset_version(place)
            else:
                version = client.publish_saved_version(place)
            print(f"saved place version {version}")
            task = client.wait_for_task(client.create_task(version, script, args.timeout))
            for message in client.logs(task):
                print(f"[log] {message}")
        except CloudError as error:
            print(str(error), file=sys.stderr)
            return 1
    code, text = summarize(task)
    print(text)
    return code


if __name__ == "__main__":
    sys.exit(main())
