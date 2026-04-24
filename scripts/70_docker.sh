#!/usr/bin/env bash
# 70_docker.sh — Docker CE + Compose plugin via repositório oficial Docker.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="70_docker"
DAEMON_JSON="/etc/docker/daemon.json"
load_config
ADMIN_USER="${UNICORN_ADMIN_USER:-unicorn}"

install_docker() {
    if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
        log "Docker + Compose plugin já instalados"
        return 0
    fi
    log "Instalando Docker via repositório oficial"
    pkg_ensure ca-certificates curl gnupg
    install -d -m 0755 /etc/apt/keyrings
    if [[ ! -f /etc/apt/keyrings/docker.gpg ]]; then
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
            gpg --dearmor -o /etc/apt/keyrings/docker.gpg
        chmod a+r /etc/apt/keyrings/docker.gpg
    fi
    local codename; codename="$(. /etc/os-release && echo "$VERSION_CODENAME")"
    # Ubuntu 25.xx ainda não tem repo Docker oficial; cai para 'noble' (24.04)
    case "$codename" in
        oracular|plucky|questing) codename="noble" ;;
    esac
    cat > /etc/apt/sources.list.d/docker.list <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${codename} stable
EOF
    pkg_ensure docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

write_daemon_json() {
    install -d -m 0755 /etc/docker
    cat > "$DAEMON_JSON" <<'EOF'
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "live-restore": true,
  "userland-proxy": false,
  "no-new-privileges": true,
  "default-address-pools": [
    {"base": "172.30.0.0/16", "size": 24}
  ]
}
EOF
    chmod 0644 "$DAEMON_JSON"
}

step_up() {
    install_docker
    write_daemon_json
    svc_ensure docker enabled
    systemctl reload docker 2>/dev/null || systemctl restart docker
    # Adiciona admin ao grupo docker (se existe)
    if id -u "$ADMIN_USER" >/dev/null 2>&1; then
        usermod -aG docker "$ADMIN_USER"
    fi
    docker version --format '{{.Server.Version}}'
    docker compose version
    log "Docker + Compose OK"
}

step_verify() {
    command -v docker >/dev/null || die "docker não instalado"
    docker compose version >/dev/null || die "compose plugin ausente"
    systemctl is-active --quiet docker || die "docker não ativo"
    [[ -f "$DAEMON_JSON" ]] || die "daemon.json ausente"
    grep -q '"no-new-privileges": true' "$DAEMON_JSON" || die "daemon.json sem no-new-privileges"
    grep -q '"live-restore": true' "$DAEMON_JSON" || die "daemon.json sem live-restore"
    log "Docker OK"
}

step_down() {
    # Não desinstala Docker (risco de perder containers do usuário); apenas remove daemon.json
    if [[ -f "$DAEMON_JSON" ]]; then
        rm -f "$DAEMON_JSON"
        systemctl reload docker 2>/dev/null || true
        log "daemon.json removido (Docker mantido)"
    fi
}

dispatch "$STEP_ID" "${1:-up}"
