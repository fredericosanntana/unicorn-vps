#!/usr/bin/env bash
# 00_preflight.sh — valida que a VPS atende requisitos mínimos.
# up:     checks + grava config inicial
# verify: só checks (read-only)
# down:   no-op (preflight não muda nada)

set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"

STEP_ID="00_preflight"

check_ubuntu() {
    local ver
    ver="$(. /etc/os-release && echo "${ID}-${VERSION_ID}")"
    case "$ver" in
        ubuntu-22.04|ubuntu-24.04|ubuntu-25.*) log "OS: $ver OK" ;;
        *) die "OS '$ver' não suportado no MVP. Use Ubuntu 22.04 ou 24.04." ;;
    esac
}

check_ram() {
    local mb
    mb=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
    log "RAM: ${mb}MB"
    (( mb >= 900 )) || die "RAM insuficiente (${mb}MB). Mínimo 1GB para L1."
}

check_disk() {
    local gb
    gb=$(df -BG --output=avail / | tail -1 | tr -dc '0-9')
    log "Disk free: ${gb}GB"
    (( gb >= 10 )) || die "Disco livre insuficiente (${gb}GB). Mínimo 10GB livres."
}

check_cpus() {
    local n
    n=$(nproc)
    log "CPUs: $n"
    (( n >= 1 )) || die "Nenhuma CPU detectada?"
}

check_internet() {
    if curl -fsS --max-time 5 -o /dev/null https://deb.debian.org/; then
        log "Internet: OK"
    else
        die "Sem acesso à internet. Bootstrap precisa de apt + Docker Hub + Let's Encrypt."
    fi
}

check_systemd() {
    [[ -d /run/systemd/system ]] || die "systemd não detectado. Distro não suportada."
    log "systemd: OK"
}

check_root_or_sudo() {
    if is_root; then
        log "Rodando como root"
    elif sudo -n true 2>/dev/null; then
        log "Sudo sem senha disponível"
    else
        die "Precisa rodar como root OU ter sudo sem senha."
    fi
}

run_all_checks() {
    check_ubuntu
    check_ram
    check_disk
    check_cpus
    check_systemd
    check_internet
    check_root_or_sudo
    log "Preflight: todos os checks passaram"
}

step_up() {
    run_all_checks
    install -d -m 0755 /etc/unicorn-vps /var/lib/unicorn-vps /var/log/unicorn-vps
    # Gravar info coletada
    save_config ubuntu_version "$(. /etc/os-release && echo "$VERSION_ID")"
    save_config ram_mb "$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)"
    save_config cpus "$(nproc)"
    save_config hostname "$(hostname)"
    save_config preflight_ok "true"
}

step_verify() {
    run_all_checks
}

step_down() {
    log "preflight: nada a reverter"
}

dispatch "$STEP_ID" "${1:-up}"
