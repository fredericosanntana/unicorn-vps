#!/usr/bin/env bash
# 80_traefik.sh — Traefik v3 com ACME HTTP-01 + dashboard BasicAuth.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="80_traefik"
STACK_DIR="/opt/unicorn-vps/traefik"
load_config

LETSENCRYPT_EMAIL="${UNICORN_LETSENCRYPT_EMAIL:-}"
DOMAIN="${UNICORN_DOMAIN:-}"
TEST_MODE="${UNICORN_TEST_MODE:-0}"

render_compose() {
    local caserver=""
    if [[ "$TEST_MODE" == "1" ]]; then
        caserver="      - \"--certificatesresolvers.le.acme.caserver=https://acme-staging-v02.api.letsencrypt.org/directory\""
    fi
    cat <<EOF
services:
  traefik:
    image: traefik:v3.1
    container_name: traefik
    restart: unless-stopped
    security_opt:
      - no-new-privileges:true
    networks:
      - traefik_public
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - ./data/acme.json:/acme.json
      - ./data/traefik.log:/var/log/traefik.log
      - ./dynamic:/etc/traefik/dynamic:ro
    command:
      - "--api.dashboard=true"
      - "--providers.docker=true"
      - "--providers.docker.exposedByDefault=false"
      - "--providers.docker.network=traefik_public"
      - "--providers.file.directory=/etc/traefik/dynamic"
      - "--providers.file.watch=true"
      - "--entrypoints.web.address=:80"
      - "--entrypoints.web.http.redirections.entrypoint.to=websecure"
      - "--entrypoints.web.http.redirections.entrypoint.scheme=https"
      - "--entrypoints.websecure.address=:443"
      - "--entrypoints.websecure.http.tls.certresolver=le"
      - "--certificatesresolvers.le.acme.email=${LETSENCRYPT_EMAIL}"
      - "--certificatesresolvers.le.acme.storage=/acme.json"
      - "--certificatesresolvers.le.acme.httpchallenge=true"
      - "--certificatesresolvers.le.acme.httpchallenge.entrypoint=web"
${caserver}
      - "--log.level=INFO"
      - "--log.filepath=/var/log/traefik.log"
      - "--accesslog=false"
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.dashboard.rule=Host(\`traefik.${DOMAIN}\`)"
      - "traefik.http.routers.dashboard.entrypoints=websecure"
      - "traefik.http.routers.dashboard.tls.certresolver=le"
      - "traefik.http.routers.dashboard.service=api@internal"
      - "traefik.http.routers.dashboard.middlewares=dashboard-auth"
      - "traefik.http.middlewares.dashboard-auth.basicauth.usersfile=/etc/traefik/dynamic/.htpasswd"

networks:
  traefik_public:
    name: traefik_public
EOF
}

render_dynamic_security() {
    cat <<'EOF'
# Security headers + HSTS
http:
  middlewares:
    security-headers:
      headers:
        stsSeconds: 31536000
        stsIncludeSubdomains: true
        stsPreload: true
        contentTypeNosniff: true
        browserXssFilter: true
        referrerPolicy: "strict-origin-when-cross-origin"
        frameDeny: true
EOF
}

step_up() {
    [[ -n "$LETSENCRYPT_EMAIL" ]] || die "letsencrypt_email não configurado"
    [[ -n "$DOMAIN" ]] || die "domain não configurado"

    install -d -m 0755 "$STACK_DIR"/data "$STACK_DIR"/dynamic
    touch "$STACK_DIR"/data/acme.json
    chmod 0600 "$STACK_DIR"/data/acme.json
    touch "$STACK_DIR"/data/traefik.log

    render_compose > "$STACK_DIR"/docker-compose.yml
    render_dynamic_security > "$STACK_DIR"/dynamic/security.yml

    # Gerar BasicAuth para dashboard (senha aleatória, gravada em secrets.env)
    pkg_ensure apache2-utils  # provê htpasswd
    local dash_pass
    if ! grep -q '^TRAEFIK_DASHBOARD_PASS=' "$SECRETS_FILE" 2>/dev/null; then
        dash_pass="$(gen_secret 16)"
        save_secret TRAEFIK_DASHBOARD_PASS "$dash_pass"
    else
        dash_pass="$(grep '^TRAEFIK_DASHBOARD_PASS=' "$SECRETS_FILE" | cut -d= -f2-)"
    fi
    htpasswd -bcB "$STACK_DIR"/dynamic/.htpasswd admin "$dash_pass" >/dev/null

    cd "$STACK_DIR"
    docker compose up -d
    sleep 3
    docker compose ps
    log "Traefik rodando. Dashboard: https://traefik.${DOMAIN}  (user: admin)"
}

step_verify() {
    docker ps --format '{{.Names}}' | grep -qx traefik || die "container traefik não ativo"
    docker network ls --format '{{.Name}}' | grep -qx traefik_public || die "rede traefik_public ausente"
    # Porta 80 e 443 ouvindo
    ss -tlnp 2>/dev/null | grep -qE ':80\s' || die "porta 80 não escutando"
    ss -tlnp 2>/dev/null | grep -qE ':443\s' || die "porta 443 não escutando"
    log "Traefik OK"
}

step_down() {
    if [[ -f "$STACK_DIR"/docker-compose.yml ]]; then
        cd "$STACK_DIR" && docker compose down -v || true
    fi
    log "Traefik parado. Arquivos em ${STACK_DIR} preservados."
}

dispatch "$STEP_ID" "${1:-up}"
