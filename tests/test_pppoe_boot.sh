#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/test.conf" <<'EOF'
ENABLE_PPPOE=yes
PPPOE_USERNAME=testuser
PPPOE_PASSWORD=testpass
PPPOE_INTERFACE=eth0
EOF

mkdir -p "$TMP_DIR/out"
PPPOE_SKIP_PACKAGE_INSTALL=1 \
PPPOE_OUTPUT_DIR="$TMP_DIR/out" \
PPPOE_SYSTEMD_DIR="$TMP_DIR/systemd" \
PPPOE_SYSTEMD_UNIT_FILE="$TMP_DIR/systemd/djspot-pppoe.service" \
DJSPOT_PACKAGE_MANAGER=apt \
PATH="$PATH" \
source "$ROOT_DIR/modules/common.sh"
source "$ROOT_DIR/modules/pppoe.sh"
pppoe_install "$TMP_DIR/test.conf"

if [[ ! -f "$TMP_DIR/systemd/djspot-pppoe.service" ]]; then
    echo "expected systemd service was not generated" >&2
    exit 1
fi

if ! grep -q 'Before=asl.service asterisk.service hamvoip.service allstar.service' "$TMP_DIR/systemd/djspot-pppoe.service"; then
    echo "expected startup ordering was not written" >&2
    exit 1
fi

echo "pppoe boot ordering test passed"
