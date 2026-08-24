Original prompt: make the web build work reliably so opening the web version actually launches the game and players can join lobbies from a hosted website.

- 2026-03-18: Investigating web launch issues in `Beta 1_3_3 Web`.
- Found two mixed export sets in the same folder: `index.*` and `Beta 1_3_3.*`.
- Current likely cause of launch hangs: custom `index.html` shell paired with stale `index.*` files while newer `Beta 1_3_3.*` export also exists.
- Plan: unify on one consistent export set, keep `index.*` as canonical public names, and reuse Godot's generated startup flow with threads disabled.
- 2026-03-18: Fixed the actual export preset mismatch. Root `export_presets.cfg` had Web export still set to `variant/thread_support=true` and `ensure_cross_origin_isolation_headers=true` with output `Beta 1_3_3.html`.
- Updated Web preset to export directly to `Beta 1_3_3 Web/index.html` with threads disabled.
- Re-exported the web build so `Beta 1_3_3 Web/index.*` is now a real non-threaded Godot export.
- Verified generated `index.html` contains `GODOT_THREADS_ENABLED = false` and `ensureCrossOriginIsolationHeaders = false`.
- Verified generated `index.js` no longer contains `shared:true` WebAssembly memory setup.
- Verified local server responses return HTTP 200 for `index.html`, `index.js`, `index.pck`, and `index.wasm`.
- Remaining likely manual test: open the local launcher again and confirm the build now gets past the loading overlay in the browser.
- 2026-03-18: Added public deploy scaffolding so the game can be hosted from a normal public URL.
- Added `Dockerfile`, `.dockerignore`, `Procfile`, and `render.yaml`.
- Added `/health` endpoint and env-var support to `tools/lobby_directory_server.py`.
- Updated deploy docs in `Beta 1_3_3 Web/DEPLOY_ONLINE.txt`, `Beta 1_3_3 Web/README_WEB.txt`, and `tools/README_lobby_directory.txt`.
- 2026-03-19: Added Windows local-launch support for the web build.
- `launch_local_web.py` now creates both `OPEN_CURRENT_URL.command` and `OPEN_CURRENT_URL.bat`, and opens the browser on macOS and Windows.
- Added `Beta 1_3_3 Web/Open Web Game.bat` as the Windows double-click launcher.
