#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
APP="$SCRIPT_DIR/socks5_proxy.py"
RUN_DIR="$SCRIPT_DIR/runtime"
PID_FILE="$RUN_DIR/proxy.pid"
PORT="${PROXY_PORT:-1080}"

is_proxy_pid() {
    local pid="$1"
    local cmdline="/proc/$pid/cmdline"
    [[ -r "$cmdline" ]] || return 1
    tr '\0' '\n' < "$cmdline" 2>/dev/null | grep -Fxq -- "$APP"
}

declare -A targets=()

if [[ -f "$PID_FILE" ]]; then
    old_pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [[ "$old_pid" =~ ^[0-9]+$ ]] && is_proxy_pid "$old_pid"; then
        targets["$old_pid"]=1
    fi
fi

for proc_dir in /proc/[0-9]*; do
    pid="${proc_dir##*/}"
    if is_proxy_pid "$pid"; then
        targets["$pid"]=1
    fi
done

if ((${#targets[@]} == 0)); then
    rm -f "$PID_FILE"
    echo "No proxy process is running."
else
    for pid in "${!targets[@]}"; do
        kill -TERM "$pid" 2>/dev/null || true
    done

    for _ in {1..50}; do
        alive=0
        for pid in "${!targets[@]}"; do
            if kill -0 "$pid" 2>/dev/null; then
                alive=1
                break
            fi
        done
        ((alive == 0)) && break
        sleep 0.1
    done

    for pid in "${!targets[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then
            kill -KILL "$pid" 2>/dev/null || true
        fi
    done

    rm -f "$PID_FILE"
    echo "Proxy process stopped."
fi

if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq "[:.]${PORT}$"; then
    echo "Port $PORT is still in use by another process:" >&2
    ss -ltnp 2>/dev/null | grep -E "[:.]${PORT}[[:space:]]" >&2 || true
    exit 1
fi

echo "Port $PORT is closed."
