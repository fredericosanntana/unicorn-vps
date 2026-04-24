#!/usr/bin/env bash
# L2_portainer.sh — STUB (v0.2).
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
STEP_ID="L2_portainer"
step_up() { err "L2 portainer ainda não implementado (roadmap v0.2)."; exit 64; }
step_verify() { exit 64; }
step_down() { log "nada a reverter (stub)"; }
dispatch "$STEP_ID" "${1:-up}"
