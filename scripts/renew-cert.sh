#!/usr/bin/env bash
# Gets (or renews) the HTTPS certificate that Tailscale issues for the Pi
# and reloads Nginx. Run monthly by tailscale-cert-renew.timer.
set -euo pipefail
# shellcheck source=../install/lib.sh
source "$(dirname "$0")/../install/lib.sh"
require_root
load_env

install -d -m 0750 "$CERT_DIR"
tailscale cert \
  --cert-file "${CERT_DIR}/${TS_HOSTNAME}.crt" \
  --key-file  "${CERT_DIR}/${TS_HOSTNAME}.key" \
  "$TS_HOSTNAME"
chmod 0600 "${CERT_DIR}/${TS_HOSTNAME}.key"
ok "Certificate saved in ${CERT_DIR}"

if systemctl is-active --quiet nginx; then
  nginx -t && systemctl reload nginx
  ok "Nginx reloaded with the new certificate"
fi
