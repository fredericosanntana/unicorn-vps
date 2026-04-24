#!/usr/bin/env bash
# verify.sh — checklist completo pós-bootstrap.
# Saída: tabela ✓/✗ por check; exit 0 se TUDO OK, 1 se qualquer ✗.
set -u
source "$(dirname "$0")/lib/idempotent.sh" 2>/dev/null || true

PASS=0
FAIL=0
RESULTS=()

check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then
        RESULTS+=("✓ ${name}")
        PASS=$((PASS+1))
    else
        RESULTS+=("✗ ${name}")
        FAIL=$((FAIL+1))
    fi
}

# ===== SSH =====
check "SSH: PasswordAuthentication=no" bash -c "sshd -T 2>/dev/null | grep -qx 'passwordauthentication no'"
check "SSH: PermitRootLogin != yes"    bash -c "! sshd -T 2>/dev/null | grep -qx 'permitrootlogin yes'"
check "SSH: PermitEmptyPasswords=no"   bash -c "sshd -T 2>/dev/null | grep -qx 'permitemptypasswords no'"
check "SSH: config file válido"        sshd -t

# ===== Admin user =====
if [[ -f /etc/unicorn-vps/config.yaml ]]; then
    ADMIN_USER=$(grep '^admin_user:' /etc/unicorn-vps/config.yaml 2>/dev/null | awk '{print $2}' | tr -d '"' || true)
    ADMIN_USER="${ADMIN_USER:-unicorn}"
else
    ADMIN_USER="unicorn"
fi
check "Admin user ${ADMIN_USER} existe" id -u "$ADMIN_USER"
check "Admin tem authorized_keys"       bash -c "[[ -s /home/${ADMIN_USER}/.ssh/authorized_keys ]]"

# ===== UFW =====
check "UFW instalado"              command -v ufw
check "UFW ativo"                  bash -c "ufw status 2>/dev/null | grep -q 'Status: active'"
check "UFW SSH allowed"            bash -c "ufw status 2>/dev/null | grep -qE '^22/tcp\\s+ALLOW'"
check "UFW HTTP allowed"           bash -c "ufw status 2>/dev/null | grep -qE '^80/tcp\\s+ALLOW'"
check "UFW HTTPS allowed"          bash -c "ufw status 2>/dev/null | grep -qE '^443/tcp\\s+ALLOW'"

# ===== fail2ban =====
check "fail2ban ativo"             systemctl is-active --quiet fail2ban
check "fail2ban jail sshd"         bash -c "fail2ban-client status sshd >/dev/null 2>&1"

# ===== unattended-upgrades =====
check "unattended-upgrades config" bash -c "[[ -f /etc/apt/apt.conf.d/20auto-upgrades ]]"
check "unattended-upgrades auto-reboot" bash -c "[[ -f /etc/apt/apt.conf.d/51unicorn-auto-reboot ]]"

# ===== Docker =====
check "Docker instalado"           command -v docker
check "Docker ativo"               systemctl is-active --quiet docker
check "Docker Compose plugin"      bash -c "docker compose version >/dev/null 2>&1"
check "daemon.json com no-new-privileges" bash -c "grep -q '\"no-new-privileges\": true' /etc/docker/daemon.json 2>/dev/null"
check "daemon.json com log rotation"      bash -c "grep -q 'max-size' /etc/docker/daemon.json 2>/dev/null"

# ===== Traefik =====
check "Container traefik rodando"  bash -c "docker ps --format '{{.Names}}' | grep -qx traefik"
check "Rede traefik_public"        bash -c "docker network ls --format '{{.Name}}' | grep -qx traefik_public"
check "Porta 80 escutando"         bash -c "ss -tlnp 2>/dev/null | grep -qE ':80\\s'"
check "Porta 443 escutando"        bash -c "ss -tlnp 2>/dev/null | grep -qE ':443\\s'"
check "acme.json perms 0600"       bash -c "stat -c '%a' /opt/unicorn-vps/traefik/data/acme.json 2>/dev/null | grep -qx 600"

# ===== Landing =====
check "Container landing rodando"  bash -c "docker ps --format '{{.Names}}' | grep -qx unicorn-landing"

# ===== Swap =====
check "Swap ativo"                 bash -c "swapon --show=NAME --noheadings 2>/dev/null | grep -q ."

# ===== Secrets permissions =====
if [[ -f /etc/unicorn-vps/secrets.env ]]; then
    check "secrets.env perms 0600" bash -c "stat -c '%a' /etc/unicorn-vps/secrets.env | grep -qx 600"
fi

# ===== Output =====
echo
echo "==================== VERIFY REPORT ===================="
printf '%s\n' "${RESULTS[@]}"
echo "======================================================="
echo "PASS: ${PASS}    FAIL: ${FAIL}"
echo

if (( FAIL > 0 )); then
    echo "⚠  ${FAIL} checks falharam. Veja acima os itens com ✗."
    exit 1
fi
echo "🦄 Tudo OK — VPS bootstrappada com sucesso."
exit 0
