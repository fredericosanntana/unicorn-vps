#!/usr/bin/env bash
# L3_backups_restic.sh — STUB (v0.3).
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
STEP_ID="L3_backups_restic"
step_up() { err "L3 restic backups ainda não implementado (roadmap v0.3)."; exit 64; }
step_verify() { exit 64; }
step_down() { log "nada a reverter (stub)"; }
dispatch "$STEP_ID" "${1:-up}"
