#!/bin/bash
set -euo pipefail

cd /root/DJSpot-Node-test

test_config=/tmp/test-djspot.conf
cat > "$test_config" <<'EOF'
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
chmod 600 "$test_config"

mkdir -p /tmp/djspot-test-bin
cat > /tmp/djspot-test-bin/systemctl <<'EOF'
#!/bin/bash
printf '%s\n' "systemctl $*" >> /tmp/systemctl-calls.log
exec /usr/bin/systemctl "$@"
EOF
chmod +x /tmp/djspot-test-bin/systemctl
export PATH=/tmp/djspot-test-bin:$PATH

rm -rf /tmp/djspot-ppp-peers /tmp/djspot-chap-secrets /tmp/djspot-pap-secrets /tmp/djspot-systemd /tmp/systemctl-calls.log /tmp/idempotency-run-*.log /tmp/idempotency-report.log

for i in 1 2 3; do
  echo "===== RUN $i =====" > /tmp/idempotency-run-${i}.log
  env DJSPOT_CONFIG_FILE="$test_config" PPPOE_SKIP_PACKAGE_INSTALL=1 bash ./install.sh 2>&1 | tee -a /tmp/idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "SHA256 checksums after run $i:" >> /tmp:idempotency-run-${i}.log
  sha256sum /tmp/djspot-ppp-peers/djspot /tmp/djspot-chap-secrets /tmp/djspot-pap-secrets /tmp/djspot-systemd/djspot-pppoe.service >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:djspot-run-${i}.log
  echo "---" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:idempotency-run-${i}.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
  echo "" >> /tmp:djspot-report.log
"""; Path('idempotency_test.sh').write_text(text, encoding='utf-8')'