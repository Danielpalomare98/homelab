#!/usr/bin/env bash
# Step 2: Jellyfin media server from the official Jellyfin APT repository.
# If Jellyfin is already installed, it is left as it is.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
require_root
load_env

if dpkg -s jellyfin >/dev/null 2>&1; then
  ok "Jellyfin is already installed: $(dpkg-query -W -f='${Version}' jellyfin)"
else
  log "Adding the official Jellyfin repository..."
  install -d -m 0755 /etc/apt/keyrings
  curl -fsSL https://repo.jellyfin.org/jellyfin_team.gpg.key \
    | gpg --dearmor --yes -o /etc/apt/keyrings/jellyfin.gpg

  # shellcheck source=/dev/null
  . /etc/os-release
  cat > /etc/apt/sources.list.d/jellyfin.sources <<EOF
Types: deb
URIs: https://repo.jellyfin.org/${ID}
Suites: ${VERSION_CODENAME}
Components: main
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/jellyfin.gpg
EOF

  apt-get update
  apt-get install -y jellyfin
  ok "Jellyfin installed"
fi

systemctl enable --now jellyfin
ok "Jellyfin service is running on port ${JELLYFIN_PORT} (local only, behind Nginx)"
