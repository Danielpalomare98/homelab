#!/usr/bin/env bash
# Renders the Nginx templates with the values from .env, installs them,
# checks the configuration with `nginx -t` and reloads Nginx.
# If the check fails, the previous configuration is restored.
#
# NGINX_DIR can be changed for testing (CI uses a temporary folder).
set -euo pipefail
# shellcheck source=../install/lib.sh
source "$(dirname "$0")/../install/lib.sh"
load_env

NGINX_DIR="${NGINX_DIR:-/etc/nginx}"
NGINX_TEST_CMD="${NGINX_TEST_CMD:-nginx -t}"
# shellcheck disable=SC2016  # literal names for envsubst, not expanded on purpose
VARS='${LAN_SERVER_NAME} ${TS_HOSTNAME} ${JELLYFIN_PORT} ${CERT_DIR}'
SITES=("jellyfin-lan")

# The HTTPS site is only enabled once the Tailscale certificate exists.
if [[ -f "${CERT_DIR}/${TS_HOSTNAME}.crt" && -f "${CERT_DIR}/${TS_HOSTNAME}.key" ]]; then
  SITES+=("jellyfin-tailscale")
else
  warn "No Tailscale certificate yet: only the LAN site (HTTP) is enabled."
fi

backup="$(mktemp -d)"
cp -a "$NGINX_DIR/sites-enabled" "$backup/" 2>/dev/null || true

restore() {
  warn "nginx -t failed: restoring the previous configuration."
  rm -rf "$NGINX_DIR/sites-enabled"
  cp -a "$backup/sites-enabled" "$NGINX_DIR/" 2>/dev/null || mkdir -p "$NGINX_DIR/sites-enabled"
  exit 1
}

install -d "$NGINX_DIR/conf.d" "$NGINX_DIR/snippets" \
           "$NGINX_DIR/sites-available" "$NGINX_DIR/sites-enabled"

cp "$REPO_DIR"/nginx/conf.d/*.conf   "$NGINX_DIR/conf.d/"
cp "$REPO_DIR"/nginx/snippets/*.conf "$NGINX_DIR/snippets/"

# Start from a clean list of enabled sites (removes Debian's "default" site too)
rm -f "$NGINX_DIR"/sites-enabled/*

for site in "${SITES[@]}"; do
  envsubst "$VARS" < "$REPO_DIR/nginx/sites-available/$site.conf.template" \
    > "$NGINX_DIR/sites-available/$site.conf"
  ln -sf "$NGINX_DIR/sites-available/$site.conf" "$NGINX_DIR/sites-enabled/$site.conf"
  ok "Enabled site: $site"
done

$NGINX_TEST_CMD || restore
rm -rf "$backup"

if systemctl is-active --quiet nginx 2>/dev/null; then
  systemctl reload nginx
  ok "Nginx reloaded"
fi
