#!/usr/bin/env bash
# 60_unattended.sh — updates de segurança automáticos + auto-reboot controlado.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="60_unattended"
CONF_50="/etc/apt/apt.conf.d/50unattended-upgrades"
CONF_20="/etc/apt/apt.conf.d/20auto-upgrades"
CONF_51="/etc/apt/apt.conf.d/51unicorn-auto-reboot"

step_up() {
    pkg_ensure unattended-upgrades apt-listchanges

    # Habilita auto-upgrades
    cat > "$CONF_20" <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
    chmod 0644 "$CONF_20"

    # Configura auto-reboot 04:00 se necessário
    cat > "$CONF_51" <<'EOF'
// Managed by unicorn-vps
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-WithUsers "false";
Unattended-Upgrade::Automatic-Reboot-Time "04:00";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
EOF
    chmod 0644 "$CONF_51"

    svc_ensure unattended-upgrades enabled
    log "unattended-upgrades configurado (auto-reboot 04:00 se necessário)"
}

step_verify() {
    [[ -f "$CONF_20" ]] || die "auto-upgrades config ausente"
    [[ -f "$CONF_51" ]] || die "auto-reboot config ausente"
    systemctl is-enabled --quiet unattended-upgrades 2>/dev/null || die "serviço não habilitado"
    log "unattended-upgrades OK"
}

step_down() {
    rm -f "$CONF_51"
    log "auto-reboot config removido (auto-upgrades mantido por segurança)"
}

dispatch "$STEP_ID" "${1:-up}"
