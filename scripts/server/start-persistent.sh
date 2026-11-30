#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
APP="$SCRIPT_DIR/socks5_proxy.py"
RUN_DIR="$SCRIPT_DIR/runtime"
LOG_DIR="$SCRIPT_DIR/logs"
PID_FILE="$RUN_DIR/proxy.pid"
LOG_FILE="$LOG_DIR/proxy.log"
PORT="${PROXY_PORT:-1080}"

if [[ ! "$PORT" =~ ^[0-9]+$ ]] || ((PORT < 1 || PORT > 65535)); then
    echo "Invalid PROXY_PORT: $PORT" >&2
    exit 1
fi

if [[ ! -r "$APP" ]]; then
    echo "Missing proxy program: $APP" >&2
    exit 1
fi

umask 077
mkdir -p "$RUN_DIR" "$LOG_DIR"

if [[ -f "$PID_FILE" ]]; then
    old_pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [[ "$old_pid" =~ ^[0-9]+$ ]] && kill -0 "$old_pid" 2>/dev/null; then
        echo "Proxy is already running with PID $old_pid."
        exit 0
    fi
    rm -f "$PID_FILE"
fi

if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq "[:.]${PORT}$"; then
    echo "Port $PORT is already in use." >&2
    exit 1
fi

: > "$LOG_FILE"
nohup python3 "$APP" \
    --host 127.0.0.1 \
    --port "$PORT" \
    --pid-file "$PID_FILE" \
    >> "$LOG_FILE" 2>&1 < /dev/null &
pid=$!

for _ in {1..30}; do
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "Proxy failed to start. Recent log output:" >&2
        tail -n 20 "$LOG_FILE" >&2 || true
        exit 1
    fi
    if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq "[:.]${PORT}$"; then
        echo "Persistent proxy started with PID $pid on 127.0.0.1:$PORT"
        echo "Log: $LOG_FILE"
        exit 0
    fi
    sleep 0.2
done

echo "Proxy process exists, but port $PORT did not open. Check $LOG_FILE" >&2
exit 1
