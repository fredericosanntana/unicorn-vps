# 01 — Por que cada hardening?

Este doc explica **por que** a skill faz cada hardening. Entender o motivo te ajuda a decidir quando customizar.

## Princípio geral: *defesa em profundidade*

Nenhuma camada de segurança é perfeita. A ideia é empilhar várias camadas: mesmo que uma falhe, as outras seguram.

---

## SSH: chave em vez de senha

**O que fazemos:** `PasswordAuthentication no` e `PermitRootLogin prohibit-password`.

**Por quê:** ~99% dos ataques a VPS são **brute force de senha SSH**. Bots varrem IPs tentando `root/admin/123456` o dia inteiro.

Com chave SSH (ed25519):
- Impossível chutar por força bruta (chave tem 256 bits de entropia)
- Você não "esquece" e tampouco "digita errado" em cafeteria
- Rotacionar é mudar 1 arquivo

**Impacto:** tentativas de SSH caem ~100%. Seu `/var/log/auth.log` fica limpo.

---

## Admin user não-root + sudo

**O que fazemos:** criamos usuário `unicorn` (ou nome que você escolher), adicionamos sua SSH pubkey, e damos sudo sem senha.

**Por quê:**
- Auditoria: comandos ficam logados por usuário, não só "root"
- Separação: erro humano como admin comum é limitado; como root, apaga o servidor
- Convenção: scripts em containers/CI esperam user não-root

**Trade-off:** "sudo sem senha" é conveniente mas teoricamente menos seguro. Mitigamos com: (a) chave SSH forte, (b) `AllowUsers root <admin>` no sshd, (c) fail2ban + UFW.

---

## UFW firewall default-deny

**O que fazemos:** bloqueia tudo, libera apenas SSH, HTTP, HTTPS.

**Por quê:** sem firewall, **qualquer porta** que um container abrir fica exposta ao mundo. Exemplo real: você sobe PostgreSQL com porta 5432 publicada, alguém descobre, roda dicionário de senhas, exfiltra seus dados. Com UFW default-deny, a porta 5432 fica invisível externamente mesmo que o container a abra.

**Regra mental:** toda porta aberta deve ter um motivo explícito. Se não sabe por que está aberta, feche.

---

## fail2ban

**O que fazemos:** baneia IPs com 3+ tentativas SSH falhas em 10min (jail `sshd`); baneia recidivos por 1 semana (jail `recidive`).

**Por quê:** mesmo com chave-only, bots insistem. fail2ban automaticamente bloqueia IPs via iptables após N falhas, reduzindo ruído de log e carga de CPU.

Também ativamos jail `traefik-auth` (L2+) para proteger o dashboard do Traefik.

---

## unattended-upgrades

**O que fazemos:** instala **security updates** diariamente; reboota 04:00 se o kernel/libs críticas mudaram.

**Por quê:** CVEs de alta severidade saem com frequência. Sem auto-update, sua VPS fica vulnerável a exploits conhecidos semanas depois do patch. Com auto-update, você pega o patch dentro de 24h sem pensar.

**Trade-off:** auto-reboot pode interromper serviços por ~30s. Mitigamos com `live-restore:true` no Docker (containers continuam durante restart do daemon) e horário 04:00 (baixo tráfego).

---

## Docker daemon.json com flags de segurança

**O que fazemos:** `no-new-privileges:true`, `userland-proxy:false`, `live-restore:true`, log rotation 10MB × 3.

**Por quê:**
- `no-new-privileges:true`: container **não pode ganhar privilégios** via setuid/setgid. Mata uma classe inteira de escapes.
- `userland-proxy:false`: tráfego vai direto via iptables (mais rápido, menos superfície).
- `live-restore:true`: containers continuam rodando se o Docker daemon reiniciar/cair.
- `log-driver: json-file` com rotação: evita que logs de container lotem o disco (problema real em VPS pequenas).

---

## TLS automático via Let's Encrypt (Traefik)

**O que fazemos:** Traefik emite e renova certificados Let's Encrypt automaticamente via ACME HTTP-01. HSTS obrigatório. Redirect 80→443.

**Por quê:** HTTPS é obrigatório — navegadores mostram warning em HTTP, SEO penaliza, clientes não confiam. Let's Encrypt torna gratuito + automático.

**HSTS** diz ao navegador "essa origem é sempre HTTPS pelos próximos 365 dias" — evita downgrade attacks.

---

## Dashboard Traefik atrás de BasicAuth

**O que fazemos:** dashboard em `traefik.seudominio.com` protegido por usuário/senha gerados aleatoriamente (senha gravada em `/etc/unicorn-vps/secrets.env`).

**Por quê:** dashboard revela **toda a topologia** da sua infra (containers, rotas, certs). Expor raw é dar o mapa ao atacante. BasicAuth + TLS é o mínimo aceitável.

---

## Secrets em `.env` com perms 600

**O que fazemos:** arquivos `.env` (credenciais, tokens) ficam com permissão `600` (só owner lê/escreve) e owner é o admin user, não root.

**Por quê:** permissões erradas (`644`) significam que **qualquer usuário** da VPS lê seus secrets. Em servidores multi-usuário isso é crítico. Mesmo com 1 usuário, 600 é higiene.

**Opt-in em L2+:** `age` (https://age-encryption.org) criptografa `.env` em repouso. Você só descriptografa quando vai usar.

---

## Swap file + swappiness=10

**O que fazemos:** 2GB de swap + `vm.swappiness=10`.

**Por quê:**
- Sem swap, VPS de 1GB morre quando Docker/Traefik picam. OOM-killer mata processos aleatórios.
- Com swap, overflow vai pra disco (lento, mas não mata).
- `swappiness=10` diz ao kernel "só use swap se precisar muito" (default é 60, que swappa demais em VPS com disco lento).

---

## O que NÃO fazemos (e por quê)

- **Não mudamos porta SSH de 22.** Security by obscurity é fraco; fail2ban + chave-only já mata brute force. Porta custom só atrapalha sua vida.
- **Não usamos 2FA em SSH.** Chave SSH já é fator único forte. 2FA adiciona fragilidade (app no celular, perda do device).
- **Não rodamos auditd em L1.** Pesado em disco/CPU para VPS pequena. Liberamos em L2+.
- **Não fazemos Docker rootless em L1.** Rootless tem limitações de rede e complexidade; ligamos opt-in em L3.
- **Não instalamos WAF (ModSecurity etc).** Overhead alto, manutenção constante. Para L1/L2, Traefik + rate-limit + fail2ban são suficientes.

---

## Se você quiser mais

- L2 liga **auditd**, **SSH rate-limit**, **sysctl kernel hardening**
- L3 oferece **Docker rootless (opt-in)**, **AIDE integrity**, **log shipping**
- Para casos críticos (fintech, dados de saúde), considere camadas extra: WAF, SIEM, PAM, VPN gerenciada. Esta skill cobre **startup pré-seed até ~1k usuários ativos**.
