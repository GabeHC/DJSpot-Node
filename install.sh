#!/bin/bash

set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DJSPOT_TMPDIR=${DJSPOT_TMPDIR:-$(mktemp -d 2>/dev/null || true)}
if [[ -n "${DJSPOT_TMPDIR:-}" ]]; then
    trap 'rm -rf "${DJSPOT_TMPDIR}"' EXIT
fi

source "$ROOT_DIR/modules/common.sh"
source "$ROOT_DIR/modules/pppoe.sh"
source "$ROOT_DIR/modules/ddns.sh"

info "Starting DJSpot Setup"

info "Detecting system..."

source "$ROOT_DIR/detect.sh"

CONFIG_FILE=${DJSPOT_CONFIG_FILE:-/etc/djspot/djspot-setup.conf}
# If using the default system path and no config exists, offer to install
# the example from the repo. Do not overwrite an existing config unless
# DJSPOT_FORCE_CONFIG=1 is set in the environment.
if [[ -z "${DJSPOT_CONFIG_FILE:-}" || "$CONFIG_FILE" = "/etc/djspot/djspot-setup.conf" ]]; then
    repo_example="$ROOT_DIR/examples/djspot-setup.conf"
    if [[ ! -f "$CONFIG_FILE" && -f "$repo_example" ]]; then
        mkdir -p "$(dirname "$CONFIG_FILE")"
        if [[ "${DJSPOT_FORCE_CONFIG:-0}" = "1" ]]; then
            if cp -f "$repo_example" "$CONFIG_FILE"; then
                info "Copied example config to $CONFIG_FILE (forced overwrite)"
            else
                error "Failed to copy example config to $CONFIG_FILE"
            fi
        else
            if cp -n "$repo_example" "$CONFIG_FILE" 2>/dev/null; then
                info "Installed example config to $CONFIG_FILE"
            else
                warn "Example config was not installed; $CONFIG_FILE may already exist or cp -n is unavailable"
            fi
        fi
    fi
fi

if [[ -f "$CONFIG_FILE" ]]; then
    pppoe_install "$CONFIG_FILE"
    ddns_install "$CONFIG_FILE"
else
    warn "No configuration file found at $CONFIG_FILE; skipping PPPoE setup"
fi

print_install_summary
info "Installation complete."