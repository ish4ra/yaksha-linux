#!/usr/bin/env bash
#
# Yaksha Linux, step 0: install build dependencies and check the host.
#
# Supports x86_64 Ubuntu (including GitHub Actions runners) and Debian.
# Safe to run repeatedly: packages that are already installed are skipped.
#
# Usage: ./scripts/00-setup-host.sh

set -euo pipefail

readonly PACKAGES=(
    # Kernel build
    build-essential bc bison flex libssl-dev libelf-dev libncurses-dev
    dwarves kmod cpio rsync python3 perl gawk

    # Source download and archives
    git curl ca-certificates xz-utils zstd

    # Root filesystem (debian-archive-keyring lets debootstrap verify Debian)
    debootstrap debian-archive-keyring squashfs-tools

    # Hybrid BIOS + UEFI ISO
    xorriso grub-common grub2-common grub-pc-bin grub-efi-amd64-bin
    mtools dosfstools

    # SVG to PNG branding conversion
    librsvg2-bin imagemagick

    # Inspection and boot tests
    file qemu-system-x86 qemu-utils ovmf
)

# Commands the later build steps call directly.
readonly REQUIRED_COMMANDS=(
    gcc make bc bison flex git zstd depmod debootstrap mksquashfs
    xorriso grub-mkrescue mcopy mkfs.vfat rsvg-convert qemu-system-x86_64
)

log()  { printf '[yaksha] %s\n' "$*"; }
die()  { printf '[yaksha] ERROR: %s\n' "$*" >&2; exit 1; }

as_root() {
    if [[ ${EUID} -eq 0 ]]; then
        "$@"
    else
        sudo "$@"
    fi
}

check_host() {
    [[ $(uname -s) == Linux ]] \
        || die "this script needs Linux. On other systems, use the GitHub Actions workflow."
    [[ $(uname -m) == x86_64 ]] \
        || die "this script needs an x86_64 host, found $(uname -m)."
    [[ -r /etc/os-release ]] || die "/etc/os-release is missing."

    local distro
    # shellcheck source=/dev/null
    distro=$(. /etc/os-release && printf '%s' "${ID:-unknown}")
    case ${distro} in
        ubuntu | debian) ;;
        *) die "unsupported distribution '${distro}'. Use Ubuntu or Debian." ;;
    esac

    if [[ ${EUID} -ne 0 ]] && ! command -v sudo >/dev/null; then
        die "run this script as root, or install sudo."
    fi
}

is_installed() {
    local status
    status=$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null) || return 1
    [[ ${status} == installed ]]
}

install_packages() {
    local package
    local missing=()
    for package in "${PACKAGES[@]}"; do
        is_installed "${package}" || missing+=("${package}")
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        log "All ${#PACKAGES[@]} packages are already installed."
        return
    fi

    log "Installing ${#missing[@]} missing packages: ${missing[*]}"
    as_root apt-get -o DPkg::Lock::Timeout=300 update -qq
    as_root env DEBIAN_FRONTEND=noninteractive \
        apt-get -o DPkg::Lock::Timeout=300 install -y --no-install-recommends "${missing[@]}"
}

check_commands() {
    local command
    local missing=()
    # depmod and mkfs.vfat live in sbin, which is not on every user's PATH.
    local PATH="${PATH}:/usr/sbin:/sbin"
    for command in "${REQUIRED_COMMANDS[@]}"; do
        command -v "${command}" >/dev/null || missing+=("${command}")
    done
    [[ ${#missing[@]} -eq 0 ]] || die "commands still missing after install: ${missing[*]}"
}

main() {
    check_host
    install_packages
    check_commands
    log "Host is ready: $(nproc) CPU cores, $(gcc --version | sed -n 1p)"
}

main "$@"
