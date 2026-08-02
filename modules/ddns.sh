#!/bin/bash

ddns_install() {
    local config_file="${1:-${DJSPOT_CONFIG_FILE:-/etc/djspot/djspot-setup.conf}}"

    if [[ -z "$config_file" ]]; then
        warn "No DDNS config file provided; skipping"
        return 0
    fi

    if [[ ! -f "$config_file" ]]; then
        warn "DDNS config not found at $config_file; skipping"
        return 0
    fi

    local enable_ddns=""
    local ddns_provider=""
    local cf_config=""

    set -a
    source "$config_file"
    set +a

    enable_ddns="${ENABLE_DDNS:-no}"
    ddns_provider="${DDNS_PROVIDER:-cloudflare}"
    cf_config="${CF_CONFIG:-/etc/ddns/cf-ddns.conf}"

    if [[ "$enable_ddns" != "yes" ]]; then
        info "DDNS disabled in config; skipping"
        return 0
    fi

    if [[ "$ddns_provider" != "cloudflare" ]]; then
        warn "Unsupported DDNS provider: $ddns_provider"
        return 0
    fi

    if [[ ! -f "$cf_config" ]]; then
        warn "Cloudflare DDNS config not found at $cf_config; skipping"
        return 0
    fi

    local ddns_systemd_dir="${DDNS_SYSTEMD_DIR:-/etc/systemd/system}"
    if command -v systemctl >/dev/null 2>&1; then
        mkdir -p "$ddns_systemd_dir"
        local ddns_reload_needed=0

        if write_file_if_different "$ddns_systemd_dir/djspot-cf-ddns.service" <<EOF
[Unit]
Description=DJSpot Cloudflare DDNS Update
Wants=network-online-target
After=network.target network-online.target

[Service]
Type=oneshot
ExecStart=/bin/bash /usr/local/bin/cf-ddns.sh --config "$cf_config"
EOF
        then
            install_mark_changed "DDNS systemd service"
            ddns_reload_needed=1
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "DDNS systemd service"
        else
            error "Failed to write DDNS systemd service"
            return 1
        fi

        if write_file_if_different "$ddns_systemd_dir/djspot-cf-ddns.timer" <<EOF
[Unit]
Description=Run DJSpot Cloudflare DDNS every 10 minutes

[Timer]
OnBootSec=2min
OnUnitActiveSec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF
        then
            install_mark_changed "DDNS systemd timer"
            ddns_reload_needed=1
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "DDNS systemd timer"
        else
            error "Failed to write DDNS systemd timer"
            return 1
        fi

        if [[ $ddns_reload_needed -eq 1 ]]; then
            systemctl daemon-reload >/dev/null 2>&1 || true
        fi
        systemctl enable djspot-cf-ddns.service >/dev/null 2>&1 || true
        systemctl enable djspot-cf-ddns.timer >/dev/null 2>&1 || true
        systemctl start djspot-cf-ddns.timer >/dev/null 2>&1 || true
        info "Enabled Cloudflare DDNS timer to run at boot and every 10 minutes"
    else
        warn "systemd not available; DDNS timer not installed"
    fi
}
