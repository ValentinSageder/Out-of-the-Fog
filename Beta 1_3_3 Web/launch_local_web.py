#!/usr/bin/env python3
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
import os
import socket
import threading
import time
import subprocess
import random

ROOT = Path(__file__).resolve().parent

class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def log_message(self, format, *args):
        return


def find_free_port(start: int = 8060) -> int:
    port = start
    while True:
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try:
                sock.bind(("127.0.0.1", port))
                return port
            except OSError:
                port += 1


def choose_start_port() -> int:
    # Rotate launch origins to avoid sticky browser storage/cache from older web exports.
    return random.randint(18060, 18999)


def write_shortcuts(url: str) -> None:
    (ROOT / "OPEN_CURRENT_URL.command").write_text(
        "#!/usr/bin/env bash\nopen " + repr(url) + "\n", encoding="utf-8"
    )
    (ROOT / "OPEN_CURRENT_URL.command").chmod(0o755)

    (ROOT / "OPEN_CURRENT_URL.bat").write_text(
        "@echo off\r\n"
        "start \"\" \"" + url + "\"\r\n",
        encoding="utf-8",
    )


def copy_url_to_clipboard(url: str) -> None:
    if os.name == "nt":
        try:
            escaped_url = url.replace("^", "^^").replace("&", "^&").replace("|", "^|").replace("<", "^<").replace(">", "^>")
            subprocess.run(f'cmd /c echo {escaped_url}| clip', shell=True, check=False)
        except Exception:
            pass
        return

    try:
        subprocess.run(["bash", "-lc", f"printf %s {url!r} | pbcopy"], check=False)
    except Exception:
        pass


def open_in_browser(url: str) -> None:
    if os.name == "nt":
        subprocess.run(["cmd", "/c", "start", "", url], check=False)
        return

    subprocess.run(["open", url], check=False)


def main() -> None:
    port = find_free_port(choose_start_port())
    version_stamp = int(time.time())
    url = f"http://127.0.0.1:{port}/index.html?v={version_stamp}"
    (ROOT / "LOCAL_WEB_URL.txt").write_text(url + "\n", encoding="utf-8")
    write_shortcuts(url)

    server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()

    time.sleep(0.25)
    copy_url_to_clipboard(url)
    open_in_browser(url)

    print(f"The local web game is running here: {url}")
    print("Press Ctrl+C to stop the server.")
    try:
        while True:
            time.sleep(1)
    except KeyboardInterrupt:
        pass
    finally:
        server.shutdown()
        server.server_close()

if __name__ == '__main__':
    main()
