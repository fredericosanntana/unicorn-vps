#!/usr/bin/env bash
# 30_ssh_harden.sh — SSH keys-only, PermitRootLogin prohibit-password, AllowUsers <admin>.
# CRÍTICO: nunca reiniciar sshd sem `sshd -t` passando; mantém backup para auto-revert.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="30_ssh_harden"
DROPIN="/etc/ssh/sshd_config.d/99-unicorn.conf"
BACKUP="/etc/ssh/sshd_config.d/99-unicorn.conf.bak.unicorn"
load_config
ADMIN_USER="${UNICORN_ADMIN_USER:-unicorn}"

# Template do drop-in
render_dropin() {
    cat <<EOF
# Managed by unicorn-vps — do not edit by hand.
Port 22
Protocol 2
PermitRootLogin prohibit-password
PasswordAuthentication no
PermitEmptyPasswords no
ChallengeResponseAuthentication no
KbdInteractiveAuthentication no
UsePAM yes
PubkeyAuthentication yes
MaxAuthTries 3
LoginGraceTime 30
ClientAliveInterval 300
ClientAliveCountMax 2
AllowUsers root ${ADMIN_USER}
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding no
EOF
}

validate_sshd() {
    sshd -t 2>&1 || return 1
}

step_up() {
    # Pré-requisito: admin user existe e tem chave SSH
    id -u "$ADMIN_USER" >/dev/null || die "admin user '${ADMIN_USER}' não existe — rode 20_admin_user.sh primeiro"
    local admin_home; admin_home="$(getent passwd "$ADMIN_USER" | cut -d: -f6)"
    [[ -s "${admin_home}/.ssh/authorized_keys" ]] || die "authorized_keys vazio para ${ADMIN_USER} — não é seguro desativar senha"

    # Backup do drop-in atual (se existir) para permitir rollback automático
    if [[ -f "$DROPIN" ]]; then
        cp -a "$DROPIN" "$BACKUP"
    fi

    # Escrever novo drop-in
    install -d -m 0755 /etc/ssh/sshd_config.d
    local tmp; tmp="$(mktemp)"
    render_dropin > "$tmp"
    mv "$tmp" "$DROPIN"
    chmod 0644 "$DROPIN"

    # Validar ANTES de reload
    if ! validate_sshd; then
        err "sshd -t falhou com o novo config. Revertendo..."
        if [[ -f "$BACKUP" ]]; then
            mv "$BACKUP" "$DROPIN"
        else
            rm -f "$DROPIN"
        fi
        die "sshd config inválido — revertido"
    fi

    # Reload (não restart) — mantém sessão atual
    systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || \
        { err "reload falhou, mas config foi validado. Revertendo por segurança..."; \
          [[ -f "$BACKUP" ]] && mv "$BACKUP" "$DROPIN" || rm -f "$DROPIN"; \
          die "reload do sshd falhou"; }

    # Limpar backup após sucesso
    rm -f "$BACKUP"
    log "SSH hardened: PasswordAuthentication=no, PermitRootLogin=prohibit-password, AllowUsers=root ${ADMIN_USER}"
}

step_verify() {
    [[ -f "$DROPIN" ]] || die "drop-in SSH ausente"
    sshd -T 2>/dev/null | awk '
        /^passwordauthentication yes$/ { bad++; print "PasswordAuthentication ainda yes" }
        /^permitrootlogin yes$/         { bad++; print "PermitRootLogin ainda yes" }
        /^permitemptypasswords yes$/    { bad++; print "PermitEmptyPasswords yes" }
        END { exit (bad ? 1 : 0) }
    ' || die "SSH ainda permissivo"
    log "SSH hardening OK"
}

step_down() {
    if [[ -f "$DROPIN" ]]; then
        rm -f "$DROPIN"
        if validate_sshd; then
            systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
            log "drop-in removido, sshd recarregado (config padrão restaurado)"
        else
            die "sshd config inválido após remover drop-in — intervenção manual necessária"
        fi
    fi
}

dispatch "$STEP_ID" "${1:-up}"
