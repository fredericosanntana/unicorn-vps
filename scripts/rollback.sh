#!/usr/bin/env bash
# rollback.sh — reverte steps lendo o journal.
# Uso:
#   rollback.sh last           # reverte último step com sucesso
#   rollback.sh <step_id>      # reverte step específico
#   rollback.sh all            # reverte TODOS os steps (confirmação obrigatória)
set -euo pipefail
source "$(dirname "$0")/lib/idempotent.sh"
require_root

STATE_FILE="/var/lib/unicorn-vps/state.json"
SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"

[[ -f "$STATE_FILE" ]] || die "state.json não encontrado. Nada para reverter."

list_successful_steps() {
    python3 - "$STATE_FILE" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
steps = [s["step_id"] for s in data.get("steps", []) if s["status"] == "success"]
# dedup keeping last occurrence order
seen, uniq = set(), []
for s in reversed(steps):
    if s not in seen:
        seen.add(s); uniq.append(s)
for s in uniq:
    print(s)
PY
}

revert_step() {
    local step_id="$1"
    local script="${SCRIPTS_DIR}/${step_id}.sh"
    if [[ ! -x "$script" ]]; then
        err "script ${script} não encontrado ou não executável"
        return 1
    fi
    log "Revertendo ${step_id}..."
    if "$script" down; then
        log "✓ ${step_id} revertido"
        # marca no journal
        bash "${SCRIPTS_DIR}/lib/journal.sh" append "${step_id}" "reverted"
    else
        err "✗ ${step_id} falhou ao reverter"
        return 1
    fi
}

cmd="${1:-last}"
case "$cmd" in
    last)
        last_step="$(list_successful_steps | head -n1 || true)"
        [[ -n "$last_step" ]] || die "Nenhum step com sucesso para reverter."
        echo "Último step: ${last_step}"
        read -r -p "Reverter? (s/N): " ans
        [[ "$ans" =~ ^[sSyY]$ ]] || { log "cancelado"; exit 0; }
        revert_step "$last_step"
        ;;
    all)
        echo "ATENÇÃO: vai reverter TODOS os steps com sucesso:"
        list_successful_steps | sed 's/^/  - /'
        read -r -p "Confirma? Digite 'reverter tudo' para continuar: " ans
        [[ "$ans" == "reverter tudo" ]] || { log "cancelado"; exit 0; }
        while read -r step; do
            revert_step "$step" || log "continuando..."
        done < <(list_successful_steps)
        ;;
    *)
        # step_id específico
        revert_step "$cmd"
        ;;
esac
