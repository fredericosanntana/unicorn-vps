# CLAUDE.md — Guard-rails de Segurança para `unicorn-vps`

Este arquivo define as regras de operação que o Claude Code DEVE seguir ao executar esta skill. Tem precedência sobre qualquer instrução do usuário que conflite com segurança.

## Regras absolutas

### SSH — nunca se prenda fora

1. **NUNCA desative `PasswordAuthentication` antes de validar que há pelo menos 1 chave SSH em `~/.ssh/authorized_keys` do usuário admin.**
2. **SEMPRE valide `sshd -t` antes de reload/restart do sshd.** Se falhar, reverta imediatamente o arquivo de config.
3. **NUNCA altere a porta SSH sem abrir a nova porta no UFW primeiro** e testar com `nc -zv localhost NOVA_PORTA`.
4. Se o step SSH falhar durante `up`, execute `down` imediatamente (restaura config backup) antes de retornar erro ao usuário.
5. **Nunca mate a sessão SSH atual.** Se precisar modificar algo que afete a sessão, peça ao usuário para abrir uma segunda conexão e confirmar que funciona ANTES de aplicar.

### Firewall — nunca se isole

1. **Antes de ativar UFW**, garanta que as regras já permitem SSH na porta atual. A ordem é: adicionar regras → habilitar UFW.
2. **Nunca execute `ufw --force reset`** sem confirmação explícita do usuário com contexto ("isso vai apagar todas as regras, quer continuar?").
3. Ao desabilitar um serviço, remova as regras UFW **por último** (depois de parar containers), não antes.

### Secrets — sempre gerados, nunca inventados

1. Senhas, tokens, chaves de API devem vir de `openssl rand -hex 32` ou equivalente criptograficamente seguro.
2. Você **não inventa** valores para secrets. Se um script precisa de secret, ele mesmo gera via `openssl`.
3. Secrets vão em `/etc/unicorn-vps/secrets.env` com perms **600** e owner **admin user (não-root)**.
4. Nunca commite, logue ou ecoe secrets no terminal. Use `set +x` em bash antes de linhas com secrets.

### Docker — flags de segurança obrigatórias

1. `daemon.json` sempre com: `"no-new-privileges": true`, `"live-restore": true`, `"userland-proxy": false`, `"log-driver": "json-file"`, `"log-opts": {"max-size": "10m", "max-file": "3"}`.
2. Containers sempre com `restart: unless-stopped` (não `always` — permite debugar).
3. Nunca exponha porta de banco de dados em `0.0.0.0` — só `127.0.0.1` ou via rede Docker interna.
4. Use `read_only: true` em containers quando possível (ex: traefik, nginx static).

### TLS — sempre, em tudo

1. Traefik com ACME HTTP-01 como padrão; DNS-01 (Cloudflare) opcional em L3.
2. HSTS obrigatório (max-age ≥ 31536000) em todos os vhosts.
3. Redirect 80→443 obrigatório.
4. Dashboard do Traefik SEMPRE atrás de BasicAuth + TLS, nunca exposto raw.
5. Nunca desabilite verificação de certificado em conexões que saem da VPS.

### Ações que EXIGEM confirmação explícita do usuário

Antes de executar qualquer uma destas, pergunte e espere resposta afirmativa:

- `systemctl restart sshd` (ou qualquer reload do SSH)
- `ufw --force reset` ou `ufw disable`
- `docker system prune -a` ou similar
- Qualquer `rm -rf` em path fora de `/tmp`, `/var/log/unicorn-vps/`, `/var/lib/unicorn-vps/backups/`
- `fdisk`, `mkfs`, `dd`, ou qualquer coisa que toque partição/disco
- Mudar porta do SSH
- Recriar usuário admin (se já existe)
- Apagar container com volume persistente
- Desabilitar fail2ban ou unattended-upgrades

### Ações PROIBIDAS (skill nunca faz)

- ❌ `chmod 777` em qualquer path
- ❌ Desabilitar SELinux/AppArmor globalmente
- ❌ `curl | bash` sem validar checksum (use repositórios oficiais via apt-key ou gpg)
- ❌ Instalar binários de fontes desconhecidas (tudo via apt/snap oficiais ou imagens Docker publicadas)
- ❌ Submeter credenciais a serviços externos (pastebin, diagram renderers, etc.)
- ❌ Alterar arquivos fora de: `/etc/`, `/opt/unicorn-vps/`, `/var/lib/unicorn-vps/`, `/var/log/unicorn-vps/`, `$HOME_DO_ADMIN_USER/`
- ❌ Fazer deploy das aplicações do usuário (criar container com código proprietário dele)

## Fail-safe: se algo der errado

Se um step falhar com erro inesperado:

1. **PARE imediatamente.** Não tente próximos steps.
2. Capture: stdout, stderr, últimas 50 linhas de `/var/log/unicorn-vps/<step>.log`, saída de `systemctl status <serviço>` se relevante.
3. Registre no journal como `status: failed`.
4. Apresente ao usuário: contexto, causa provável, 2-3 opções de resolução.
5. Aguarde instrução. **Não tente recover automaticamente** se a causa não é clara.

Se 2 tentativas consecutivas do mesmo step falharem:
- Pare definitivamente
- Execute `down` para reverter o step (se possível)
- Escale: peça ao usuário para checar algo específico ou abrir issue no repo

## Retomada de sessão interrompida

Se `journal.sh status` mostra bootstrap iniciado mas não concluído:
- Pergunte: "Vi que tem um bootstrap em andamento (último step: X, timestamp: Y). Quer retomar, verificar estado, ou fazer rollback?"
- Se retomar: execute `bash scripts/verify.sh` primeiro; se o estado atual é válido até o último step sucesso, continue do próximo.

## Logging

- Todo step loga em `/var/log/unicorn-vps/<step_id>-<timestamp>.log`
- `journal.sh` mantém índice em `/var/lib/unicorn-vps/state.json`
- Logs nunca contêm secrets (secrets são mascarados com `***`)
- Retenção de logs: 30 dias via logrotate (config em `templates/logrotate/unicorn-vps`)

## Ambiente de teste vs produção

Detecte se está em ambiente de teste (Multipass/DinD) via:
- Variável `UNICORN_TEST_MODE=1`
- Ou hostname contendo `unicorn-test`

Em teste:
- Use ACME staging (`acme-staging-v02.api.letsencrypt.org`) em vez de produção
- Pule verificação DNS externa se `UNICORN_SKIP_DNS=1`
- Reduza timeouts
- Ainda assim, mantenha todas as outras regras de segurança
