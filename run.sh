#!/bin/bash
# Serve the built app (dist/) locally.
# Can be started from any directory; always finds the project root.
set -u

PORT="${PORT:-8080}"
BIND="${BIND:-127.0.0.1}"   # change to 0.0.0.0 only if you need LAN access

cd "$(dirname "$0")" || exit 1
PIDFILE="dist/server.pid"

# Refuse to start if the port is busy, even if the PID file was lost
if lsof -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "Port $PORT is already in use by another process." >&2
    exit 1
fi

if [ -f "$PIDFILE" ]; then
    PID=$(cat "$PIDFILE")
    if kill -0 "$PID" 2>/dev/null; then
        echo "Server is already running (PID: $PID)"
        exit 1
    fi
    echo "Stale PID file found, removing."
    rm -f "$PIDFILE"
fi

cd dist || { echo "dist/ not found - run 'pnpm build' first." >&2; exit 1; }

# Try v4 then v6 (first free address wins), same as http.server's default dual-stack
python3 -m http.server "$PORT" --bind "$BIND" &
SERVER_PID=$!

echo "$SERVER_PID" > server.pid
echo "Starting server on http://$BIND:$PORT ... (PID: $SERVER_PID, logs below)"

cleanup() {
    kill "$SERVER_PID" 2>/dev/null
    rm -f server.pid
    exit 0
}
trap cleanup SIGHUP SIGINT SIGTERM EXIT

# Stay alive while the server runs; this is what makes the PID file truthy
wait "$SERVER_PID"
