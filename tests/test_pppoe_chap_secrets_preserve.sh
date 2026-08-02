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
cat > "$TMP_DIR/chap-secrets" <<'EOF'
# Existing secrets file
"otheruser" * "otherpass" *
"testuser" * "oldpass" *  # existing entry
EOF

PPPOE_SKIP_PACKAGE_INSTALL=1 \
PPPOE_OUTPUT_DIR="$TMP_DIR/out" \
PPPOE_OUTPUT_FILE="$TMP_DIR/out/djspot" \
PPPOE_CHAP_SECRETS_FILE="$TMP_DIR/chap-secrets" \
PPPOE_SYSTEMD_DIR="$TMP_DIR/systemd" \
PPPOE_SYSTEMD_UNIT_FILE="$TMP_DIR/systemd/djspot-pppoe.service" \
source "$ROOT_DIR/modules/common.sh"
source "$ROOT_DIR/modules/pppoe.sh"
pppoe_install "$TMP_DIR/test.conf"

if ! grep -q '"otheruser" \* "otherpass" \*' "$TMP_DIR/chap-secrets"; then
    echo "existing unrelated credential was lost" >&2
    exit 1
fi

if ! grep -q '"testuser" \* "testpass" \*' "$TMP_DIR/chap-secrets"; then
    echo "existing username was not updated with new password" >&2
    exit 1
fi

if ! grep -q '# existing entry' "$TMP_DIR/chap-secrets"; then
    echo "comments were not preserved" >&2
    exit 1
fi

echo "pppoe chap-secrets preservation test passed"
