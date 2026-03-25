Web export quick start
======================

Files
- index.html is the main web entry page.
- index.js, index.pck, index.wasm and the index audio/icon files are required for hosting.
- Open Web Game.command starts a local test server on macOS.
- Open Web Game.bat starts the same local test server on Windows.
- serve_web.sh starts the same local server manually.

Local testing on macOS
1. Double-click Open Web Game.command
2. Your browser opens the exact local URL, for example http://127.0.0.1:8060/index.html
3. The exact URL is also copied to the clipboard and saved as LOCAL_WEB_URL.txt in this folder

Local testing on Windows
1. Double-click Open Web Game.bat
2. Your browser opens the exact local URL, for example http://127.0.0.1:8060/index.html
3. The exact URL is also saved as LOCAL_WEB_URL.txt in this folder
4. If Python 3 is missing, the launcher tells you that clearly

Manual local fallback
1. Open Terminal in this folder.
2. Run: ./serve_web.sh
3. Open: http://127.0.0.1:8060/index.html

Global website + lobby browser
1. Host this folder on a public website.
2. Run the public directory server with: python3 tools/lobby_directory_server.py --host 0.0.0.0 --port 8787 --web-root "Beta 1_3_3 Web"
3. Give friends the public website URL, not the local files.
4. In the desktop game, set Server Directory URL to the same public website URL before hosting a lobby.

Deploy shortcuts
- For a local public-style test from the repo root: `./tools/run_public_web_and_directory.sh`
- For container hosting: use the root `Dockerfile`
- For Render: use the root `render.yaml`
