#!/usr/bin/env bash
# Step 1: base system - updates, basic tools, firewall and automatic security updates.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
require_root
load_env

log "Updating packages..."
apt-get update
apt-get -y upgrade

log "Installing basic tools..."
apt-get install -y curl gnupg ca-certificates ufw unattended-upgrades gettext-base jq

log "Enabling automatic security updates..."
dpkg-reconfigure -f noninteractive unattended-upgrades
ok "unattended-upgrades enabled"

log "Configuring the firewall (ufw)..."
# Rules are added BEFORE enabling ufw so the current SSH session is not cut.
ufw default deny incoming
ufw default allow outgoing

# SSH only from the home network and from Tailscale
ufw allow from "$LAN_SUBNET" to any port 22 proto tcp comment 'SSH from LAN'

# Web (Nginx) from the home network
ufw allow from "$LAN_SUBNET" to any port 80 proto tcp comment 'HTTP from LAN'
ufw allow from "$LAN_SUBNET" to any port 443 proto tcp comment 'HTTPS from LAN'

if [[ "$ALLOW_RDP" == "true" ]]; then
  ufw allow from "$LAN_SUBNET" to any port 3389 proto tcp comment 'RDP from LAN'
fi

# Everything that arrives through the Tailscale VPN interface is trusted
ufw allow in on tailscale0 comment 'Tailscale VPN'

# Jellyfin (8096) is NOT opened: it is only reachable through Nginx.

ufw --force enable
ufw status verbose
ok "Base system ready"
