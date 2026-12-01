#!/usr/bin/env bash
# =============================================================================
#  BayouOS build script
#  Forks the official Arch Linux "releng" archiso profile at build time and
#  applies the BayouOS overlay (branding, packages, system modifications),
#  then runs mkarchiso to produce a bootable hybrid BIOS/UEFI ISO.
#
#  Usage (on Arch Linux, as root):   sudo ./source/build.sh
#  Usage (any Linux with Docker):    ./source/build-docker.sh
#
#  Outputs:  out/bayouos-<version>-x86_64.iso  (+ .sha256)
#            out/build.log
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
OVERLAY="${SCRIPT_DIR}/overlay"
RELENG="${RELENG:-/usr/share/archiso/configs/releng}"
WORK_DIR="${WORK_DIR:-${REPO_ROOT}/work}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/out}"
PROFILE="${WORK_DIR}/profile"

# Kernel parameters added to every boot entry (serial console => boot logs
# can be captured from a VM for the demo; tty0 last => primary console stays
# the screen).
EXTRA_CMDLINE="console=ttyS0,115200 console=tty0"

log() { printf '\033[1;35m[BayouOS]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[BayouOS] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

[[ ${EUID} -eq 0 ]] || die "mkarchiso must run as root (use sudo, or build-docker.sh)."
command -v mkarchiso >/dev/null || die "archiso is not installed: pacman -S archiso"
[[ -d ${RELENG} ]] || die "releng profile not found at ${RELENG}"

mkdir -p "${OUT_DIR}"
exec > >(tee "${OUT_DIR}/build.log") 2>&1

log "archiso version: $(pacman -Q archiso 2>/dev/null || echo unknown)"
log "Forking releng profile from ${RELENG}"
rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}"
cp -a "${RELENG}" "${PROFILE}"

# ---------------------------------------------------------------------------
# 1. Identity: name, label, publisher (profiledef.sh)
# ---------------------------------------------------------------------------
log "Applying BayouOS identity to profiledef.sh"
sed -i \
  -e 's|^iso_name=.*|iso_name="bayouos"|' \
  -e 's|^iso_label=.*|iso_label="BAYOUOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"|' \
  -e 's|^iso_publisher=.*|iso_publisher="BayouOS Project <https://github.com/>"|' \
  -e 's|^iso_application=.*|iso_application="BayouOS Live - developer and sysadmin toolkit"|' \
  "${PROFILE}/profiledef.sh"
# Extra file permissions for our scripts (profiledef.sh is sourced as bash).
cat "${OVERLAY}/profiledef.append.sh" >> "${PROFILE}/profiledef.sh"

# ---------------------------------------------------------------------------
# 2. Packages
# ---------------------------------------------------------------------------
log "Adding BayouOS packages"
sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "${OVERLAY}/packages.bayouos" >> "${PROFILE}/packages.x86_64"
sort -u -o "${PROFILE}/packages.x86_64" "${PROFILE}/packages.x86_64"
log "Total packages: $(wc -l < "${PROFILE}/packages.x86_64")"

# ---------------------------------------------------------------------------
# 3. Root filesystem overlay (configs, branding, services, scripts)
# ---------------------------------------------------------------------------
log "Merging airootfs overlay"
cp -a "${OVERLAY}/airootfs/." "${PROFILE}/airootfs/"

# ---------------------------------------------------------------------------
# 4. Boot loader branding + kernel command line
# ---------------------------------------------------------------------------
log "Rebranding boot menus (syslinux / systemd-boot / GRUB)"
shopt -s nullglob globstar
boot_files=(
  "${PROFILE}"/syslinux/*.cfg
  "${PROFILE}"/efiboot/**/*.conf
  "${PROFILE}"/grub/*.cfg
)
for f in "${boot_files[@]}"; do
  sed -i \
    -e 's/Arch Linux install medium/BayouOS live/g' \
    -e 's/Arch Linux/BayouOS/g' \
    -e "/archisobasedir/ s|\$| ${EXTRA_CMDLINE}|" \
    "$f"
done
# BIOS boot splash
if [[ -f ${OVERLAY}/boot/splash.png && -d ${PROFILE}/syslinux ]]; then
  cp "${OVERLAY}/boot/splash.png" "${PROFILE}/syslinux/splash.png"
fi
# Purple menu highlight in syslinux (menu color sel)
for f in "${PROFILE}"/syslinux/archiso_head.cfg; do
  [[ -f $f ]] && sed -i 's/^MENU COLOR sel .*/MENU COLOR sel           7;37;40    #ffffffff #a0702080 std/' "$f"
done

# Save the fully-merged profile for inspection / grading
rm -rf "${OUT_DIR}/merged-profile"
cp -a "${PROFILE}" "${OUT_DIR}/merged-profile"

# ---------------------------------------------------------------------------
# 5. Build
# ---------------------------------------------------------------------------
log "Running mkarchiso (this takes 10-30 minutes)"
mkarchiso -v -w "${WORK_DIR}/mkarchiso" -o "${OUT_DIR}" "${PROFILE}"

cd "${OUT_DIR}"
for iso in bayouos-*.iso; do
  sha256sum "${iso}" > "${iso}.sha256"
  log "Built ${OUT_DIR}/${iso} ($(du -h "${iso}" | cut -f1))"
done

if [[ -n ${HOST_UID:-} ]]; then
  chown -R "${HOST_UID}:${HOST_GID:-${HOST_UID}}" "${OUT_DIR}"
fi
log "Done."
