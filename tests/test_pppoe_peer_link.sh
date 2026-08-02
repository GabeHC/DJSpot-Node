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
PPPOE_SKIP_PACKAGE_INSTALL=1 \
PPPOE_OUTPUT_DIR="$TMP_DIR/out" \
PPPOE_OUTPUT_FILE="$TMP_DIR/out/djspot" \
PPPOE_CHAP_SECRETS_FILE="$TMP_DIR/chap-secrets" \
PPPOE_SYSTEMD_DIR="$TMP_DIR/systemd" \
PPPOE_SYSTEMD_UNIT_FILE="$TMP_DIR/systemd/djspot-pppoe.service" \
source "$ROOT_DIR/modules/common.sh"
source "$ROOT_DIR/modules/pppoe.sh"
pppoe_install "$TMP_DIR/test.conf"

if [[ ! -f "$TMP_DIR/out/djspot" ]]; then
    echo "expected PPPoE peer file was not created" >&2
    exit 1
fi

if ! grep -q '^user "testuser"$' "$TMP_DIR/out/djspot"; then
    echo "expected generated PPPoE peer file to use double-quoted user syntax" >&2
    exit 1
fi

if grep -q '^defaultroute$' "$TMP_DIR/out/djspot"; then
    echo "unexpected default route directive found in generated PPPoE peer file" >&2
    exit 1
fi

if ! grep -q '# Safe routing: keep existing LAN/Wi-Fi routes intact by default\.' "$TMP_DIR/out/djspot"; then
    echo "expected safe routing guidance in generated PPPoE peer file" >&2
    exit 1
fi

if [[ ! -f "$TMP_DIR/chap-secrets" ]]; then
    echo "expected PPPoE chap-secrets file was not created" >&2
    exit 1
fi

if ! grep -q '"testuser" \* "testpass" \*' "$TMP_DIR/chap-secrets"; then
    echo "expected PPPoE chap-secrets to contain the configured credentials" >&2
    exit 1
fi

echo "pppoe peer link test passed"
