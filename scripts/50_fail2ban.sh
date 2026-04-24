#!/usr/bin/env bash
# 50_fail2ban.sh — fail2ban com jails sshd + recidive.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="50_fail2ban"
JAIL_FILE="/etc/fail2ban/jail.d/unicorn.local"

render_jail() {
    cat <<'EOF'
# Managed by unicorn-vps
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 5
backend  = systemd
destemail = root@localhost

[sshd]
enabled = true
port    = ssh
maxretry = 3
bantime  = 1h

[recidive]
enabled  = true
bantime  = 1w
findtime = 1d
maxretry = 3
EOF
}

step_up() {
    pkg_ensure fail2ban
    install -d -m 0755 /etc/fail2ban/jail.d
    local tmp; tmp="$(mktemp)"
    render_jail > "$tmp"
    mv "$tmp" "$JAIL_FILE"
    chmod 0644 "$JAIL_FILE"
    svc_ensure fail2ban enabled
    systemctl reload fail2ban 2>/dev/null || systemctl restart fail2ban
    sleep 1
    fail2ban-client status | head -20 || true
}

step_verify() {
    systemctl is-active --quiet fail2ban || die "fail2ban não ativo"
    [[ -f "$JAIL_FILE" ]] || die "jail.d/unicorn.local ausente"
    fail2ban-client status sshd >/dev/null 2>&1 || die "jail sshd não carregada"
    log "fail2ban OK"
}

step_down() {
    [[ -f "$JAIL_FILE" ]] && rm -f "$JAIL_FILE"
    systemctl reload fail2ban 2>/dev/null || true
    log "jail unicorn removida"
}

dispatch "$STEP_ID" "${1:-up}"
