#!/usr/bin/env python3
import argparse
import json
import mimetypes
import os
from pathlib import Path
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote, urlparse

LOBBY_TTL_SECONDS = 45
_lobbies = {}
_lock = threading.Lock()
WEB_ROOT = None


def _cleanup_locked() -> None:
    now = time.time()
    expired_ids = [lobby_id for lobby_id, entry in _lobbies.items() if now - entry["updated_at"] > LOBBY_TTL_SECONDS]
    for lobby_id in expired_ids:
        _lobbies.pop(lobby_id, None)


class LobbyDirectoryHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, format_str, *args):
        return

    def _send_json(self, status_code: int, payload: dict) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.end_headers()
        self.wfile.write(body)

    def _send_file(self, path: Path) -> None:
        body = path.read_bytes()
        content_type, _ = mimetypes.guess_type(str(path))
        self.send_response(200)
        self.send_header("Content-Type", content_type or "application/octet-stream")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _try_serve_static(self, parsed) -> bool:
        if WEB_ROOT is None:
            return False
        requested_path = unquote(parsed.path)
        if requested_path == "/":
            target = WEB_ROOT / "index.html"
        else:
            relative = requested_path.lstrip("/")
            target = (WEB_ROOT / relative).resolve()
            if target.is_dir():
                target = target / "index.html"
        try:
            target.relative_to(WEB_ROOT)
        except ValueError:
            self._send_json(403, {"ok": False, "error": "Forbidden path."})
            return True
        if target.is_file():
            self._send_file(target)
            return True
        return False

    def _read_json(self) -> dict:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length > 0 else b"{}"
        if not raw:
            return {}
        return json.loads(raw.decode("utf-8"))

    def do_OPTIONS(self) -> None:
        self._send_json(200, {"ok": True})

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/health":
            self._send_json(200, {"ok": True, "status": "healthy"})
            return

        if parsed.path == "/api/lobbies":
            with _lock:
                _cleanup_locked()
                lobbies = [
                    {
                        "id": lobby_id,
                        "display_name": entry["display_name"],
                        "host_name": entry["host_name"],
                        "player_count": entry.get("player_count", 1),
                    }
                    for lobby_id, entry in sorted(
                        _lobbies.items(), key=lambda item: item[1]["updated_at"], reverse=True
                    )
                ]
            self._send_json(200, {"ok": True, "lobbies": lobbies})
            return

        if parsed.path.startswith("/api/lobbies/"):
            lobby_id = parsed.path.split("/api/lobbies/", 1)[1].strip()
            with _lock:
                _cleanup_locked()
                entry = _lobbies.get(lobby_id)
            if entry is None:
                self._send_json(404, {"ok": False, "error": "Lobby not found."})
                return
            self._send_json(200, {"ok": True, "id": lobby_id, "join_url": entry["join_url"]})
            return

        if self._try_serve_static(parsed):
            return

        self._send_json(404, {"ok": False, "error": "Unknown endpoint."})

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        try:
            payload = self._read_json()
        except json.JSONDecodeError:
            self._send_json(400, {"ok": False, "error": "Invalid JSON."})
            return

        if parsed.path == "/api/register":
            display_name = str(payload.get("display_name", "")).strip()[:40]
            host_name = str(payload.get("host_name", "")).strip()[:24]
            join_url = str(payload.get("join_url", "")).strip()
            if not display_name or not join_url:
                self._send_json(400, {"ok": False, "error": "display_name and join_url are required."})
                return
            lobby_id = uuid.uuid4().hex
            token = uuid.uuid4().hex
            with _lock:
                _cleanup_locked()
                _lobbies[lobby_id] = {
                    "display_name": display_name,
                    "host_name": host_name or "Host",
                    "join_url": join_url,
                    "token": token,
                    "updated_at": time.time(),
                    "player_count": max(1, int(payload.get("player_count", 1))),
                }
            self._send_json(200, {"ok": True, "id": lobby_id, "token": token})
            return

        if parsed.path == "/api/heartbeat":
            lobby_id = str(payload.get("id", "")).strip()
            token = str(payload.get("token", "")).strip()
            with _lock:
                _cleanup_locked()
                entry = _lobbies.get(lobby_id)
                if entry is None or entry.get("token") != token:
                    self._send_json(404, {"ok": False, "error": "Lobby not found."})
                    return
                entry["updated_at"] = time.time()
                if "player_count" in payload:
                    entry["player_count"] = max(1, int(payload.get("player_count", 1)))
            self._send_json(200, {"ok": True})
            return

        if parsed.path == "/api/unregister":
            lobby_id = str(payload.get("id", "")).strip()
            token = str(payload.get("token", "")).strip()
            removed = False
            with _lock:
                entry = _lobbies.get(lobby_id)
                if entry is not None and entry.get("token") == token:
                    _lobbies.pop(lobby_id, None)
                    removed = True
            self._send_json(200, {"ok": True, "removed": removed})
            return

        self._send_json(404, {"ok": False, "error": "Unknown endpoint."})


def main() -> None:
    parser = argparse.ArgumentParser(description="Simple public lobby directory for the Godot web/desktop game.")
    parser.add_argument("--host", default=os.environ.get("PUBLIC_WEB_HOST", "0.0.0.0"), help="Bind host. Default: PUBLIC_WEB_HOST or 0.0.0.0")
    parser.add_argument("--port", type=int, default=int(os.environ.get("PORT", os.environ.get("PUBLIC_WEB_PORT", "8787"))), help="Bind port. Default: PORT, PUBLIC_WEB_PORT or 8787")
    parser.add_argument("--web-root", default=os.environ.get("PUBLIC_WEB_ROOT", ""), help="Optional folder to serve as the public web game, e.g. 'Beta 1_3_3 Web'")
    args = parser.parse_args()

    global WEB_ROOT
    if args.web_root:
        WEB_ROOT = Path(args.web_root).resolve()
        if not WEB_ROOT.is_dir():
            raise SystemExit(f"Web root not found: {WEB_ROOT}")

    server = ThreadingHTTPServer((args.host, args.port), LobbyDirectoryHandler)
    print(f"Lobby directory listening on http://{args.host}:{args.port}")
    if WEB_ROOT is not None:
        print(f"Serving web files from {WEB_ROOT}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
