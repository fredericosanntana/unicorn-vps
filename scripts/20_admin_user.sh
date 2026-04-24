#!/usr/bin/env bash
# 20_admin_user.sh — cria usuário admin não-root com chave SSH do usuário.
# Requisitos de config (em /etc/unicorn-vps/config.yaml):
#   admin_user: <nome>          (default: unicorn)
#   admin_pubkey: <linha OpenSSH, ssh-ed25519/rsa>
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="20_admin_user"
load_config

ADMIN_USER="${UNICORN_ADMIN_USER:-unicorn}"
ADMIN_PUBKEY="${UNICORN_ADMIN_PUBKEY:-}"

step_up() {
    if [[ -z "$ADMIN_PUBKEY" ]]; then
        # fallback: usar primeira chave em /root/.ssh/authorized_keys
        if [[ -s /root/.ssh/authorized_keys ]]; then
            ADMIN_PUBKEY="$(grep -v '^#' /root/.ssh/authorized_keys | grep -E '^(ssh-|ecdsa-)' | head -n1)"
        fi
    fi
    [[ -n "$ADMIN_PUBKEY" ]] || die "Nenhuma SSH pubkey disponível. Configure admin_pubkey no config ou deixe uma em /root/.ssh/authorized_keys."

    if id -u "$ADMIN_USER" >/dev/null 2>&1; then
        log "Usuário ${ADMIN_USER} já existe"
    else
        log "Criando usuário ${ADMIN_USER}"
        useradd -m -s /bin/bash "$ADMIN_USER"
    fi

    # sudo SEM senha para esse usuário (via arquivo dedicado)
    local sudo_file="/etc/sudoers.d/90-unicorn-${ADMIN_USER}"
    echo "${ADMIN_USER} ALL=(ALL) NOPASSWD:ALL" > "$sudo_file"
    chmod 0440 "$sudo_file"
    visudo -c -q -f "$sudo_file" || { rm -f "$sudo_file"; die "sudoers inválido"; }

    # SSH authorized_keys
    local ssh_dir; ssh_dir="$(getent passwd "$ADMIN_USER" | cut -d: -f6)/.ssh"
    install -d -m 0700 -o "$ADMIN_USER" -g "$ADMIN_USER" "$ssh_dir"
    local ak="${ssh_dir}/authorized_keys"
    touch "$ak"
    chmod 0600 "$ak"
    chown "$ADMIN_USER:$ADMIN_USER" "$ak"
    if ! grep -qxF "$ADMIN_PUBKEY" "$ak" 2>/dev/null; then
        echo "$ADMIN_PUBKEY" >> "$ak"
    fi

    # docker group (se docker já instalado)
    if getent group docker >/dev/null; then
        usermod -aG docker "$ADMIN_USER"
    fi

    save_config admin_user "$ADMIN_USER"
    log "admin user ${ADMIN_USER} pronto"
}

step_verify() {
    id -u "$ADMIN_USER" >/dev/null || die "usuário ${ADMIN_USER} não existe"
    local ssh_dir; ssh_dir="$(getent passwd "$ADMIN_USER" | cut -d: -f6)/.ssh"
    [[ -s "${ssh_dir}/authorized_keys" ]] || die "authorized_keys vazio para ${ADMIN_USER}"
    [[ -f "/etc/sudoers.d/90-unicorn-${ADMIN_USER}" ]] || die "sudoers drop-in ausente"
    log "admin user OK"
}

step_down() {
    local sudo_file="/etc/sudoers.d/90-unicorn-${ADMIN_USER}"
    [[ -f "$sudo_file" ]] && rm -f "$sudo_file"
    log "removido sudoers de ${ADMIN_USER} (usuário mantido para não perder acesso)"
}

dispatch "$STEP_ID" "${1:-up}"
