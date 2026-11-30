#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
APP="$SCRIPT_DIR/socks5_proxy.py"
RUN_DIR="$SCRIPT_DIR/runtime"
PID_FILE="$RUN_DIR/proxy.pid"
PORT="${PROXY_PORT:-1080}"

if [[ ! "$PORT" =~ ^[0-9]+$ ]] || ((PORT < 1 || PORT > 65535)); then
    echo "Invalid PROXY_PORT: $PORT" >&2
    exit 1
fi

if [[ ! -r "$APP" ]]; then
    echo "Missing proxy program: $APP" >&2
    exit 1
fi

if [[ ! -t 0 ]]; then
    echo "Use an interactive SSH session or 'ssh -t' so this process stops when SSH exits." >&2
    exit 1
fi

mkdir -p "$RUN_DIR"

if [[ -f "$PID_FILE" ]]; then
    old_pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [[ "$old_pid" =~ ^[0-9]+$ ]] && kill -0 "$old_pid" 2>/dev/null; then
        echo "Proxy is already running with PID $old_pid." >&2
        exit 1
    fi
    rm -f "$PID_FILE"
fi

if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq "[:.]${PORT}$"; then
    echo "Port $PORT is already in use." >&2
    exit 1
fi

echo "Starting foreground SOCKS5 proxy on 127.0.0.1:$PORT"
echo "Close this SSH session, press Ctrl+C, or run stop-proxy.sh to stop it."
exec python3 "$APP" --host 127.0.0.1 --port "$PORT" --pid-file "$PID_FILE"
