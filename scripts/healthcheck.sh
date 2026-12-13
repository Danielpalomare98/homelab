#!/usr/bin/env bash
# Quick status of the homelab. Exits with code 1 if something important fails,
# so it can be used from cron or a monitoring tool.
set -uo pipefail
# shellcheck source=../install/lib.sh
source "$(dirname "$0")/../install/lib.sh"
load_env

failures=0
check() {  # check "<description>" <command...>
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    printf '  \033[32m✔\033[0m %s\n' "$name"
  else
    printf '  \033[31m✘\033[0m %s\n' "$name"
    failures=$((failures + 1))
  fi
}

echo "Services"
check "nginx running"        systemctl is-active --quiet nginx
check "jellyfin running"     systemctl is-active --quiet jellyfin
check "tailscale connected"  tailscale status

echo "Endpoints"
check "Jellyfin /health = Healthy" \
  bash -c "curl -fsS --max-time 5 http://127.0.0.1:${JELLYFIN_PORT}/health | grep -q Healthy"
check "Nginx proxy (LAN, HTTP)" \
  curl -fsS --max-time 5 -o /dev/null -H "Host: ${LAN_SERVER_NAME}" http://127.0.0.1/health
if ss -ltn | grep -q ':443 '; then
  check "Nginx proxy (Tailscale, HTTPS)" \
    curl -fsS --max-time 5 -o /dev/null --resolve "${TS_HOSTNAME}:443:127.0.0.1" "https://${TS_HOSTNAME}/health"
else
  echo "  - HTTPS not configured yet (run install/04-tailscale.sh)"
fi

echo "System"
temp_file=/sys/class/thermal/thermal_zone0/temp
if [[ -r $temp_file ]]; then
  printf '  CPU temperature: %s °C\n' "$(( $(cat "$temp_file") / 1000 ))"
fi
printf '  Disk used (/):   %s\n' "$(df -h / | awk 'NR==2 {print $5}')"
printf '  Memory used:     %s\n' "$(free -h | awk '/Mem:/ {print $3 " / " $2}')"
printf '  Uptime:          %s\n' "$(uptime -p)"

echo
if (( failures > 0 )); then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All checks passed."
