#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

source "$ROOT_DIR/modules/common.sh"

assert_equals() {
    local expected="$1"
    local actual="$2"
    local message="$3"
    if [[ "$expected" != "$actual" ]]; then
        echo "$message: expected '$expected' but got '$actual'" >&2
        exit 1
    fi
}

run_case() {
    local name="$1"
    local os_release_content="$2"
    local expected_family="$3"
    local expected_manager="$4"
    local expected_release="$5"

    local tmp_dir
    tmp_dir=$(mktemp -d)
    trap 'rm -rf "$tmp_dir"' RETURN

    cat > "$tmp_dir/os-release" <<EOF
$os_release_content
EOF

    OS_RELEASE_FILE="$tmp_dir/os-release" source "$ROOT_DIR/detect.sh"

    assert_equals "$expected_family" "${DJSPOT_OS_FAMILY:-}" "$name family"
    assert_equals "$expected_manager" "${DJSPOT_PACKAGE_MANAGER:-}" "$name package manager"
    assert_equals "$expected_release" "${DJSPOT_DEBIAN_RELEASE:-}" "$name release"
}

run_case "debian-bookworm" "NAME=\"Debian GNU/Linux\"
PRETTY_NAME=\"Debian GNU/Linux 12 (bookworm)\"
ID=debian
VERSION_ID=\"12\"
VERSION_CODENAME=bookworm" "debian" "apt" "bookworm"

run_case "arch" "NAME=\"Arch Linux\"
PRETTY_NAME=\"Arch Linux\"
ID=arch
VERSION_ID=\"2024.08.01\"" "arch" "pacman" ""

run_case "archarm" "NAME=\"Arch Linux ARM\"
PRETTY_NAME=\"Arch Linux ARM\"
ID=archarm
VERSION_ID=\"2024.08.01\"" "arch" "pacman" ""

echo "distribution detection test passed"
