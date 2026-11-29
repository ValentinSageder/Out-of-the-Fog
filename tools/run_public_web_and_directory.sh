#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WEB_ROOT="${1:-$ROOT_DIR/Beta 1_3_3 Web}"
HOST="${PUBLIC_WEB_HOST:-0.0.0.0}"
PORT="${PUBLIC_WEB_PORT:-8787}"
cd "$ROOT_DIR"
python3 tools/lobby_directory_server.py --host "$HOST" --port "$PORT" --web-root "$WEB_ROOT"
