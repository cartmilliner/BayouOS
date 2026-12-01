#!/usr/bin/env bash
# Boot a BayouOS ISO in QEMU/KVM with a window, logging the serial console
# to demo/logs/ so the full kernel + systemd boot is recorded.
#
#   ./source/tools/run-vm.sh [path/to.iso] [bios|uefi]
#
# Needs: qemu-system-x86_64 (and edk2-ovmf / ovmf for uefi mode)
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ISO="${1:-$(ls -t "${REPO_ROOT}"/out/bayouos-*.iso 2>/dev/null | head -1)}"
MODE="${2:-bios}"
[[ -f ${ISO} ]] || { echo "No ISO found. Build first or pass a path." >&2; exit 1; }

LOG_DIR="${REPO_ROOT}/demo/logs"
mkdir -p "${LOG_DIR}"
STAMP=$(date +%Y%m%d-%H%M%S)
SERIAL_LOG="${LOG_DIR}/serial-${MODE}-${STAMP}.log"

ACCEL=(-machine q35)
[[ -w /dev/kvm ]] && ACCEL=(-machine q35,accel=kvm -cpu host)

FW=()
if [[ ${MODE} == uefi ]]; then
  for f in /usr/share/edk2/x64/OVMF.4m.fd /usr/share/OVMF/OVMF_CODE.fd \
           /usr/share/ovmf/OVMF.fd /usr/share/edk2/ovmf/OVMF_CODE.fd; do
    [[ -f $f ]] && { FW=(-bios "$f"); break; }
  done
  [[ ${#FW[@]} -gt 0 ]] || { echo "OVMF firmware not found (install ovmf / edk2-ovmf)" >&2; exit 1; }
fi

echo "Booting ${ISO} (${MODE}); serial console -> ${SERIAL_LOG}"
exec qemu-system-x86_64 "${ACCEL[@]}" "${FW[@]}" \
  -m 2048 -smp 2 \
  -cdrom "${ISO}" -boot d \
  -nic user,model=virtio-net-pci \
  -vga std -display default \
  -serial "file:${SERIAL_LOG}"
