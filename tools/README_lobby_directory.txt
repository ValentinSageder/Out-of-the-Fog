Public Lobby Directory
======================

Start the directory server:

    python3 tools/lobby_directory_server.py --host 0.0.0.0 --port 8787

Start one public server for both the website and the server browser:

    python3 tools/lobby_directory_server.py --host 0.0.0.0 --port 8787 --web-root "Beta 1_3_3 Web"

What it does
- Desktop hosts can register a public server name plus a hidden join address.
- Web and desktop clients fetch the visible server list from /api/lobbies.
- The real join address is only resolved after a player selects a server.
- If `--web-root` is set, the same process also serves the web build, so players can open the site and join from the same public URL.

Deployment notes
- For global use, host this script on a public server.
- On the website, the game now uses the same public URL automatically.
- On the desktop build, enter the same public URL into the `Server Directory URL` field before hosting.
- If your web build is served over HTTPS, the directory should also be served over HTTPS.
- Hidden means hidden in the server browser UI and listing response. Clients still need the join address internally once they connect.
- The server exposes `GET /health` for host health checks.
- The server can read `PORT`, `PUBLIC_WEB_PORT`, `PUBLIC_WEB_HOST`, and `PUBLIC_WEB_ROOT` from environment variables.
