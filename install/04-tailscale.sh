#!/usr/bin/env bash
# Step 4: remote access with Tailscale (WireGuard VPN) + HTTPS certificate.
# No ports are opened on the home router.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
require_root
load_env

if ! command -v tailscale >/dev/null 2>&1; then
  log "Installing Tailscale (official install script)..."
  curl -fsSL https://tailscale.com/install.sh | sh
fi

if ! tailscale status >/dev/null 2>&1; then
  log "Log in to Tailscale: open the link that appears below in your browser."
  tailscale up
fi
ok "Tailscale connected: $(tailscale ip -4 | head -n1)"

warn "Before continuing, in https://login.tailscale.com/admin/dns enable MagicDNS and HTTPS Certificates."
confirm "Done?" || die "Enable them and run this script again."

log "Requesting the HTTPS certificate for ${TS_HOSTNAME}..."
"$REPO_DIR/scripts/renew-cert.sh"

log "Installing a monthly timer to renew the certificate..."
# shellcheck disable=SC2016  # literal name for envsubst
envsubst '${REPO_DIR}' < "$REPO_DIR/systemd/tailscale-cert-renew.service" \
  > /etc/systemd/system/tailscale-cert-renew.service
cp "$REPO_DIR/systemd/tailscale-cert-renew.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now tailscale-cert-renew.timer

log "Redeploying Nginx with HTTPS..."
"$REPO_DIR/scripts/deploy-nginx.sh"
ok "Jellyfin available from anywhere (with Tailscale) at https://${TS_HOSTNAME}"
