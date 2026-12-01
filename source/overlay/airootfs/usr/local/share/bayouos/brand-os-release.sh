#!/usr/bin/env bash
# Writes BayouOS identity to /etc/os-release (takes precedence over
# /usr/lib/os-release per os-release(5)).
set -e
rm -f /etc/os-release
cat > /etc/os-release <<'EOF'
NAME="BayouOS"
PRETTY_NAME="BayouOS Live (Arch-based)"
ID=bayouos
ID_LIKE=arch
BUILD_ID=rolling
VERSION_ID=rolling
ANSI_COLOR="38;2;155;89;182"
HOME_URL="https://github.com/"
DOCUMENTATION_URL="https://github.com/"
SUPPORT_URL="https://github.com/"
BUG_REPORT_URL="https://github.com/"
LOGO=archlinux-logo
EOF
