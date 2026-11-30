#!/usr/bin/env bash
set -u

echo "== azure-clash server doctor =="
echo "user=$(id -un)"
echo "arch=$(uname -m)"
echo "os=$(grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release | tr '\n' ' ')"
command -v python3 >/dev/null 2>&1 && echo "python3=ok" || echo "python3=missing"
command -v curl >/dev/null 2>&1 && echo "curl=ok" || echo "curl=missing"

if ss -ltn 2>/dev/null | awk 'NR > 1 {print $4}' | grep -Eq '[:.]1080$'; then
    echo "port_1080=listening"
else
    echo "port_1080=closed"
fi

if pgrep -af 'socks5_proxy.py' >/dev/null 2>&1; then
    echo "proxy_process=running"
    pgrep -af 'socks5_proxy.py'
else
    echo "proxy_process=missing"
fi

echo "uptime=$(uptime -p 2>/dev/null || echo unknown)"
free -m 2>/dev/null | awk '/^Mem:/ {printf "mem_used_mb=%s mem_total_mb=%s\n", $3, $2}'
