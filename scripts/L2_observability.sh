#!/usr/bin/env bash
# L2_observability.sh — STUB (v0.2).
# Subirá Prometheus + Grafana + node_exporter + cAdvisor atrás do Traefik.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"

STEP_ID="L2_observability"

step_up() {
    err "L2 observability ainda não implementado (roadmap v0.2)."
    err "Por enquanto use L1. Acompanhe: https://github.com/fredericosanntana/unicorn-vps"
    exit 64
}
step_verify() { exit 64; }
step_down() { log "nada a reverter (stub)"; }

dispatch "$STEP_ID" "${1:-up}"
