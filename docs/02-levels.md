# 02 — Escolhendo seu nível (L1 / L2 / L3)

A skill opera em **3 níveis de maturidade**. Cada nível é um *superset* do anterior — você pode começar em L1 e promover para L2/L3 depois, sem refazer nada.

## Regra rápida

| Seu caso | Nível recomendado |
|---|---|
| Quero só uma landing page + domínio com HTTPS | **L1 Seed** |
| Vou subir 1 SaaS/app real com usuários beta | **L1 Seed** (promove para L2 quando tiver ~100 usuários) |
| Quero observabilidade (ver se caiu, latência, CPU) | **L2 MVP** |
| Vou operar email corporativo (SMTP/IMAP) | **L2 MVP** |
| Quero rodar agentes AI/MCP na VPS | **L3 Scale** |
| Dados críticos que exigem backup off-site automático | **L3 Scale** |

## Comparação detalhada

| | **L1 Seed** | **L2 MVP** | **L3 Scale** |
|---|---|---|---|
| **Tempo bootstrap** | ~15 min | ~45 min | ~90 min |
| **VPS mínima** | 1 vCPU / 1GB RAM / 10GB | 2 vCPU / 4GB RAM / 40GB | 4 vCPU / 8GB RAM / 80GB |
| **Custo típico/mês** | $4–$6 | $10–$15 | $20–$40 |
| **Hardening OS** | SSH, UFW, fail2ban, unattended | + auditd, sysctl, SSH rate-limit | + AIDE, log shipping, Docker rootless opt-in |
| **Runtime** | Docker + Compose | = | = |
| **Reverse proxy** | Traefik + ACME HTTP-01 | = | + ACME DNS-01 wildcard (Cloudflare) |
| **Observabilidade** | — | Prometheus + Grafana + exporters + cAdvisor | + AlertManager + Loki |
| **DevOps UI** | — | Portainer CE | + Uptime Kuma |
| **Email (opt-in)** | — | BillionMail | = |
| **AI/MCP (opt-in)** | — | — | LEANN + MCP server |
| **Backups** | Snapshot manual do provider | restic local + cron diário | + restic off-site (S3/B2) + verify semanal |
| **Secrets** | `.env` perms 600 | + `age` encryption opt-in | + `age` obrigatório |

## Regras de ouro ao escolher

### Comece onde você PRECISA, não onde você "quer"

L3 parece mais "profissional", mas se você só tem uma landing, **L1 é suficiente e mais rápido de operar**. Sobrecomplicar mata startups.

### Promover é barato; regredir é caro

Você pode rodar L1 hoje e promover para L2 em 3 meses — a skill é idempotente e adiciona só o delta. Mas se você bootstrappar L3 em uma VPS fraca, vai sofrer com performance e vai querer "desligar coisas" — o que complica.

### Sua VPS atual suporta o nível escolhido?

| Sinal de que você está no nível errado | Significado |
|---|---|
| VPS passa de 80% RAM em dia normal | Subir plano ou descer de nível |
| Bootstrap demora mais que estimado | Disco I/O fraco; considere provider melhor |
| Grafana/Prometheus comem 30%+ CPU em idle | VPS pequena demais para L2 |
| Disco cheio em 1 semana | Aumentar disco ou desligar serviços |

### O que NÃO é coberto por esta skill (em nenhum nível)

- **Kubernetes / HA / multi-node** — escopo fora, use um PaaS
- **Deploy das suas aplicações** — a skill só cria o ambiente, você deploya depois
- **CDN / edge caching global** — use Cloudflare na frente
- **Compliance (LGPD/GDPR/HIPAA)** — sua responsabilidade
- **DNS management** — só valida, não altera
- **Pentesting / blue team / SIEM** — fora de escopo

## Upgrade path

- **L1 → L2**: peça ao Claude *"promover para L2"*. Skill executa steps L2 sobre estado atual. ~30min adicionais.
- **L2 → L3**: idem. ~45min adicionais.
- **Downgrade**: não suportado diretamente. Use `rollback.sh` para remover serviços individuais.

## Quando considerar MIGRAR em vez de upgrade

Sinais de que a skill não é mais suficiente:

- > 10k usuários ativos
- Necessidade de multi-região
- Compliance formal (auditoria externa)
- Time dedicado de DevOps/SRE
- SLA contratual com clientes

Nesses casos, considere:
- **Managed PaaS**: [Railway](https://railway.app), [Render](https://render.com), [Fly.io](https://fly.io)
- **Managed K8s**: [DigitalOcean K8s](https://digitalocean.com/products/kubernetes), [GKE Autopilot](https://cloud.google.com/kubernetes-engine/docs/concepts/autopilot-overview)
- **Cloud full**: AWS, GCP, Azure (com time dedicado)

A skill é ótima pra ir **de zero a ~1k usuários** sem virar sysadmin. Depois disso, reavalie.
