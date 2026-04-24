# templates/

Este diretório contém templates de configuração **usados pelos scripts** (inline durante bootstrap) e **exemplos para o usuário** após o bootstrap.

## Estrutura

- `docker-compose/` — exemplos de compose files
  - `user-app.example.yml` — como plugar sua primeira app no Traefik (L1+)
- `env/` — exemplos de `.env`
- `traefik/` — (reservado) snippets avançados de config Traefik
- `ufw/` — (reservado) regras UFW por serviço
- `systemd/` — (reservado) units systemd (backup cron, etc)
- `sshd/` — (reservado) drop-ins sshd alternativos

## Por que templates inline nos scripts?

Para v0.1, a maioria dos templates está **inline nos scripts de bootstrap** (`scripts/80_traefik.sh`, etc.) via heredocs. Isso simplifica o setup e evita parametrização externa para casos triviais.

Em v0.2+, templates repetitivos (ex: compose files de observability) serão extraídos para este diretório e lidos via `envsubst` ou similar.
