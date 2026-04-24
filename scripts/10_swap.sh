#!/usr/bin/env bash
# 10_swap.sh — garante swap file (útil em VPS com pouca RAM).
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="10_swap"
SWAP_FILE="/swapfile"
SWAP_SIZE_MB="${UNICORN_SWAP_MB:-2048}"

step_up() {
    if swapon --show=NAME --noheadings | grep -q .; then
        log "Swap já ativo:"; swapon --show
        return 0
    fi
    log "Criando swap de ${SWAP_SIZE_MB}MB em ${SWAP_FILE}"
    if [[ ! -f "$SWAP_FILE" ]]; then
        fallocate -l "${SWAP_SIZE_MB}M" "$SWAP_FILE" \
            || dd if=/dev/zero of="$SWAP_FILE" bs=1M count="$SWAP_SIZE_MB" status=progress
    fi
    chmod 0600 "$SWAP_FILE"
    mkswap "$SWAP_FILE" >/dev/null
    swapon "$SWAP_FILE"
    if ! grep -qE "^${SWAP_FILE}\s" /etc/fstab; then
        echo "${SWAP_FILE} none swap sw 0 0" >> /etc/fstab
    fi
    # Tunables sensatos para VPS
    sysctl -w vm.swappiness=10 >/dev/null
    line_in_file /etc/sysctl.d/99-unicorn.conf '^vm\.swappiness=.*' 'vm.swappiness=10'
    log "Swap ativo"; swapon --show
}

step_verify() {
    swapon --show=NAME --noheadings | grep -q . || die "swap não ativo"
    log "swap OK"
}

step_down() {
    if swapon --show=NAME --noheadings | grep -qxF "$SWAP_FILE"; then
        swapoff "$SWAP_FILE" || true
    fi
    sed -i "\|^${SWAP_FILE}\s|d" /etc/fstab || true
    [[ -f "$SWAP_FILE" ]] && rm -f "$SWAP_FILE" || true
    log "swap removido"
}

dispatch "$STEP_ID" "${1:-up}"
