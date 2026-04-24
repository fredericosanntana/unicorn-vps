#!/usr/bin/env bash
# Cria VM Multipass local para testar bootstrap sem queimar VPS real.
# Requisito: multipass instalado (https://multipass.run)
set -euo pipefail

VM_NAME="${VM_NAME:-unicorn-test}"
UBUNTU="${UBUNTU:-22.04}"
MEMORY="${MEMORY:-2G}"
CPUS="${CPUS:-2}"
DISK="${DISK:-20G}"

if ! command -v multipass >/dev/null; then
    echo "multipass não instalado. Install: https://multipass.run"
    exit 1
fi

if multipass info "$VM_NAME" >/dev/null 2>&1; then
    echo "VM '$VM_NAME' já existe. Para recriar: multipass delete $VM_NAME && multipass purge"
    exit 0
fi

echo "Lançando VM $VM_NAME (Ubuntu $UBUNTU, $CPUS CPUs, $MEMORY RAM, $DISK disk)..."
multipass launch "$UBUNTU" \
    --name "$VM_NAME" \
    --memory "$MEMORY" \
    --cpus "$CPUS" \
    --disk "$DISK"

echo
echo "VM pronta. Próximos passos:"
echo
echo "  # Entrar na VM"
echo "  multipass shell $VM_NAME"
echo
echo "  # Dentro da VM, instalar o repo local:"
echo "  git clone https://github.com/fredericosanntana/unicorn-vps /tmp/unicorn-vps"
echo "  cd /tmp/unicorn-vps"
echo "  sudo UNICORN_TEST_MODE=1 bash scripts/00_preflight.sh up"
echo
echo "  # Para destruir depois:"
echo "  multipass delete $VM_NAME && multipass purge"
