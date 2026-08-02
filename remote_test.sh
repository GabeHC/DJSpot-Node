#!/bin/bash
set -euo pipefail

cd /root/DJSpot-Node-test
cat > /tmp/test-djspot.conf <<'EOF'
ENABLE_PPPOE=yes
PPPOE_USERNAME=testuser
PPPOE_PASSWORD=testpass
PPPOE_INTERFACE=eth0
PPPOE_OUTPUT_DIR=/tmp/djspot-ppp-peers
PPPOE_CHAP_SECRETS_FILE=/tmp/djspot-chap-secrets
PPPOE_PAP_SECRETS_FILE=/tmp/djspot-pap-secrets
PPPOE_SYSTEMD_DIR=/tmp/djspot-systemd
PPPOE_DEFAULT_ROUTE=no
EOF
chmod 600 /tmp/test-djspot.conf
DJSPOT_CONFIG_FILE=/tmp/test-djspot.conf PPPOE_SKIP_PACKAGE_INSTALL=1 bash ./install.sh
printf '\n--- files ---\n'
ls -ld /tmp/djspot-ppp-peers /tmp/djspot-chap-secrets /tmp/djspot-pap-secrets /tmp/djspot-systemd/djspot-pppoe.service || true
printf '\n--- peer ---\n'
cat /tmp/djspot-ppp-peers/djspot || true
printf '\n--- chap ---\n'
cat /tmp/djspot-chap-secrets || true
printf '\n--- pap ---\n'
cat /tmp/djspot-pap-secrets || true
printf '\n--- unit ---\n'
cat /tmp/djspot-systemd/djspot-pppoe.service || true
printf '\n--- bash version ---\n'
bash --version | head -n 1
printf '\n--- shell ---\n'
echo "$SHELL"
