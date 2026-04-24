#!/usr/bin/env bash
# 40_ufw.sh — firewall UFW default-deny; abre SSH, HTTP, HTTPS.
# CRÍTICO: adiciona regras ANTES de habilitar UFW (nunca se tranca fora).
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="40_ufw"
load_config
SSH_PORT="${UNICORN_SSH_PORT:-22}"

step_up() {
    pkg_ensure ufw

    # Default policies
    ufw default deny incoming >/dev/null
    ufw default allow outgoing >/dev/null
    ufw default deny routed >/dev/null 2>&1 || true

    # Regras essenciais (idempotente)
    ufw allow "${SSH_PORT}/tcp" comment 'SSH (unicorn)' >/dev/null
    ufw allow 80/tcp comment 'HTTP (unicorn)' >/dev/null
    ufw allow 443/tcp comment 'HTTPS (unicorn)' >/dev/null

    # Ativar (noop se já ativo)
    if ! ufw status | grep -q 'Status: active'; then
        # --force evita prompt "Proceed with operation (y|n)?"
        ufw --force enable
    fi

    # Habilitar no boot
    svc_ensure ufw enabled

    log "UFW ativo"
    ufw status numbered
}

step_verify() {
    systemctl is-active --quiet ufw || die "ufw não ativo"
    ufw status | grep -q 'Status: active' || die "ufw inativo"
    ufw status | grep -qE "^${SSH_PORT}/tcp\s+ALLOW" || die "regra SSH ausente"
    ufw status | grep -qE '^80/tcp\s+ALLOW' || die "regra HTTP ausente"
    ufw status | grep -qE '^443/tcp\s+ALLOW' || die "regra HTTPS ausente"
    log "UFW OK"
}

step_down() {
    # Não reseta regras (usuário pode ter adicionado outras). Apenas remove as nossas.
    ufw delete allow 443/tcp >/dev/null 2>&1 || true
    ufw delete allow 80/tcp  >/dev/null 2>&1 || true
    # NÃO remove SSH — perigoso
    log "regras HTTP/HTTPS removidas (SSH mantido para segurança)"
}

dispatch "$STEP_ID" "${1:-up}"
