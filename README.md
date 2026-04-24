# unicorn-vps

> **Bootstrap seguro e educativo de VPS Ubuntu via Claude Code.**
> Para o ecossistema *One Person Unicorn / Startup Factory*.

Instale o [Claude Code](https://claude.com/claude-code) na sua VPS + esta skill, e peça ao Claude para preparar o servidor. Ele executa tudo por você, explicando cada passo em linguagem acessível e aplicando padrões de segurança não-negociáveis.

---

## Para quem é

- Você tem uma ideia de produto, contratou uma VPS ($5–$20/mês) e não quer virar sysadmin.
- Você é dev e quer padronizar provisioning de múltiplas VPS sem virar isso um projeto paralelo.
- Você é fundador solo ("one person unicorn") que precisa de infra produtiva sem overhead.

## O que você ganha

Ao final do bootstrap, sua VPS terá:

- **SSH só com chave** (sem senha, sem root login)
- **Firewall UFW** default-deny com apenas 22/80/443 abertos
- **fail2ban** bloqueando brute force
- **Updates automáticos** de segurança (unattended-upgrades)
- **Docker + Docker Compose** com log rotation e flags de segurança
- **Traefik** como reverse proxy com **TLS automático** (Let's Encrypt)
- **1 landing page** já respondendo no seu domínio com HTTPS
- **Rollback** consciente de qualquer etapa
- **Docs educativos** explicando cada decisão

## Níveis de maturidade

| Nível | Tempo | VPS mínima | O que inclui |
|---|---|---|---|
| **L1 Seed** | ~15 min | 1GB RAM ($5/mês) | Hardening + Docker + Traefik + 1 site |
| **L2 MVP** | ~45 min | 2–4GB ($10/mês) | + Observabilidade (Grafana/Prometheus) + Portainer + Email opcional |
| **L3 Scale** | ~90 min | 8GB+ ($20+/mês) | + AI/MCP stack + Backup off-site + Hardening avançado |

Cada nível é **superset idempotente** do anterior.

## Quickstart

1. **Contrate uma VPS** (Ubuntu 22.04 ou 24.04) em [Hetzner](https://hetzner.com), [DigitalOcean](https://digitalocean.com), [Vultr](https://vultr.com) ou [OVH](https://ovhcloud.com). Dicas em [`docs/05-cost-comparison.md`](docs/05-cost-comparison.md).

2. **Configure DNS** apontando seu domínio para o IP da VPS (A-record).

3. **SSH na VPS**:
   ```bash
   ssh root@SEU_IP
   ```

4. **Instale o Claude Code**:
   ```bash
   curl -fsSL https://claude.ai/install.sh | bash
   claude login
   ```

5. **Instale esta skill**:
   ```bash
   claude skill add github:fredericosanntana/unicorn-vps
   ```

6. **Peça ao Claude para começar**:
   ```bash
   claude
   > quero configurar essa vps no nivel L1 com dominio meusite.com
   ```

O Claude vai fazer as perguntas necessárias, mostrar o plano, pedir confirmação, e executar passo a passo.

## O que NÃO está no escopo

- ❌ Kubernetes / HA / multi-node
- ❌ Deploy das suas aplicações (só cria o ambiente; você deploya depois)
- ❌ Gerenciamento de DNS (só valida que o A-record resolve)
- ❌ Backup off-site configurado (oferece restic, mas credenciais S3/B2 são suas)
- ❌ Compliance LGPD/DPA (skill avisa, mas você é responsável)
- ❌ Distros não-Debian (Alpine, RHEL) no MVP

## Estrutura do repo

```
unicorn-vps/
├── SKILL.md             # roteiro lido pelo Claude Code
├── CLAUDE.md            # guard-rails de segurança
├── scripts/             # helpers bash idempotentes (up/verify/down)
├── templates/           # docker-compose, traefik, ufw, sshd
├── playbooks/           # manifestos YAML por nível
├── docs/                # 6 docs educativos
└── test/                # Multipass + DinD
```

## Docs

- [`docs/00-getting-started.md`](docs/00-getting-started.md) — o que é VPS, DNS, domínio
- [`docs/01-why-hardening.md`](docs/01-why-hardening.md) — porquê cada hardening
- [`docs/02-levels.md`](docs/02-levels.md) — como escolher L1/L2/L3
- [`docs/03-first-deploy.md`](docs/03-first-deploy.md) — subir sua primeira app
- [`docs/04-troubleshooting.md`](docs/04-troubleshooting.md) — problemas comuns
- [`docs/05-cost-comparison.md`](docs/05-cost-comparison.md) — VPS providers

## Contribuir

Issues, PRs e sugestões são bem-vindos. Veja `docs/04-troubleshooting.md` antes de abrir uma issue.

## Licença

MIT — ver [LICENSE](LICENSE).

---

*Construído com Claude Code. Parte do ecossistema DPO2U Startup Factory.*
