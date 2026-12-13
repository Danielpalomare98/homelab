#!/usr/bin/env bash
# Shared helpers for the install scripts. Not meant to be run directly.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export REPO_DIR

log()  { printf '\033[1;34m[homelab]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[  ok   ]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[ warn  ]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[ error ]\033[0m %s\n' "$*" >&2; exit 1; }

require_root() {
  [[ $EUID -eq 0 ]] || die "Run this script with sudo."
}

load_env() {
  local env_file="$REPO_DIR/.env"
  [[ -f "$env_file" ]] || die "Missing .env. Create it with: cp .env.example .env"
  set -a
  # shellcheck source=/dev/null
  source "$env_file"
  set +a
  : "${LAN_SUBNET:?LAN_SUBNET is not set in .env}"
  : "${LAN_SERVER_NAME:?LAN_SERVER_NAME is not set in .env}"
  : "${TS_HOSTNAME:?TS_HOSTNAME is not set in .env}"
  : "${JELLYFIN_PORT:=8096}"
  : "${CERT_DIR:=/etc/ssl/tailscale}"
  : "${ALLOW_RDP:=true}"
  export JELLYFIN_PORT CERT_DIR ALLOW_RDP
}

confirm() {
  local answer
  read -r -p "$1 [y/N] " answer
  [[ "$answer" =~ ^[YySs]$ ]]
}
