# 00 — Começando do zero

Se você nunca configurou um servidor antes, este guia é pra você. Vamos cobrir os conceitos mínimos antes do bootstrap.

## O que é uma VPS?

**VPS (Virtual Private Server)** é um computador ligado 24/7 na internet que você aluga por mês (~$5 a $20). Ele tem:

- Um **IP público** (ex: `203.0.113.42`)
- Um **sistema operacional** (recomendamos Ubuntu 22.04 ou 24.04)
- **CPU, RAM, disco** — quanto maior o plano, mais recursos

Você se conecta via **SSH** (terminal remoto) para administrar.

**Providers recomendados** (ordem de simplicidade):
- [Hetzner Cloud](https://hetzner.com/cloud) — €3.79/mês (CX11), Europa, melhor custo-benefício
- [DigitalOcean](https://digitalocean.com) — $4/mês, interface amigável, docs excelentes
- [Vultr](https://vultr.com) — $3.50/mês, múltiplas regiões
- [OVH](https://ovhcloud.com) — preços competitivos, Brasil disponível

Ver [`05-cost-comparison.md`](05-cost-comparison.md) para comparação detalhada.

## O que é um domínio?

Domínio é o **nome** (`meusite.com`) que resolve para um IP (`203.0.113.42`).

- Compre em: [Namecheap](https://namecheap.com), [Registro.br](https://registro.br), [Cloudflare](https://cloudflare.com/registrar).
- Configure **DNS A-record**: aponta `meusite.com` → IP da sua VPS.
- Espere **propagação DNS** (minutos a horas). Teste com: `dig +short meusite.com`.

**Você precisa de um domínio** — a skill depende dele para gerar certificado HTTPS automático (Let's Encrypt).

## O que é SSH?

SSH é o jeito padrão de "entrar" na VPS. Ao criar a VPS, o provider pede sua **chave pública SSH** (um arquivo que identifica seu computador).

### Se você nunca gerou uma chave SSH:

No seu computador (Mac/Linux/WSL), rode:

```bash
ssh-keygen -t ed25519 -C "seu-email@example.com"
# Aperte Enter nas perguntas (usa paths padrão)
```

Isso cria:
- `~/.ssh/id_ed25519` — **chave privada** (NUNCA compartilhe)
- `~/.ssh/id_ed25519.pub` — **chave pública** (cole no provider)

Ver conteúdo da pública:
```bash
cat ~/.ssh/id_ed25519.pub
```

Começa com `ssh-ed25519 AAAAC3...`. Isso é o que você cola no provider.

### Conectar na VPS:

```bash
ssh root@IP_DA_SUA_VPS
```

Se funcionar, você está logado.

## O que é Docker?

**Docker** empacota aplicações em **containers** — pacotes isolados que rodam igual em qualquer lugar.

Por exemplo, em vez de instalar PostgreSQL no servidor manualmente (e quebrar com updates), você roda:
```bash
docker run -d postgres:16
```

E pronto: PostgreSQL rodando, isolado, atualizável.

**Docker Compose** é um arquivo `docker-compose.yml` que descreve vários containers juntos (ex: sua app + banco + cache). `docker compose up -d` sobe tudo.

A skill instala Docker para você e configura um **reverse proxy** (Traefik) para rotear `meusite.com` para seus containers com HTTPS automático.

## O que é Claude Code?

[Claude Code](https://claude.com/claude-code) é um **terminal assistant** da Anthropic. Você conversa em linguagem natural e ele executa comandos, lê arquivos, escreve código.

Nesta skill, o Claude Code **É a CLI**: você fala "bootstrapea minha VPS no nível L1" e ele executa todos os passos, explicando cada um.

### Instalar Claude Code na VPS:

Após entrar via SSH:

```bash
# Um-liner oficial (cheque https://docs.claude.com/claude-code)
curl -fsSL https://claude.ai/install.sh | bash
claude login
```

Siga instruções para fazer login.

### Instalar esta skill:

```bash
claude skill add github:fredericosanntana/unicorn-vps
```

Ou clonando manualmente:
```bash
mkdir -p ~/.claude/skills
git clone https://github.com/fredericosanntana/unicorn-vps ~/.claude/skills/unicorn-vps
```

### Começar:

```bash
claude
```

E digite algo como:
> quero configurar essa vps no nivel L1 com dominio meusite.com

O Claude vai fazer as perguntas necessárias e executar passo a passo.

## Checklist antes de começar

- [ ] VPS contratada com Ubuntu 22.04 ou 24.04
- [ ] IP da VPS anotado
- [ ] Chave SSH pública já cadastrada no provider
- [ ] Consigo fazer `ssh root@IP` e entrar
- [ ] Domínio comprado e **DNS A-record** apontando para o IP
- [ ] `dig +short meusite.com` retorna o IP da VPS
- [ ] Email válido para certificados Let's Encrypt

Tudo ok? Então siga para [`02-levels.md`](02-levels.md) para escolher seu nível.
