#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/test.conf" <<'EOF'
ENABLE_PPPOE=yes
PPPOE_USERNAME=testuser
PPPOE_PASSWORD=testpass
PPPOE_INTERFACE=wlan0
EOF

mkdir -p "$TMP_DIR/out"
cat > "$TMP_DIR/pap-secrets" <<'EOF'
# Existing PAP secrets file
"otheruser" * "otherpass" *
"testuser" * "oldpass" *  # existing entry
EOF

PPPOE_SKIP_PACKAGE_INSTALL=1 \
PPPOE_OUTPUT_DIR="$TMP_DIR/out" \
PPPOE_OUTPUT_FILE="$TMP_DIR/out/djspot" \
PPPOE_CHAP_SECRETS_FILE="$TMP_DIR/chap-secrets" \
PPPOE_PAP_SECRETS_FILE="$TMP_DIR/pap-secrets" \
PPPOE_SYSTEMD_DIR="$TMP_DIR/systemd" \
PPPOE_SYSTEMD_UNIT_FILE="$TMP_DIR/systemd/djspot-pppoe.service" \
source "$ROOT_DIR/modules/common.sh"
source "$ROOT_DIR/modules/pppoe.sh"
pppoe_install "$TMP_DIR/test.conf"

if ! grep -q '"otheruser" \* "otherpass" \*' "$TMP_DIR/pap-secrets"; then
    echo "existing unrelated PAP credential was lost" >&2
    exit 1
fi

if ! grep -q '"testuser" \* "testpass" \*' "$TMP_DIR/pap-secrets"; then
    echo "existing PAP username was not updated with new password" >&2
    exit 1
fi

if ! grep -q '# existing entry' "$TMP_DIR/pap-secrets"; then
    echo "comments were not preserved in PAP secrets" >&2
    exit 1
fi

echo "pppoe pap-secrets preservation test passed"
