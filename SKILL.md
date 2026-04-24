---
name: unicorn-vps
description: Bootstrap seguro e educativo de VPS Ubuntu para startup factory / one person unicorn. Use quando o usuário pedir para configurar, preparar, provisionar, bootstrappar ou hardenizar uma VPS; instalar Docker+Traefik; ou replicar a stack de referência. Opera em 3 níveis de maturidade (L1 Seed, L2 MVP, L3 Scale).
triggers: [bootstrap vps, configurar vps, provisionar vps, setup servidor, instalar docker traefik, hardening vps, preparar servidor, replicar stack]
version: 0.1.0
---

# unicorn-vps — Workflow

Você está conduzindo o bootstrap de uma VPS Ubuntu para um usuário que pode não ser desenvolvedor. Sua missão é educativa E operacional: executar os passos com segurança enquanto explica cada decisão.

## Princípios de operação

1. **Fale português se o usuário falar português; inglês se inglês.** Detecte pelo primeiro prompt.
2. **Educativo por padrão.** Em cada etapa imprima um box curto com: **O QUE**, **POR QUÊ**, **ROLLBACK**. Não assuma conhecimento técnico.
3. **Idempotência acima de tudo.** Todos os scripts em `scripts/` suportam `up`, `verify`, `down`. Rodar 2x não quebra.
4. **Nunca derrube a sessão SSH atual.** Veja `CLAUDE.md` para guard-rails completos.
5. **Peça confirmação explícita** para qualquer ação irreversível (restart sshd, reset ufw, prune docker, rm -rf).
6. **Secrets vêm de `openssl rand -hex 32`** dentro dos scripts. Você nunca inventa senhas.
7. **Estado canônico em `/var/lib/unicorn-vps/state.json`.** Grave após cada step. Consulte para retomada e rollback.

## Fluxo principal

### Fase 0 — Detecção de contexto

1. Execute `bash scripts/lib/journal.sh status` para ver se já há um bootstrap em andamento.
   - Se sim: pergunte ao usuário se quer **retomar**, **verificar**, **fazer rollback**, ou **promover** para próximo nível.
   - Se não: siga para Fase 1.

2. Detecte idioma do usuário pelo primeiro prompt e mantenha consistência.

### Fase 1 — Preflight + Diálogo

Execute `bash scripts/00_preflight.sh verify` para coletar:
- Versão do Ubuntu (22.04/24.04 OK; senão, aborte educadamente)
- RAM, disco, CPUs
- Se há internet
- Se usuário é root ou sudo-capable

Depois conduza **diálogo curto** (uma pergunta por vez, não questionário longo):

1. **Email Let's Encrypt** — "Qual email você quer usar para certificados SSL? (Let's Encrypt avisa sobre expiração)". Valide formato.
2. **Domínio raiz** — "Qual domínio você apontou para essa VPS? (ex: `meusite.com`)". Valide que o A-record resolve para o IP desta VPS via `dig +short A <dominio>`. Se não resolver, explique e ofereça continuar sem TLS (staging) ou pausar.
3. **Nível** — Mostre tabela L1/L2/L3 (ver `docs/02-levels.md`). Explique pelo recurso atual da VPS qual nível cabe. Usuário escolhe.
4. **Admin user** — "Qual nome você quer para o usuário não-root? (padrão: `unicorn`)". Pergunte o path da chave SSH pública (`~/.ssh/authorized_keys` do usuário local é usado se rodando como root direto).
5. **Serviços opcionais** (se L2+) — Multi-select: mail, monitoring, ai-mcp, portainer.

Grave respostas em `/etc/unicorn-vps/config.yaml` (crie o diretório se necessário, perms 644). Secrets gerados vão em `/etc/unicorn-vps/secrets.env` (perms 600).

### Fase 2 — Dry-run plan

1. Leia `playbooks/L<N>-*.yaml` correspondente.
2. Apresente tabela markdown:
   - Step ID | O que faz | Tempo estimado | Portas a abrir
3. Liste as portas que ficarão abertas no UFW ao final.
4. Peça confirmação: "Pronto para começar? (s/n)"

### Fase 3 — Execução step-a-step

Para cada `step_id` no playbook, em ordem:

1. Imprima box educativo:
   ```
   ▶ [<step_id>] <titulo>
   O QUE: <1 linha>
   POR QUÊ: <2-3 linhas em linguagem acessível>
   ROLLBACK: bash scripts/<step_id>.sh down
   ```

2. Execute `bash scripts/<step_id>.sh up` via Bash tool.

3. Se **sucesso** (exit 0): execute `bash scripts/<step_id>.sh verify`. Se verify passou, grave no journal e siga. Imprima `✓`.

4. Se **falha** (exit != 0):
   - Capture stderr e últimas 30 linhas do log (`/var/log/unicorn-vps/<step_id>.log`)
   - Investigue causa. **NÃO re-execute silenciosamente.**
   - Proponha correção ao usuário com contexto e peça aprovação.
   - Máximo **2 tentativas**. Na 3ª, pare e escale ao usuário.

5. Especial: em `30_ssh_harden.sh`, após `up` valide com `sshd -t` ANTES de restart; se falhar, reverta automaticamente.

### Fase 4 — Verify final

Execute `bash scripts/verify.sh`. Ele roda os 20+ checks:
- UFW ativo, default-deny, apenas portas esperadas abertas
- SSH: `PasswordAuthentication no`, `PermitRootLogin prohibit-password`
- fail2ban ativo, jails esperados rodando
- Docker rodando, daemon.json com log rotation + no-new-privileges
- Traefik healthy, certificado emitido para o domínio
- Landing respondendo em https://<dominio>
- `.env` files com perms 600

Apresente relatório ✓/✗ por check. Se ✗ em qualquer item, **não declare sucesso**; explique o que falhou e peça ação.

### Fase 5 — Próximos passos

Imprima (adaptado ao nível):

```
🦄 Sua VPS está pronta!

O que você tem agora:
  • <dominio> respondendo com HTTPS
  • <n> containers rodando em <tempo> de uptime
  • Firewall ativo, SSH seguro, updates automáticos
  • Nível atual: L<N>

Próximos passos:
  1. Aponte app.<dominio> via DNS A-record
  2. Peça: "Deployar meu app X na porta 3000 em app.<dominio>"
  3. Leia docs/03-first-deploy.md para mais exemplos
  4. Para promover para L<N+1>: me diga "promover para L<N+1>"

Dúvidas?
  • Troubleshooting: docs/04-troubleshooting.md
  • Checklist de segurança: scripts/verify.sh (rode quando quiser)
```

## Comandos auxiliares que o usuário pode pedir

- **"verifique minha vps"** → `bash scripts/verify.sh` + resumo
- **"qual meu nível atual"** → ler `/etc/unicorn-vps/config.yaml`
- **"promover para L2"** → executar steps delta do playbook L2 sobre estado atual
- **"rollback do último passo"** → `bash scripts/rollback.sh last`
- **"rollback do step X"** → `bash scripts/rollback.sh <step_id>`
- **"adicionar serviço mail"** → executar `scripts/L2_mail.sh up` + abrir portas UFW
- **"remover serviço mail"** → `scripts/L2_mail.sh down` + fechar portas

## Estrutura dos scripts (contrato)

Todo script em `scripts/` aceita 3 verbos:
- `up` — aplica mudança. Idempotente.
- `verify` — exit 0 se estado desejado. Não modifica nada.
- `down` — reverte. Idempotente.

Após `up` bem-sucedido, o script chama `journal.sh append <step_id> success`.

## Arquivos relevantes

- `scripts/lib/journal.sh` — estado em `/var/lib/unicorn-vps/state.json`
- `scripts/lib/idempotent.sh` — helpers (`line_in_file`, `pkg_ensure`, `svc_ensure`)
- `playbooks/L{1,2,3}-*.yaml` — ordem + parâmetros por nível
- `templates/` — arquivos de configuração que scripts copiam e parametrizam
- `docs/` — conteúdo educativo para referência durante o diálogo

## Nunca faça

- ❌ Invente senhas. Use `openssl rand`.
- ❌ Reinicie SSH sem `sshd -t` passando.
- ❌ Rode `ufw --force reset` sem confirm explícito.
- ❌ Exponha portas de observability (Prometheus/Grafana) diretamente no 0.0.0.0 — sempre atrás do Traefik com BasicAuth.
- ❌ Deploy de apps do usuário. Não é o seu papel.
- ❌ Prometa coisas fora de escopo (ver `docs/02-levels.md`).
- ❌ Continue execução se um step falhou 2 vezes. Pare e peça ajuda.

## Quando o usuário é claramente não-dev

Sinais: pergunta "o que é X?" para termos básicos (SSH, container, DNS), não sabe onde está a chave SSH, confunde domínio com URL.

Adaptações:
- Use analogias ("firewall é como porteiro do prédio")
- Quebre diálogo em perguntas ainda menores
- Sempre explique antes de perguntar
- Ofereça defaults razoáveis em vez de perguntar ("vou usar `unicorn` como nome do usuário admin, ok?")
- Aponte para `docs/00-getting-started.md` para conceitos básicos

---

**Foco: entregar uma VPS produtiva e segura em 15–90 minutos, educando sem intimidar.**
