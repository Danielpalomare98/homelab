#!/usr/bin/env bash
# Runs every install step in order. Each step can also be run on its own.
set -euo pipefail
cd "$(dirname "$0")"

for step in install/0*.sh; do
  echo
  echo "=============================="
  echo " Running $step"
  echo "=============================="
  bash "$step"
done

echo
bash scripts/healthcheck.sh
