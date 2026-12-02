"""Upload image pieces through the Open Cloud Assets API (beta endpoints).

    POST https://apis.roblox.com/assets/v1/assets      multipart: request (JSON) + fileContent
    GET  https://apis.roblox.com/assets/v1/operations/{id}  until done -> response.assetId

Checked against Roblox/creator-docs (cloud/guides/usage-assets.md and
reference/cloud/assets/v1.json, commit 70a0110, 2026-10-17): the API key
needs the assets API with Read and Write; Create Asset is limited to 120
requests per minute per key owner; images must be under 8000x8000 and 20 MB;
the documented image example uses assetType "Decal".

The key is read from ROBLOX_API_KEY, sent only in the x-api-key header, and
never printed or written. Uploading publishes the image to Roblox moderation;
the default is a dry run that only lists what would be sent.
"""

from __future__ import annotations

import json
import mimetypes
import os
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Callable, Optional

API = "https://apis.roblox.com/assets/v1"
IMAGE_TYPES = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".bmp": "image/bmp", ".tga": "image/tga"}

Transport = Callable[[str, str, dict, Optional[bytes]], tuple[int, dict, bytes]]


def urllib_transport(method: str, url: str, headers: dict, body: Optional[bytes]) -> tuple[int, dict, bytes]:
    request = urllib.request.Request(url, data=body, method=method)
    for name, value in headers.items():
        request.add_unredirected_header(name, value)
    try:
        with urllib.request.urlopen(request, timeout=120) as response:  # noqa: S310 (fixed https host)
            return response.status, dict(response.headers), response.read()
    except urllib.error.HTTPError as error:
        return error.code, dict(error.headers or {}), error.read()


class UploadError(RuntimeError):
    pass


def multipart(fields: dict[str, tuple[str | None, str, bytes]]) -> tuple[bytes, str]:
    """fields: name -> (filename or None, content type, bytes)."""
    boundary = "rodexbot-" + uuid.uuid4().hex
    parts = []
    for name, (filename, content_type, data) in fields.items():
        disposition = f'form-data; name="{name}"' + (f'; filename="{filename}"' if filename else "")
        parts.append(f"--{boundary}\r\nContent-Disposition: {disposition}\r\nContent-Type: {content_type}\r\n\r\n".encode())
        parts.append(data)
        parts.append(b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={boundary}"


def creator_from(user_id: str | None, group_id: str | None) -> dict:
    if bool(user_id) == bool(group_id):
        raise UploadError("set exactly one of --user-id / ROBLOX_CREATOR_USER_ID or --group-id / ROBLOX_CREATOR_GROUP_ID")
    return {"userId": str(user_id)} if user_id else {"groupId": str(group_id)}


def request_json(path: Path, creator: dict, display_name: str | None = None, description: str = "") -> dict:
    return {
        "assetType": "Decal",
        "displayName": display_name or path.stem,
        "description": description[:1000],
        "creationContext": {"creator": creator},
    }


class AssetUploader:
    def __init__(self, api_key: str, creator: dict, transport: Transport = urllib_transport,
                 sleep: Callable[[float], None] = time.sleep):
        if not api_key:
            raise UploadError("ROBLOX_API_KEY is not set")
        self._key = api_key
        self.creator = creator
        self.transport = transport
        self.sleep = sleep

    def _send(self, method: str, url: str, body: bytes | None = None, content_type: str | None = None) -> dict:
        headers = {"x-api-key": self._key}
        if content_type:
            headers["Content-Type"] = content_type
        for attempt in range(6):
            status, response_headers, payload = self.transport(method, url, headers, body)
            if status == 429 or status >= 500:
                retry = response_headers.get("x-ratelimit-reset") or response_headers.get("Retry-After")
                self.sleep(min(float(retry), 60.0) if retry else 2 ** attempt)
                continue
            if status >= 400:
                raise UploadError(f"{method} {url} -> HTTP {status}")
            return json.loads(payload or b"{}")
        raise UploadError(f"{method} {url} kept failing with HTTP {status}")

    def upload(self, path: Path, display_name: str | None = None, description: str = "",
               poll_seconds: float = 120, interval: float = 2) -> dict:
        path = Path(path)
        content_type = IMAGE_TYPES.get(path.suffix.lower()) or mimetypes.guess_type(path.name)[0]
        if content_type not in IMAGE_TYPES.values():
            raise UploadError(f"{path.name}: unsupported image type; use png, jpeg, bmp or tga")
        if path.stat().st_size > 20 * 1024 * 1024:
            raise UploadError(f"{path.name}: larger than the 20 MB Open Cloud limit")
        body, form_type = multipart({
            "request": (None, "application/json", json.dumps(request_json(path, self.creator, display_name, description)).encode()),
            "fileContent": (path.name, content_type, path.read_bytes()),
        })
        operation = self._send("POST", f"{API}/assets", body, form_type)
        operation_path = operation.get("path", "")
        if not operation_path.startswith("operations/"):
            raise UploadError(f"unexpected create response: {json.dumps(operation)[:300]}")
        waited = 0.0
        while True:
            result = self._send("GET", f"{API}/{operation_path}")
            if result.get("done"):
                break
            if waited >= poll_seconds:
                return {"file": path.name, "operation": operation_path, "done": False}
            self.sleep(interval)
            waited += interval
        if result.get("error"):
            raise UploadError(f"{path.name}: {json.dumps(result['error'])[:300]}")
        response = result.get("response", {})
        moderation = response.get("moderationResult", {}).get("moderationState")
        return {"file": path.name, "assetId": response.get("assetId"), "assetType": response.get("assetType"),
                "moderation": moderation, "done": True}


def plan(paths: list[Path], creator: dict) -> list[dict]:
    """What a real run would send, without the key or file bytes."""
    rows = []
    for path in paths:
        path = Path(path)
        rows.append({"method": "POST", "url": f"{API}/assets", "headers": {"x-api-key": "<ROBLOX_API_KEY>"},
                     "request": request_json(path, creator), "fileContent": f"{path.name} ({path.stat().st_size} bytes)"})
    return rows


def update_manifest(manifest_path: Path, results: list[dict]) -> dict:
    """Records asset ids in a pieces manifest and returns StyleKit asset tokens."""
    manifest = json.loads(Path(manifest_path).read_text())
    tokens = {}
    by_file = {r["file"]: r for r in results if r.get("assetId")}
    for name, piece in manifest.get("pieces", {}).items():
        result = by_file.get(piece["file"])
        if result:
            piece["assetId"] = result["assetId"]
            piece["moderation"] = result.get("moderation")
        if piece.get("assetId"):
            tokens[name] = f"rbxassetid://{piece['assetId']}"
    manifest["tokens"] = {"asset": tokens}
    Path(manifest_path).write_text(json.dumps(manifest, indent=2) + "\n")
    return manifest["tokens"]


def env_creator() -> tuple[str | None, str | None]:
    return os.environ.get("ROBLOX_CREATOR_USER_ID"), os.environ.get("ROBLOX_CREATOR_GROUP_ID")
