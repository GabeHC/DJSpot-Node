#!/bin/bash

PROJECT="DJSpot Setup"
VERSION="0.1.0"

info() {
    printf '%s\n' "[INFO] $*"
}

warn() {
    printf '%s\n' "[WARN] $*" >&2
}

error() {
    printf '%s\n' "[ERROR] $*" >&2
}

INSTALL_CHANGED=()
INSTALL_UNCHANGED=()

write_file_if_different() {
    local target="$1"
    local tmp
    tmp=$(mktemp -p "${DJSPOT_TMPDIR:-/tmp}") || return 2

    cat > "$tmp" || { rm -f "$tmp"; return 2; }

    if [[ -f "$target" ]] && cmp -s "$tmp" "$target"; then
        rm -f "$tmp"
        return 1
    fi

    mkdir -p "$(dirname "$target")" || { rm -f "$tmp"; return 2; }
    mv "$tmp" "$target" || { rm -f "$tmp"; return 2; }
    return 0
}

install_mark_changed() {
    INSTALL_CHANGED+=("$1")
}

install_mark_unchanged() {
    INSTALL_UNCHANGED+=("$1")
}

print_install_summary() {
    info "Installation summary:"
    if [[ ${#INSTALL_CHANGED[@]} -gt 0 ]]; then
        info "  Changed components:"
        for component in "${INSTALL_CHANGED[@]}"; do
            info "    - $component"
        done
    fi
    if [[ ${#INSTALL_UNCHANGED[@]} -gt 0 ]]; then
        info "  Up-to-date components:"
        for component in "${INSTALL_UNCHANGED[@]}"; do
            info "    - $component"
        done
    fi
    if [[ ${#INSTALL_CHANGED[@]} -eq 0 && ${#INSTALL_UNCHANGED[@]} -eq 0 ]]; then
        info "  No components were installed or checked."
    fi
}
