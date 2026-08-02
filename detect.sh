#!/bin/bash

set -e

if [[ -n "${OS_RELEASE_FILE:-}" ]]; then
    release_file="$OS_RELEASE_FILE"
else
    release_file="/etc/os-release"
fi

if [[ -f "$release_file" ]]; then
    # shellcheck disable=SC1090
    source "$release_file"
else
    error "Unable to read OS release information from $release_file"
    exit 1
fi

DJSPOT_OS_FAMILY="unknown"
DJSPOT_PACKAGE_MANAGER=""
DJSPOT_DEBIAN_RELEASE=""

case "${ID:-}" in
    debian)
        DJSPOT_OS_FAMILY="debian"
        case "${VERSION_CODENAME:-}" in
            buster)
                DJSPOT_PACKAGE_MANAGER="apt"
                DJSPOT_DEBIAN_RELEASE="buster"
                ;;
            bullseye|bookworm|trixie)
                DJSPOT_PACKAGE_MANAGER="apt"
                DJSPOT_DEBIAN_RELEASE="${VERSION_CODENAME}"
                ;;
            *)
                DJSPOT_PACKAGE_MANAGER="apt"
                DJSPOT_DEBIAN_RELEASE="${VERSION_CODENAME:-unknown}"
                ;;
        esac
        ;;
    arch|archarm)
        DJSPOT_OS_FAMILY="arch"
        DJSPOT_PACKAGE_MANAGER="pacman"
        ;;
    *)
        if [[ " ${ID_LIKE:-} " == *" arch "* ]]; then
            DJSPOT_OS_FAMILY="arch"
            DJSPOT_PACKAGE_MANAGER="pacman"
        elif [[ " ${ID_LIKE:-} " == *" debian "* ]]; then
            DJSPOT_OS_FAMILY="debian"
            DJSPOT_PACKAGE_MANAGER="apt"
            DJSPOT_DEBIAN_RELEASE="${VERSION_CODENAME:-unknown}"
        else
            DJSPOT_OS_FAMILY="unknown"
        fi
        ;;
esac

info "Detected OS family: $DJSPOT_OS_FAMILY"
if [[ -n "$DJSPOT_PACKAGE_MANAGER" ]]; then
    info "Detected package manager: $DJSPOT_PACKAGE_MANAGER"
fi
