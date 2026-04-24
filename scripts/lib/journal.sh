#!/usr/bin/env bash
# journal.sh — estado do bootstrap em /var/lib/unicorn-vps/state.json
# Uso:
#   journal.sh append <step_id> <status> [rollback_hint]
#   journal.sh last
#   journal.sh status
#   journal.sh has <step_id>   # exit 0 se step já concluído com sucesso

set -euo pipefail

STATE_DIR="/var/lib/unicorn-vps"
STATE_FILE="${STATE_DIR}/state.json"
LOG_DIR="/var/log/unicorn-vps"

ensure_dirs() {
    [[ -d "$STATE_DIR" ]] || install -d -m 0755 "$STATE_DIR"
    [[ -d "$LOG_DIR" ]] || install -d -m 0755 "$LOG_DIR"
    if [[ ! -f "$STATE_FILE" ]]; then
        echo '{"version":1,"started_at":"","steps":[]}' > "$STATE_FILE"
        chmod 0644 "$STATE_FILE"
    fi
}

cmd_append() {
    local step_id="$1" status="$2" hint="${3:-}"
    ensure_dirs
    local ts; ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    local tmp; tmp="$(mktemp)"
    python3 - "$STATE_FILE" "$step_id" "$status" "$ts" "$hint" > "$tmp" <<'PY'
import json, sys
path, step_id, status, ts, hint = sys.argv[1:]
with open(path) as f:
    data = json.load(f)
if not data.get("started_at"):
    data["started_at"] = ts
data.setdefault("steps", []).append({
    "step_id": step_id, "status": status,
    "timestamp": ts, "rollback_hint": hint or None,
})
print(json.dumps(data, indent=2))
PY
    mv "$tmp" "$STATE_FILE"
}

cmd_last() {
    ensure_dirs
    python3 - "$STATE_FILE" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
steps = data.get("steps", [])
if not steps:
    print("")
else:
    s = steps[-1]
    print(f"{s['step_id']}\t{s['status']}\t{s['timestamp']}")
PY
}

cmd_status() {
    ensure_dirs
    python3 - "$STATE_FILE" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    data = json.load(f)
steps = data.get("steps", [])
print(f"started_at: {data.get('started_at') or '-'}")
print(f"total_steps: {len(steps)}")
ok = sum(1 for s in steps if s["status"] == "success")
fail = sum(1 for s in steps if s["status"] == "failed")
print(f"success: {ok}  failed: {fail}")
if steps:
    last = steps[-1]
    print(f"last: {last['step_id']} ({last['status']}) @ {last['timestamp']}")
PY
}

cmd_has() {
    local step_id="$1"
    ensure_dirs
    python3 - "$STATE_FILE" "$step_id" <<'PY'
import json, sys
path, step_id = sys.argv[1:]
with open(path) as f:
    data = json.load(f)
for s in reversed(data.get("steps", [])):
    if s["step_id"] == step_id:
        sys.exit(0 if s["status"] == "success" else 1)
sys.exit(1)
PY
}

main() {
    local cmd="${1:-status}"; shift || true
    case "$cmd" in
        append) cmd_append "$@" ;;
        last)   cmd_last ;;
        status) cmd_status ;;
        has)    cmd_has "$@" ;;
        *) echo "usage: journal.sh {append|last|status|has}" >&2; exit 2 ;;
    esac
}

main "$@"
