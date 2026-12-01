#!/usr/bin/env bash
# Build BayouOS from ANY Linux host (Ubuntu, Fedora, WSL2, ...) using an
# official Arch Linux container. Requires Docker. The container must be
# --privileged because mkarchiso mounts filesystems while building.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker run --rm --privileged \
  -v "${REPO_ROOT}:/bayouos" \
  -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  -e WORK_DIR=/tmp/bayouos-work \
  -w /bayouos \
  archlinux:latest \
  bash -c 'pacman -Syu --noconfirm --needed archiso grub && ./source/build.sh'

echo "ISO is in ${REPO_ROOT}/out/"
