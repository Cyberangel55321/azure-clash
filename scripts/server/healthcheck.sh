#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PID_FILE="$SCRIPT_DIR/runtime/proxy.pid"

printf "proxy_pid="
if [[ -r "$PID_FILE" ]]; then
    cat "$PID_FILE"
else
    printf "none"
fi
printf "\n"

if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq "[:.]1080$"; then
    printf "proxy_port=1\n"
else
    printf "proxy_port=0\n"
fi

printf "uptime="
uptime -p 2>/dev/null || printf "unknown"
printf "\n"

free -m 2>/dev/null | awk '/^Mem:/ {printf "mem_used_mb=%s\nmem_total_mb=%s\n", $3, $2}'
