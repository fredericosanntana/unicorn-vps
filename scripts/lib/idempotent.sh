#!/usr/bin/env bash
# idempotent.sh — helpers para operações idempotentes
# Source este arquivo: source "$(dirname "$0")/lib/idempotent.sh"

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LIB_DIR="${SCRIPT_DIR}"
JOURNAL="${LIB_DIR}/journal.sh"
LOG_DIR="/var/log/unicorn-vps"
CONFIG_DIR="/etc/unicorn-vps"
CONFIG_FILE="${CONFIG_DIR}/config.yaml"
SECRETS_FILE="${CONFIG_DIR}/secrets.env"

log() { echo "[$(date -u +%H:%M:%S)] $*"; }
err() { echo "[$(date -u +%H:%M:%S)] ERROR: $*" >&2; }
die() { err "$*"; exit 1; }

is_root() { [[ $EUID -eq 0 ]]; }

require_root() {
    is_root || die "Este script precisa rodar como root (use sudo)."
}

# line_in_file <path> <regex> <line>
# Garante que a linha existe. Se regex bate, substitui; senão, anexa.
line_in_file() {
    local path="$1" regex="$2" line="$3"
    [[ -f "$path" ]] || touch "$path"
    if grep -qE "$regex" "$path"; then
        if ! grep -qxF "$line" "$path"; then
            sed -i "s|$regex|$line|" "$path"
        fi
    else
        printf '%s\n' "$line" >> "$path"
    fi
}

# pkg_ensure <pkg1> [pkg2 ...]
pkg_ensure() {
    local missing=()
    for p in "$@"; do
        dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p")
    done
    if (( ${#missing[@]} )); then
        log "apt install: ${missing[*]}"
        DEBIAN_FRONTEND=noninteractive apt-get update -qq
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing[@]}"
    fi
}

# svc_ensure <service> [enabled|disabled]
svc_ensure() {
    local svc="$1" want="${2:-enabled}"
    case "$want" in
        enabled)
            systemctl is-enabled --quiet "$svc" 2>/dev/null || systemctl enable "$svc"
            systemctl is-active --quiet "$svc" 2>/dev/null || systemctl start "$svc"
            ;;
        disabled)
            systemctl is-active --quiet "$svc" 2>/dev/null && systemctl stop "$svc" || true
            systemctl is-enabled --quiet "$svc" 2>/dev/null && systemctl disable "$svc" || true
            ;;
        *) die "svc_ensure: estado inválido '$want'" ;;
    esac
}

# gen_secret <bytes>
gen_secret() {
    local bytes="${1:-32}"
    openssl rand -hex "$bytes"
}

# load_config — carrega /etc/unicorn-vps/config.yaml em vars BASH via yq (ou python fallback)
load_config() {
    [[ -f "$CONFIG_FILE" ]] || return 0
    if command -v yq >/dev/null 2>&1; then
        eval "$(yq e '. | to_entries | .[] | "UNICORN_" + (.key | upcase) + "=" + (.value | tostring | @sh)' "$CONFIG_FILE")"
    else
        eval "$(python3 -c "
import yaml, shlex, sys
with open('$CONFIG_FILE') as f:
    d = yaml.safe_load(f) or {}
for k, v in d.items():
    print(f'UNICORN_{k.upper()}={shlex.quote(str(v))}')
")"
    fi
    export $(compgen -v UNICORN_) 2>/dev/null || true
}

# save_config <key> <value>
save_config() {
    local key="$1" value="$2"
    install -d -m 0755 "$CONFIG_DIR"
    [[ -f "$CONFIG_FILE" ]] || echo "# unicorn-vps config" > "$CONFIG_FILE"
    python3 - "$CONFIG_FILE" "$key" "$value" <<'PY'
import sys, yaml
path, key, value = sys.argv[1:]
try:
    with open(path) as f:
        d = yaml.safe_load(f) or {}
except Exception:
    d = {}
# coerce simple types
if value.lower() in ("true","false"):
    value = value.lower() == "true"
elif value.isdigit():
    value = int(value)
d[key] = value
with open(path, "w") as f:
    yaml.safe_dump(d, f, default_flow_style=False, sort_keys=True)
PY
    chmod 0644 "$CONFIG_FILE"
}

# save_secret <key> <value> — grava em /etc/unicorn-vps/secrets.env (perms 600)
save_secret() {
    local key="$1" value="$2"
    install -d -m 0755 "$CONFIG_DIR"
    if [[ ! -f "$SECRETS_FILE" ]]; then
        touch "$SECRETS_FILE"
        chmod 0600 "$SECRETS_FILE"
    fi
    line_in_file "$SECRETS_FILE" "^${key}=" "${key}=${value}"
    chmod 0600 "$SECRETS_FILE"
}

# setup_step_log <step_id>  — cria arquivo de log e redireciona stdout/stderr para tee
setup_step_log() {
    local step_id="$1"
    install -d -m 0755 "$LOG_DIR"
    local log_file="${LOG_DIR}/${step_id}-$(date -u +%Y%m%dT%H%M%SZ).log"
    exec > >(tee -a "$log_file") 2>&1
    log "log: $log_file"
}

# journal_ok <step_id> — marca step como sucesso no journal
journal_ok() {
    "$JOURNAL" append "$1" success "${2:-}"
}

# journal_fail <step_id>
journal_fail() {
    "$JOURNAL" append "$1" failed "${2:-}"
}

# dispatch <step_id> — roteia up/verify/down com logging e journal
# Requer que script que sourcou defina funções: step_up, step_verify, step_down
dispatch() {
    local step_id="$1" verb="${2:-up}"
    case "$verb" in
        up)
            setup_step_log "$step_id"
            log "==> ${step_id} UP"
            if step_up; then
                journal_ok "$step_id"
                log "==> ${step_id} OK"
            else
                local rc=$?
                journal_fail "$step_id"
                err "==> ${step_id} FAILED (exit $rc)"
                exit $rc
            fi
            ;;
        verify)
            step_verify
            ;;
        down)
            setup_step_log "${step_id}-down"
            log "==> ${step_id} DOWN"
            step_down
            log "==> ${step_id} DOWN OK"
            ;;
        *)
            echo "usage: $0 {up|verify|down}" >&2
            exit 2
            ;;
    esac
}
