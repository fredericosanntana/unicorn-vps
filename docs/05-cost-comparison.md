# 05 — Comparativo de providers VPS

Resumo honesto para escolher onde contratar sua VPS. Preços em $USD, atualizados 2026-04.

## TL;DR por perfil

| Perfil | Recomendação |
|---|---|
| **Máximo custo-benefício (Europa)** | Hetzner CX11 (€3.79/mês) |
| **Melhor UX + docs (global)** | DigitalOcean $4–$6 droplet |
| **Mais barato (global)** | Vultr $3.50/mês cloud compute |
| **Brasil (latência BR)** | OVHcloud BRA-1 (~$7/mês) ou Hetzner BR region |
| **Maior rede + créditos iniciais** | AWS Lightsail $3.50–$5 |

## Tabela comparativa

### L1 Seed (1GB RAM / 1 vCPU)

| Provider | Plano | Preço/mês | Região BR? | Notas |
|---|---|---|---|---|
| Hetzner | CX11 | €3.79 (~$4.20) | ❌ (só EU/US) | Melhor custo-benefício. NVMe. |
| DigitalOcean | Basic $4 | $4 | ❌ | 10GB SSD, UX excelente |
| Vultr | Cloud $3.50 | $3.50 | ✓ SP | 25GB NVMe, mais regiões |
| Linode/Akamai | Nanode | $5 | ❌ | Estável, bom suporte |
| OVH | Starter VPS | $3.50 | ✓ GRU | Mais barato BR, mas disco HDD |
| Contabo | VPS S | $5 | ❌ | Muito RAM/disco pelo preço, rede lenta |
| AWS Lightsail | 1GB | $5 (primeiro mês grátis) | ✓ SP | Integração com AWS |

### L2 MVP (4GB RAM / 2 vCPU)

| Provider | Plano | Preço/mês |
|---|---|---|
| Hetzner | CX21 | €6.49 (~$7) |
| DigitalOcean | Basic $18 | $18 |
| Vultr | Cloud $12 | $12 |
| Linode | Linode 4GB | $24 |
| OVH | Value VPS | $12 |
| Contabo | VPS M | $10 |

### L3 Scale (8GB RAM / 4 vCPU)

| Provider | Plano | Preço/mês |
|---|---|---|
| Hetzner | CX31 | €12.49 (~$13) |
| DigitalOcean | Premium AMD $48 | $48 |
| Vultr | High Performance $24 | $24 |
| Linode | 8GB | $48 |
| Contabo | VPS L | $15 |

## Critérios além do preço

### Disco

- **NVMe > SSD > HDD.** Diferença é brutal em Docker pulls, compilação, DB I/O.
- Hetzner, DO, Vultr, Linode — todos NVMe ou SSD por padrão.
- **Contabo** tem planos com HDD — evite para Docker workloads.

### Banda

- Hetzner: 20TB/mês incluso
- DO: 1–5TB/mês dependendo do plano
- Vultr: 1–5TB/mês
- Para startup pré-seed, qualquer um serve.

### IPv6

- Hetzner, DO, Vultr, Linode: IPv6 por padrão
- OVH: IPv6 disponível mas configuração extra
- AWS Lightsail: IPv6 em planos maiores

### Suporte

- **DigitalOcean**: docs/community imbatíveis, tickets respondem em ~4h
- **Hetzner**: email support competente, resposta em ~24h
- **Vultr**: chat ok, documentação média
- **OVH**: historicamente suporte lento; tickets demoram
- **Contabo**: suporte barato é suporte barato

### Console web (salva-vidas se trancar SSH)

Todos os listados têm console web. Teste antes de precisar — entre no painel e confirme que consegue abrir o console do seu droplet.

### Backup automático do provider

- DO: $2/mês por droplet para snapshots semanais
- Hetzner: 20% do preço do plano para daily backups (ex: €0.76 no CX11)
- Vultr: $1.40/mês no plano básico
- **Recomendação**: ligue. Mesmo com a skill fazendo restic, snapshot do provider é plano B barato.

## Região para latência BR

Se seu público é brasileiro, latência importa:

| Região | Ping de SP (ms) |
|---|---|
| OVH GRU (São Paulo) | ~5ms |
| Vultr São Paulo | ~5ms |
| AWS Lightsail SP | ~5ms |
| Hetzner Falkenstein (Alemanha) | ~210ms |
| DO NYC | ~130ms |
| DO Amsterdam | ~200ms |

Para B2B onde usuários toleram 200ms, Hetzner vale pelo preço. Para consumer (ecommerce/social), region BR é quase obrigatório.

## O que eu escolheria hoje

- **Side project / testar a skill**: Hetzner CX11. Paga-se €3.79, vale o aprendizado.
- **Startup com usuários BR**: Vultr São Paulo $12 (L2 MVP direto).
- **Startup global com muitos side projects**: Hetzner CX21, stack L2, múltiplas apps no mesmo host.
- **Empresa com compliance**: AWS/GCP com time dedicado. Esta skill não é pra você.

## Recomendação final

Para o público desta skill (one person unicorn, startup factory):

1. **Comece em Hetzner ou Vultr** no plano mais barato que cabe no nível L1
2. **Ligue backups do provider** (custa $1–2/mês)
3. **Promova para L2** quando tiver ~100 usuários ativos
4. **Mova para L3 ou considere managed** quando tiver ~1000 usuários ou time

Evitar: Contabo (rede flaky), OVH fora do Brasil (suporte lento), AWS/GCP se você está sozinho (complexidade mata velocidade).
