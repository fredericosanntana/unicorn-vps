#!/usr/bin/env bash
# 90_landing.sh — landing page estática via nginx:alpine atrás do Traefik.
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STEP_ID="90_landing"
STACK_DIR="/opt/unicorn-vps/landing"
load_config
DOMAIN="${UNICORN_DOMAIN:-}"

render_index() {
    cat <<EOF
<!doctype html><html lang="pt-br"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${DOMAIN} — unicorn-vps</title>
<style>
body{font-family:system-ui,sans-serif;max-width:640px;margin:4rem auto;padding:0 1rem;line-height:1.6;color:#222}
h1{font-size:2.5rem;margin:.2em 0}.u{color:#a06cd5}
code{background:#f3f3f3;padding:.1em .3em;border-radius:4px}
footer{color:#888;font-size:.85rem;margin-top:3rem}
</style></head><body>
<h1>🦄 <span class="u">${DOMAIN}</span></h1>
<p>Sua VPS está <strong>online</strong>, <strong>segura</strong> e servida via <strong>HTTPS</strong>.</p>
<p>Esta é a landing page padrão do <code>unicorn-vps</code>.</p>
<h2>Próximos passos</h2>
<ol>
<li>Aponte <code>app.${DOMAIN}</code> via DNS A-record</li>
<li>Peça ao Claude: <em>"Deployar meu app X na porta 3000 em app.${DOMAIN}"</em></li>
<li>Leia <a href="https://github.com/fredericosanntana/unicorn-vps/blob/main/docs/03-first-deploy.md">docs/03-first-deploy.md</a></li>
</ol>
<footer>Gerado por unicorn-vps · <a href="https://github.com/fredericosanntana/unicorn-vps">GitHub</a></footer>
</body></html>
EOF
}

render_compose() {
    cat <<EOF
services:
  landing:
    image: nginx:alpine
    container_name: unicorn-landing
    restart: unless-stopped
    security_opt:
      - no-new-privileges:true
    read_only: true
    tmpfs:
      - /var/cache/nginx
      - /var/run
    volumes:
      - ./html:/usr/share/nginx/html:ro
    networks:
      - traefik_public
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.landing.rule=Host(\`${DOMAIN}\`)"
      - "traefik.http.routers.landing.entrypoints=websecure"
      - "traefik.http.routers.landing.tls.certresolver=le"
      - "traefik.http.routers.landing.middlewares=security-headers@file"
      - "traefik.http.services.landing.loadbalancer.server.port=80"

networks:
  traefik_public:
    external: true
EOF
}

step_up() {
    [[ -n "$DOMAIN" ]] || die "domain não configurado"
    install -d -m 0755 "$STACK_DIR"/html
    render_index > "$STACK_DIR"/html/index.html
    render_compose > "$STACK_DIR"/docker-compose.yml
    cd "$STACK_DIR"
    docker compose up -d
    sleep 2
    docker compose ps
    log "Landing online em https://${DOMAIN}"
}

step_verify() {
    docker ps --format '{{.Names}}' | grep -qx unicorn-landing || die "container unicorn-landing não ativo"
    log "landing OK"
}

step_down() {
    if [[ -f "$STACK_DIR"/docker-compose.yml ]]; then
        cd "$STACK_DIR" && docker compose down -v || true
    fi
}

dispatch "$STEP_ID" "${1:-up}"
