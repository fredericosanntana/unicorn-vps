# 03 — Deployando sua primeira app

Bootstrap concluído. Traefik está rodando. Agora: como subir sua primeira aplicação?

## Cenário

Você tem um app (API Node.js, por exemplo) em imagem Docker: `ghcr.io/seu-user/seu-app:latest`. Escuta na porta **3000**. Quer servir em `app.seusite.com` com HTTPS.

## Passo 1 — Aponte DNS

No painel do seu provedor de DNS, crie um A-record:

```
app.seusite.com.    A    <IP_DA_VPS>
```

Aguarde propagar. Valide:

```bash
dig +short A app.seusite.com
# deve retornar o IP da VPS
```

## Passo 2 — Crie o diretório da app

```bash
ssh unicorn@seusite.com  # admin user criado pela skill
sudo mkdir -p /opt/myapp
sudo chown $USER /opt/myapp
cd /opt/myapp
```

## Passo 3 — Crie `docker-compose.yml`

Cole (ajuste as partes em MAIÚSCULAS):

```yaml
services:
  app:
    image: ghcr.io/SEU-USER/SEU-APP:latest
    container_name: myapp
    restart: unless-stopped
    security_opt:
      - no-new-privileges:true
    environment:
      - NODE_ENV=production
      # outras env vars da sua app
    networks:
      - traefik_public
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myapp.rule=Host(`app.seusite.com`)"
      - "traefik.http.routers.myapp.entrypoints=websecure"
      - "traefik.http.routers.myapp.tls.certresolver=le"
      - "traefik.http.routers.myapp.middlewares=security-headers@file"
      - "traefik.http.services.myapp.loadbalancer.server.port=3000"

networks:
  traefik_public:
    external: true
```

Substitua:
- `SEU-USER/SEU-APP` — imagem da sua app
- `app.seusite.com` — domínio que você apontou
- `3000` — porta interna do seu container

## Passo 4 — Suba

```bash
docker compose up -d
docker compose logs -f
```

Em ~30 segundos o Traefik deve obter o certificado e começar a rotear. Abra `https://app.seusite.com` no navegador — cadeado verde e sua app respondendo.

## Atalho: peça ao Claude

Se o Claude Code está rodando na VPS com a skill instalada, o workflow acima é uma conversa:

> **você:** deployar meu app da imagem `ghcr.io/foo/bar:latest` na porta 3000 em app.seusite.com
>
> **Claude:** ok. verifico que o DNS resolve... confirmo rede traefik_public... crio `/opt/myapp/docker-compose.yml`... subo container... aqui está: `https://app.seusite.com`

Claude usa o template em `templates/docker-compose/user-app.example.yml` como base.

## Adicionar variáveis de ambiente

Crie `.env` no diretório da app:

```bash
cd /opt/myapp
touch .env
chmod 600 .env   # IMPORTANTE
```

Cole suas variáveis:
```
DATABASE_URL=postgres://...
JWT_SECRET=xxx
```

No `docker-compose.yml`, referencie:
```yaml
services:
  app:
    env_file: .env
```

## Adicionar um banco de dados

Exemplo Postgres interno (não exposto na internet):

```yaml
services:
  app:
    # ... (como acima)
    environment:
      - DATABASE_URL=postgres://myapp:${DB_PASS}@db:5432/myapp
    depends_on:
      - db
    networks:
      - traefik_public
      - internal

  db:
    image: postgres:16-alpine
    restart: unless-stopped
    environment:
      - POSTGRES_USER=myapp
      - POSTGRES_PASSWORD=${DB_PASS}
      - POSTGRES_DB=myapp
    volumes:
      - db-data:/var/lib/postgresql/data
    networks:
      - internal
    # NÃO publique porta — só containers na rede interna acessam

networks:
  traefik_public:
    external: true
  internal:
    driver: bridge

volumes:
  db-data:
```

Gere `DB_PASS`:
```bash
openssl rand -hex 16 >> .env
# edite .env e adicione: DB_PASS=<valor>
```

## Logs, restart, update

```bash
cd /opt/myapp
docker compose logs -f app          # logs em tempo real
docker compose restart app          # restart
docker compose pull && docker compose up -d    # atualizar imagem
docker compose down                 # parar tudo
```

## Monitorar (se L2)

- Grafana em `https://grafana.seusite.com`
- Portainer em `https://portainer.seusite.com`
- Logs centralizados em Grafana Loki (L3)

## Dicas

- **Uma app por diretório** em `/opt/`. Evita sobrepor labels.
- **Nomeie routers** único por app (`traefik.http.routers.<nome>.*`). Se duplicar, Traefik ignora o segundo.
- **Rede `traefik_public`** é só para apps que precisam ser acessadas de fora. Banco, cache, queue ficam em rede `internal` privada.
- **Rate limit**: se sua app é pública e sem auth, adicione middleware `ratelimit` nos labels (ver [docs Traefik](https://doc.traefik.io/traefik/middlewares/http/ratelimit/)).
- **Healthcheck**: adicione `healthcheck:` no compose para Docker/Traefik saberem se a app está saudável.

## Problemas comuns

### Certificado não emite

- DNS resolve? `dig +short A app.seusite.com`
- Traefik consegue responder na porta 80? `curl -I http://app.seusite.com/.well-known/acme-challenge/test`
- Rate limit LE (5 falhas/h)? Use staging em testes: `--certificatesresolvers.le.acme.caserver=https://acme-staging-v02.api.letsencrypt.org/directory`
- Ver logs: `docker logs traefik | grep -i acme`

### 404 no domínio

- Container está na rede `traefik_public`? `docker network inspect traefik_public`
- Labels estão corretos? `docker inspect myapp | grep -A20 Labels`
- Traefik detectou? `docker logs traefik | grep myapp`

### 502 Bad Gateway

- Porta no `loadbalancer.server.port` bate com a porta que sua app escuta?
- App está rodando? `docker compose ps`
- App escuta em `0.0.0.0`, não só `127.0.0.1`?

Para mais: ver [`04-troubleshooting.md`](04-troubleshooting.md).
