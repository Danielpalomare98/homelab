#!/usr/bin/env bash
# Step 3: Nginx as reverse proxy in front of Jellyfin. Replaces Apache.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
require_root
load_env

# Apache and Nginx cannot both listen on port 80.
if systemctl is-active --quiet apache2 2>/dev/null; then
  warn "Apache is running and uses port 80."
  if confirm "Stop and disable Apache? (it is NOT uninstalled, its config is kept)"; then
    systemctl disable --now apache2
    ok "Apache stopped and disabled (re-enable with: sudo systemctl enable --now apache2)"
  else
    die "Nginx needs port 80. Stop Apache or move it to another port, then run this again."
  fi
fi

log "Installing Nginx..."
apt-get install -y nginx

log "Deploying the Nginx configuration..."
"$REPO_DIR/scripts/deploy-nginx.sh"

systemctl enable --now nginx
ok "Nginx is serving Jellyfin at http://${LAN_SERVER_NAME}"
