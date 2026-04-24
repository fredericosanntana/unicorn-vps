#!/usr/bin/env bash
# L3_ai_mcp.sh — STUB (v0.3).
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
STEP_ID="L3_ai_mcp"
step_up() { err "L3 AI/MCP ainda não implementado (roadmap v0.3)."; exit 64; }
step_verify() { exit 64; }
step_down() { log "nada a reverter (stub)"; }
dispatch "$STEP_ID" "${1:-up}"
