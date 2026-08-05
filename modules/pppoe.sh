#!/bin/bash

# Safely update or create a PPPoE PPP secret file (chap-secrets or pap-secrets).
# If the file already exists, preserve unrelated credentials and comments,
# then update or append exactly one entry for the configured PPPoE username.
pppoe_update_ppp_secret_file() {
    local file="$1"
    local username="$2"
    local password="$3"
    local tmpfile
    local updated=0
    local line
    local main
    local inline_comment
    local leading
    local field2
    local field4

    tmpfile=$(mktemp -p "${DJSPOT_TMPDIR:-/tmp}")

    # Parse the secrets file in bash so this works on mawk-based systems too.
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ ^[[:space:]]*# ]]; then
            printf '%s\n' "$line" >> "$tmpfile"
            continue
        fi

        main="$line"
        inline_comment=""

        if [[ "$main" =~ ^(.*[^[:space:]])([[:space:]]+#.*)$ ]]; then
            main="${BASH_REMATCH[1]}"
            inline_comment="${BASH_REMATCH[2]}"
        fi

        if [[ $updated -eq 0 && "$main" =~ ^([[:space:]]*)\"([^\"]+)\"[[:space:]]+([^[:space:]]+)[[:space:]]+\"([^\"]*)\"[[:space:]]+([^[:space:]]+)[[:space:]]*$ ]]; then
            if [[ "${BASH_REMATCH[2]}" == "$username" ]]; then
                leading="${BASH_REMATCH[1]}"
                field2="${BASH_REMATCH[3]}"
                field4="${BASH_REMATCH[5]}"
                printf '%s"%s" %s "%s" %s%s\n' "$leading" "$username" "$field2" "$password" "$field4" "$inline_comment" >> "$tmpfile"
                updated=1
                continue
            fi
        fi

        printf '%s\n' "$line" >> "$tmpfile"
    done < "$file"

    if [[ $updated -ne 1 ]]; then
        printf '"%s" * "%s" *\n' "$username" "$password" >> "$tmpfile"
    fi

    if [[ -f "$file" ]] && cmp -s "$tmpfile" "$file"; then
        rm -f "$tmpfile"
        return 1
    fi

    mv "$tmpfile" "$file"
    chmod 600 "$file"
    return 0
}

pppoe_install() {
    local config_file="${1:-${DJSPOT_CONFIG_FILE:-/etc/djspot/djspot-setup.conf}}"

    if [[ -z "$config_file" ]]; then
        warn "No PPPoE config file provided; skipping"
        return 0
    fi

    if [[ ! -f "$config_file" ]]; then
        warn "PPPoE config not found at $config_file; skipping"
        return 0
    fi

    local enable_pppoe=""
    local pppoe_username=""
    local pppoe_password=""
    local pppoe_interface=""
    local pppoe_output_dir=""
    local pppoe_peer_name=""
    local pppoe_output_file=""
    local template_file=""
    local pppoe_systemd_dir=""
    local pppoe_systemd_unit_file=""
    local pppoe_chap_secrets_file=""
    local pppoe_pap_secrets_file=""
    local pppoe_default_route=""
    local pppoe_service_name=""
    local pppoe_systemd_template_file=""
    local pppoe_pon=""
    local pppoe_poff=""
    local pppoe_ip=""
    local pppoe_shell=""

    set -a
    source "$config_file"
    set +a

    enable_pppoe="${ENABLE_PPPOE:-no}"
    pppoe_username="${PPPOE_USERNAME:-}"
    pppoe_password="${PPPOE_PASSWORD:-}"
    pppoe_interface="${PPPOE_INTERFACE:-}"
    pppoe_output_dir="${PPPOE_OUTPUT_DIR:-/etc/ppp/peers}"
    pppoe_peer_name="${PPPOE_PEER_NAME:-djspot}"
    pppoe_output_file="${PPPOE_OUTPUT_FILE:-$pppoe_output_dir/$pppoe_peer_name}"
    pppoe_chap_secrets_file="${PPPOE_CHAP_SECRETS_FILE:-/etc/ppp/chap-secrets}"
    pppoe_pap_secrets_file="${PPPOE_PAP_SECRETS_FILE:-/etc/ppp/pap-secrets}"
    pppoe_pon="${PPPOE_PON_PATH:-$(command -v pon 2>/dev/null || command -v /usr/bin/pon 2>/dev/null || command -v /usr/sbin/pon 2>/dev/null || true)}"
    pppoe_poff="${PPPOE_POFF_PATH:-$(command -v poff 2>/dev/null || command -v /usr/bin/poff 2>/dev/null || command -v /usr/sbin/poff 2>/dev/null || true)}"
    pppoe_ip="${PPPOE_IP_PATH:-$(command -v ip 2>/dev/null || command -v /usr/bin/ip 2>/dev/null || command -v /usr/sbin/ip 2>/dev/null || true)}"
    pppoe_shell="${PPPOE_SHELL_PATH:-$(command -v bash 2>/dev/null || command -v sh 2>/dev/null || true)}"
    # Default to routing through ppp0 when PPPoE comes up.
    pppoe_default_route="${PPPOE_DEFAULT_ROUTE:-yes}"
    template_file="${PPPOE_TEMPLATE_FILE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/templates/pppoe-peer.conf}"
    pppoe_systemd_dir="${PPPOE_SYSTEMD_DIR:-/etc/systemd/system}"
    pppoe_systemd_unit_file="${PPPOE_SYSTEMD_UNIT_FILE:-$pppoe_systemd_dir/djspot-pppoe.service}"
    pppoe_systemd_template_file="${PPPOE_SYSTEMD_TEMPLATE_FILE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/templates/djspot-pppoe.service}"
    pppoe_service_name="$(basename "$pppoe_systemd_unit_file")"

    if [[ "$enable_pppoe" != "yes" ]]; then
        info "PPPoE disabled in config; skipping"
        return 0
    fi

    if [[ -z "$pppoe_username" || -z "$pppoe_password" ]]; then
        error "PPPoE username and password must be set in $config_file"
        return 1
    fi

    pppoe_extract_default_route_iface() {
        local ip_cmd="$1"
        local line=""
        local token=""
        local prev=""

        [[ -z "$ip_cmd" || ! -x "$ip_cmd" ]] && return 1
        line=$("$ip_cmd" route show default 2>/dev/null | head -n 1)
        [[ -z "$line" ]] && return 1

        for token in $line; do
            if [[ "$prev" == "dev" ]]; then
                [[ "$token" == "lo" ]] && return 1
                printf '%s\n' "$token"
                return 0
            fi
            prev="$token"
        done

        return 1
    }

    pppoe_iface_has_carrier() {
        local iface="$1"
        local carrier_file="/sys/class/net/$iface/carrier"
        local operstate_file="/sys/class/net/$iface/operstate"
        local state=""

        if [[ -f "$carrier_file" ]]; then
            [[ "$(cat "$carrier_file" 2>/dev/null)" == "1" ]]
            return $?
        fi

        if [[ -f "$operstate_file" ]]; then
            state=$(cat "$operstate_file" 2>/dev/null)
            [[ "$state" == "up" || "$state" == "unknown" ]]
            return $?
        fi

        return 1
    }

    pppoe_render_peer_template() {
        local input_template="$1"
        local output_file="$2"
        local iface="$3"
        local username="$4"
        local route_line="$5"
        local tmpfile=""
        local line=""

        tmpfile=$(mktemp -p "${DJSPOT_TMPDIR:-/tmp}") || return 2

        while IFS= read -r line || [[ -n "$line" ]]; do
            if [[ "$line" == *"__PPPOE_DEFAULT_ROUTE__"* ]]; then
                if [[ "$line" == "__PPPOE_DEFAULT_ROUTE__" ]]; then
                    printf '%s\n' "$route_line" >> "$tmpfile"
                else
                    local replaced_line="$line"
                    replaced_line="${replaced_line//__PPPOE_DEFAULT_ROUTE__/$route_line}"
                    printf '%s\n' "$replaced_line" >> "$tmpfile"
                fi
            else
                line="${line//__PPPOE_INTERFACE__/$iface}"
                line="${line//__PPPOE_USERNAME__/$username}"
                printf '%s\n' "$line" >> "$tmpfile"
            fi
        done < "$input_template"

        if [[ -f "$output_file" ]] && cmp -s "$tmpfile" "$output_file"; then
            rm -f "$tmpfile"
            return 1
        fi

        mv "$tmpfile" "$output_file" || { rm -f "$tmpfile"; return 2; }
        return 0
    }

    if [[ -n "$pppoe_interface" ]]; then
        local candidates=()
        local candidate=""
        IFS='|' read -r -a candidates <<< "$pppoe_interface"
        pppoe_interface=""
        for candidate in "${candidates[@]}"; do
            candidate="${candidate//[[:space:]]/}"
            [[ -z "$candidate" ]] && continue
            if [[ -d "/sys/class/net/$candidate" ]]; then
                pppoe_interface="$candidate"
                break
            fi
        done

        if [[ -z "$pppoe_interface" ]]; then
            error "None of the interfaces in PPPOE_INTERFACE are present"
            return 1
        fi

        info "Using configured PPPoE interface: $pppoe_interface"
    else
        # Auto-detect order:
        # 1) Interface carrying current default route.
        # 2) Ethernet interface with carrier.
        # 3) Wi-Fi interface with carrier.
        # 4) First available non-loopback interface.
        local iface=""
        local iface_path=""
        local default_route_iface=""

        default_route_iface="$(pppoe_extract_default_route_iface "$pppoe_ip" || true)"
        if [[ -n "$default_route_iface" && -d "/sys/class/net/$default_route_iface" ]]; then
            pppoe_interface="$default_route_iface"
            info "Auto-detected PPPoE interface from default route: $pppoe_interface"
        fi

        if [[ -d /sys/class/net ]]; then
            if [[ -z "$pppoe_interface" ]]; then
                for iface_path in /sys/class/net/*; do
                    iface=$(basename "$iface_path")
                    [[ "$iface" == "lo" ]] && continue
                    if [[ -d "/sys/class/net/$iface/wireless" ]]; then
                        continue
                    fi
                    if [[ -f "/sys/class/net/$iface/type" ]] && [[ "$(cat "/sys/class/net/$iface/type")" == "1" ]] && pppoe_iface_has_carrier "$iface"; then
                        pppoe_interface="$iface"
                        break
                    fi
                done
            fi
        fi

        if [[ -z "$pppoe_interface" && -d /sys/class/net ]]; then
            for iface_path in /sys/class/net/*; do
                iface=$(basename "$iface_path")
                [[ "$iface" == "lo" ]] && continue
                if [[ -d "/sys/class/net/$iface/wireless" ]] && pppoe_iface_has_carrier "$iface"; then
                    pppoe_interface="$iface"
                    break
                fi
            done
        fi

        if [[ -z "$pppoe_interface" ]]; then
            if [[ -d /sys/class/net ]]; then
                for iface_path in /sys/class/net/*; do
                    iface=$(basename "$iface_path")
                    [[ "$iface" == "lo" ]] && continue
                    pppoe_interface="$iface"
                    break
                done
            fi
        fi

        if [[ -z "$pppoe_interface" ]]; then
            pppoe_interface="eth0"
        fi

        info "Auto-detected PPPoE interface: $pppoe_interface"
    fi

    mkdir -p "$pppoe_output_dir"

    if [[ "${PPPOE_SKIP_PACKAGE_INSTALL:-0}" != "1" ]]; then
        info "Ensuring PPPoE support packages are installed"

        pppoe_install_missing_packages() {
            local manager="$1"
            local pkgs=()
            local missing=()
            local pkg

            case "$manager" in
                apt)
                    pkgs=(ppp pppoe)
                    for pkg in "${pkgs[@]}"; do
                        if ! dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q 'install ok installed'; then
                            missing+=("$pkg")
                        fi
                    done
                    if [[ ${#missing[@]} -eq 0 ]]; then
                        return 0
                    fi
                    apt-get update
                    DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
                    ;;
                pacman)
                    pkgs=(ppp)
                    for pkg in "${pkgs[@]}"; do
                        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
                            missing+=("$pkg")
                        fi
                    done
                    if [[ ${#missing[@]} -eq 0 ]]; then
                        return 0
                    fi
                    pacman -Sy --noconfirm "${missing[@]}"
                    ;;
                dnf)
                    pkgs=(ppp rp-pppoe)
                    for pkg in "${pkgs[@]}"; do
                        if ! rpm -q "$pkg" >/dev/null 2>&1; then
                            missing+=("$pkg")
                        fi
                    done
                    if [[ ${#missing[@]} -eq 0 ]]; then
                        return 0
                    fi
                    dnf install -y "${missing[@]}"
                    ;;
                yum)
                    pkgs=(ppp rp-pppoe)
                    for pkg in "${pkgs[@]}"; do
                        if ! rpm -q "$pkg" >/dev/null 2>&1; then
                            missing+=("$pkg")
                        fi
                    done
                    if [[ ${#missing[@]} -eq 0 ]]; then
                        return 0
                    fi
                    yum install -y "${missing[@]}"
                    ;;
                *)
                    return 1
                    ;;
            esac
        }

        if [[ -n "${DJSPOT_PACKAGE_MANAGER:-}" ]]; then
            if ! pppoe_install_missing_packages "$DJSPOT_PACKAGE_MANAGER"; then
                warn "Failed to install missing PPPoE packages for $DJSPOT_PACKAGE_MANAGER"
            fi
        else
            if command -v apt-get >/dev/null 2>&1; then
                pppoe_install_missing_packages apt || warn "Failed to install missing PPPoE packages with apt"
            elif command -v pacman >/dev/null 2>&1; then
                pppoe_install_missing_packages pacman || warn "Failed to install missing PPPoE packages with pacman"
            elif command -v dnf >/dev/null 2>&1; then
                pppoe_install_missing_packages dnf || warn "Failed to install missing PPPoE packages with dnf"
            elif command -v yum >/dev/null 2>&1; then
                pppoe_install_missing_packages yum || warn "Failed to install missing PPPoE packages with yum"
            else
                warn "No supported package manager found; skipping package installation"
            fi
        fi
    fi

    if [[ -z "$pppoe_pon" ]]; then
        error "PPPoE pon binary not found; install the pppoe package or set PPPOE_PON_PATH"
        return 1
    fi

    if [[ -z "$pppoe_poff" ]]; then
        warn "PPPoE poff binary not found; service stop support may be unavailable"
    fi

    local pppoe_default_route_line=""
    if [[ "$pppoe_default_route" == "yes" ]]; then
        pppoe_default_route_line=$'defaultroute\nreplacedefaultroute'
    else
        pppoe_default_route_line="# defaultroute/replacedefaultroute disabled"
    fi

    if [[ -f "$template_file" ]]; then
        if pppoe_render_peer_template "$template_file" "$pppoe_output_file" "$pppoe_interface" "$pppoe_username" "$pppoe_default_route_line"
        then
            install_mark_changed "PPPoE peer file"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE peer file"
        else
            error "Failed to write PPPoE peer file"
            return 1
        fi
    else
        if write_file_if_different "$pppoe_output_file" <<EOF
# Generated by DJSpot Node
plugin rp-pppoe.so
nic-$pppoe_interface
user "$pppoe_username"
persist
noauth
# Automatically switch default route to PPPoE when connected.
# Set PPPOE_DEFAULT_ROUTE=no to keep the current default route.
$pppoe_default_route_line
usepeerdns
EOF
        then
            install_mark_changed "PPPoE peer file"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE peer file"
        else
            error "Failed to write PPPoE peer file"
            return 1
        fi
    fi

    if [[ ! -s "$pppoe_output_file" ]]; then
        error "Generated PPPoE peer file is empty or missing: $pppoe_output_file"
        return 1
    fi

    mkdir -p "$(dirname "$pppoe_chap_secrets_file")"
    if [[ -e "$pppoe_chap_secrets_file" ]]; then
        if pppoe_update_ppp_secret_file "$pppoe_chap_secrets_file" "$pppoe_username" "$pppoe_password"; then
            install_mark_changed "PPPoE CHAP secrets"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE CHAP secrets"
        else
            error "Failed to update PPPoE CHAP secrets"
            return 1
        fi
    else
        if write_file_if_different "$pppoe_chap_secrets_file" <<EOF
# Generated by DJSpot Node
"$pppoe_username" * "$pppoe_password" *
EOF
        then
            chmod 600 "$pppoe_chap_secrets_file"
            install_mark_changed "PPPoE CHAP secrets"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE CHAP secrets"
            chmod 600 "$pppoe_chap_secrets_file"
        else
            error "Failed to write PPPoE CHAP secrets"
            return 1
        fi
    fi

    mkdir -p "$(dirname "$pppoe_pap_secrets_file")"
    if [[ -e "$pppoe_pap_secrets_file" ]]; then
        if pppoe_update_ppp_secret_file "$pppoe_pap_secrets_file" "$pppoe_username" "$pppoe_password"; then
            install_mark_changed "PPPoE PAP secrets"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE PAP secrets"
        else
            error "Failed to update PPPoE PAP secrets"
            return 1
        fi
    else
        if write_file_if_different "$pppoe_pap_secrets_file" <<EOF
# Generated by DJSpot Node
"$pppoe_username" * "$pppoe_password" *
EOF
        then
            chmod 600 "$pppoe_pap_secrets_file"
            install_mark_changed "PPPoE PAP secrets"
        elif [[ $? -eq 1 ]]; then
            install_mark_unchanged "PPPoE PAP secrets"
            chmod 600 "$pppoe_pap_secrets_file"
        else
            error "Failed to write PPPoE PAP secrets"
            return 1
        fi
    fi

    mkdir -p "$(dirname "$pppoe_output_file")"

    if [[ -d /etc/netctl ]]; then
        if write_file_if_different /etc/netctl/djspot-management <<EOF
Description='DJSpot LAN management Wi-Fi'
Interface=wlan0
Connection=wireless
Security=wpa2
ESSID=${HOME_SSID:-DJSpot}
IP=dhcp
EOF
        then
            install_mark_changed "djspot netctl profile"
            info "Prepared persistent Wi-Fi management profile for ${HOME_SSID:-DJSpot}"
        else
            install_mark_unchanged "djspot netctl profile"
        fi
    fi

    if command -v systemctl >/dev/null 2>&1; then
        local unit_write_rc=0
        local exec_stop_line=""

        if [[ -n "$pppoe_poff" ]]; then
            exec_stop_line="ExecStop=$pppoe_poff"
        fi

        mkdir -p "$pppoe_systemd_dir"
        if [[ -f "$pppoe_systemd_template_file" ]]; then
            if write_file_if_different "$pppoe_systemd_unit_file" <<EOF
$(sed \
    -e "s|__PPPOE_PON__|$pppoe_pon|g" \
    -e "s|__PPPOE_POFF__|${pppoe_poff:-/bin/true}|g" \
    -e "s|__PPPOE_PEER_NAME__|$pppoe_peer_name|g" \
    "$pppoe_systemd_template_file")
EOF
            then
                install_mark_changed "PPPoE systemd unit"
                unit_write_rc=0
            elif [[ $? -eq 1 ]]; then
                install_mark_unchanged "PPPoE systemd unit"
                unit_write_rc=1
            else
                error "Failed to write PPPoE systemd unit"
                return 1
            fi
        else
            if write_file_if_different "$pppoe_systemd_unit_file" <<EOF
[Unit]
Description=DJSpot PPPoE Connection
Before=asl.service asterisk.service hamvoip.service allstar.service
Wants=network-online.target
After=network.target network-online.target

[Service]
# pon launches pppd, which daemonizes and detaches from the controlling process.
# Use Type=forking so systemd tracks the background PPPoE process rather than
# treating the startup step as a one-shot task.
Type=forking
ExecStart=$pppoe_pon $pppoe_peer_name
$exec_stop_line

[Install]
WantedBy=multi-user.target
EOF
            then
                install_mark_changed "PPPoE systemd unit"
                unit_write_rc=0
            elif [[ $? -eq 1 ]]; then
                install_mark_unchanged "PPPoE systemd unit"
                unit_write_rc=1
            else
                error "Failed to write PPPoE systemd unit"
                return 1
            fi
        fi

        if [[ $unit_write_rc -eq 0 ]]; then
            systemctl daemon-reload >/dev/null 2>&1 || true
        fi

        systemctl enable "$pppoe_service_name" >/dev/null 2>&1 || true
        info "Installed and enabled $pppoe_service_name. Reboot or run 'systemctl start $pppoe_service_name' to activate PPPoE."
    fi

    info "PPPoE configuration written to $pppoe_output_file"
}

pppoe_is_target() {
    local ip_cmd

    ip_cmd="${PPPOE_IP_PATH:-$(command -v ip 2>/dev/null || true)}"
    if [[ -n "$ip_cmd" && -x "$ip_cmd" ]]; then
        if "$ip_cmd" link show ppp0 >/dev/null 2>&1; then
            return 0
        fi
    fi

    if command -v ifconfig >/dev/null 2>&1; then
        ifconfig ppp0 >/dev/null 2>&1 && return 0
    fi

    return 1
}
