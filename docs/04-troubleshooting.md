# 04 — Troubleshooting

## Como diagnosticar

```bash
# Estado do bootstrap
bash ~/.claude/skills/unicorn-vps/scripts/lib/journal.sh status

# Rodar verify completo
sudo bash ~/.claude/skills/unicorn-vps/scripts/verify.sh

# Logs do último step
ls -lt /var/log/unicorn-vps/ | head -5

# Ou simplesmente peça ao Claude:
claude
> verifique minha vps e me diga o que está errado
```

## Problemas comuns

### Perdi o acesso SSH depois do hardening

**Sintoma:** `ssh unicorn@vps` dá `Permission denied (publickey)`.

**Causas possíveis:**
1. Chave pública não foi copiada para `/home/unicorn/.ssh/authorized_keys`
2. Permissões erradas (tem que ser 700 no dir, 600 no arquivo)
3. `AllowUsers` no sshd não inclui o usuário

**Recovery:**
- Se ainda tem sessão root aberta: NÃO FECHE. Corrija:
  ```bash
  ls -la /home/unicorn/.ssh/
  # se vazio, copie sua chave:
  mkdir -p /home/unicorn/.ssh
  cp /root/.ssh/authorized_keys /home/unicorn/.ssh/
  chown -R unicorn:unicorn /home/unicorn/.ssh
  chmod 700 /home/unicorn/.ssh
  chmod 600 /home/unicorn/.ssh/authorized_keys
  ```
- Se não tem: use console web do provider (Hetzner/DO/etc sempre têm) para entrar como root e corrigir.
- Último recurso: `bash scripts/30_ssh_harden.sh down` para voltar à config padrão.

### UFW me trancou fora

**Sintoma:** SSH trava ou dá timeout.

**Causas:**
1. UFW enabled sem regra SSH (nunca deveria acontecer — skill garante ordem)
2. Regra SSH para porta errada

**Recovery:**
- Console web do provider
- `sudo ufw allow 22/tcp`
- Se pior: `sudo ufw disable` (destranca, mas desprotege — **reative depois**)

### Certificado Let's Encrypt não emite

**Sintoma:** `https://seusite.com` dá certificado do Traefik default (não confiável), ou warning de HSTS.

**Diagnóstico:**
```bash
docker logs traefik 2>&1 | grep -i acme | tail -20
```

**Causas comuns:**
1. DNS não resolve para o IP da VPS
   - `dig +short A seusite.com` deve retornar o IP da VPS
2. Porta 80 bloqueada (UFW ou provider firewall)
   - `curl -I http://seusite.com/` de outra máquina deve responder
3. Rate limit Let's Encrypt (5 falhas/hora no mesmo domínio)
   - Espere 1h ou use staging para testar
4. Email de contato inválido no ACME
5. Domínio em lista de bloqueio (raro)

**Fix:**
- Corrija DNS e espere 15min
- Se rate-limit: use ACME staging temporariamente:
  ```bash
  UNICORN_TEST_MODE=1 bash scripts/80_traefik.sh up
  ```
  Depois de validar, volte para produção removendo a flag.

### Containers reiniciam em loop

**Diagnóstico:**
```bash
docker ps -a
docker logs <container-name> --tail 50
docker inspect <container-name> | grep -A5 Health
```

**Causas comuns:**
- Porta em conflito
- Falta env var obrigatória
- Volume com permissão errada
- Healthcheck falhando

### Disco cheio

```bash
df -h /
du -sh /var/lib/docker/* 2>/dev/null | sort -hr | head -10
docker system df
```

**Fix (seguro):**
```bash
docker image prune -a    # remove imagens não usadas
docker container prune   # remove containers parados
docker volume prune      # CUIDADO: remove volumes não referenciados
```

**Nuclear (destrutivo, com confirm):**
```bash
docker system prune -a --volumes
```

Peça ao Claude para limpar com segurança:
> claude
> > meu disco está cheio, ajude a identificar o que remover com segurança

### fail2ban baniu meu IP

**Sintoma:** SSH trava súbito, curl para seusite.com trava.

**Fix (via console web):**
```bash
sudo fail2ban-client unban <SEU_IP>
# ou para ver quem está banido:
sudo fail2ban-client status sshd
```

Ajuste `bantime` em `/etc/fail2ban/jail.d/unicorn.local` se quiser períodos menores.

### Bootstrap parou no meio

A skill mantém journal em `/var/lib/unicorn-vps/state.json`. Reabra o Claude Code e diga:

> retome o bootstrap do unicorn-vps

O Claude lê o journal, mostra último step concluído, e continua.

Se quiser começar do zero (apaga estado, não apaga o que já foi instalado):
```bash
sudo mv /var/lib/unicorn-vps/state.json /var/lib/unicorn-vps/state.json.bak
```

### "Tudo quebrou, quero voltar do zero"

Opção 1 — **rollback controlado**:
```bash
sudo bash scripts/rollback.sh all
```

Opção 2 — **nuclear**: destrua a VPS no provider, crie nova, e bootstrapea de novo. Com L1, isso leva 15 minutos.

## Abrir uma issue

Se nenhuma das soluções acima funciona:

1. Capture:
   - Output de `sudo bash scripts/verify.sh`
   - Últimas 50 linhas de `/var/log/unicorn-vps/<step>.log` do step que falhou
   - `docker ps -a`
   - Sistema: `lsb_release -a && docker version && docker compose version`

2. Abra issue em [github.com/fredericosanntana/unicorn-vps/issues](https://github.com/fredericosanntana/unicorn-vps/issues) com o contexto acima.

**NÃO cole secrets** (senhas, tokens). Sanitize antes de postar.
