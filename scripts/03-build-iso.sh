#!/usr/bin/env bash
#
# Yaksha Linux, step 3: build the hybrid BIOS + UEFI live ISO.
#
# Usage: ./scripts/03-build-iso.sh
#
# Input, from step 2:
#   build/rootfs/                                Kernel, initramfs and fonts
#   build/iso-staging/live/filesystem.squashfs   Compressed root filesystem
#
# Output:
#   build/yaksha-linux-x86_64.iso   Boots from a USB drive or as a DVD
#   build/SHA256SUMS                Its checksum

set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BUILD_DIR="${ROOT_DIR}/build"
ROOTFS="${BUILD_DIR}/rootfs"
STAGING_DIR="${BUILD_DIR}/iso-staging"
ISO="${BUILD_DIR}/yaksha-linux-x86_64.iso"

readonly GRUB_LIB=/usr/lib/grub
readonly VOLUME_ID=YAKSHA_LINUX

log()  { printf '[yaksha] %s\n' "$*"; }
die()  { printf '[yaksha] ERROR: %s\n' "$*" >&2; exit 1; }

check_host() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] \
        || die "the ISO needs an x86_64 Linux host. Use the GitHub Actions workflow instead."

    local command
    for command in grub-mkrescue grub-mkfont grub-script-check xorriso mformat mcopy \
        rsvg-convert sha256sum file; do
        command -v "${command}" >/dev/null \
            || die "'${command}' not found. Run scripts/00-setup-host.sh first."
    done

    # grub-mkrescue leaves a platform out without a word when it is not installed.
    local platform
    for platform in i386-pc x86_64-efi; do
        [[ -f ${GRUB_LIB}/${platform}/moddep.lst ]] \
            || die "GRUB for ${platform} is missing. Run scripts/00-setup-host.sh first."
    done
}

# Sets KERNEL and INITRD to the only kernel in the root filesystem.
check_inputs() {
    [[ -s ${STAGING_DIR}/live/filesystem.squashfs ]] \
        || die "missing ${STAGING_DIR}/live/filesystem.squashfs. Run step 2 first."

    local kernels=("${ROOTFS}"/boot/vmlinuz-*-yaksha)
    [[ ${#kernels[@]} -eq 1 && -f ${kernels[0]} ]] \
        || die "expected one -yaksha kernel in ${ROOTFS}/boot, found: ${kernels[*]}"
    KERNEL=${kernels[0]}
    INITRD="${ROOTFS}/boot/initrd.img-${KERNEL##*/vmlinuz-}"
    [[ -s ${INITRD} ]] || die "missing ${INITRD}."
}

# GRUB cannot read SVG images or TrueType fonts, so convert both.
make_grub_theme() {
    local theme="${STAGING_DIR}/boot/grub/themes/yaksha"
    local mark="${ROOT_DIR}/branding/logos/yaksha-logo-mono-white.svg"
    local wallpaper="${ROOT_DIR}/branding/wallpapers/yaksha-blade.jpg"
    local font="${ROOTFS}/usr/share/fonts/opentype/inter/Inter-Regular.otf"
    [[ -f ${font} ]] || die "missing ${font}."
    mkdir -p "${theme}"
    install -m 0644 "${ROOT_DIR}/configs/grub/theme.txt" "${theme}/theme.txt"

    # The wallpaper of the desktop and the white mask, 128 px high at 1080p.
    {
        printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080">' \
            "<image width=\"1920\" height=\"1080\" href=\"data:image/jpeg;base64,$(base64 --wrap=0 "${wallpaper}")\"/>"
        sed -e 's|<svg |<svg x="896" y="116" width="128" height="128" |' -e 's/#FFFFFF/#F1F5F9/' "${mark}"
        printf '%s\n' '</svg>'
    } | rsvg-convert --unlimited --width 1920 --height 1080 --output "${theme}/splash.png"

    # The menu is a panel with a thin border and corners of 4 px. GRUB builds it
    # from nine pieces of one drawing: corners, edges and center.
    local name x y
    for name in nw:0:0 n:8:0 ne:16:0 w:0:8 c:8:8 e:16:8 sw:0:16 s:8:16 se:16:16; do
        IFS=: read -r name x y <<< "${name}"
        printf '%s\n' "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"8\" height=\"8\" viewBox=\"${x} ${y} 8 8\">" \
            '<rect x=".5" y=".5" width="23" height="23" rx="3.5" fill="#0D0D12" stroke="#26262F"/></svg>' \
            | rsvg-convert --output "${theme}/menu_${name}.png"
    done
    # The selected row is a little lighter, with a crimson line at its left end.
    printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="56">' \
        '<rect width="24" height="56" fill="#1C1C24"/><rect width="2" height="56" fill="#FF2A54"/></svg>' \
        | rsvg-convert --output "${theme}/select_w.png"
    for name in select_c select_e; do
        printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="56">' \
            '<rect width="24" height="56" fill="#1C1C24"/></svg>' \
            | rsvg-convert --output "${theme}/${name}.png"
    done
    # The countdown is a line of 2 px, in the middle of the 28 px that GRUB needs.
    local color
    for name in track:#26262F progress:#FF2A54; do
        color=${name#*:}
        printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="8" height="28">' \
            "<rect y=\"13\" width=\"8\" height=\"2\" fill=\"${color}\"/></svg>" \
            | rsvg-convert --output "${theme}/${name%:*}_c.png"
    done

    # Printable ASCII and the dash in the menu titles.
    local range='0x20-0x7E,0x2014-0x2014'
    grub-mkfont --range="${range}" --size=20 --output="${theme}/menu.pf2" "${font}"
    grub-mkfont --range="${range}" --size=16 --output="${theme}/small.pf2" "${font}"
}

stage_files() {
    log "Staging ${KERNEL##*/}"
    install -m 0644 "${KERNEL}" "${STAGING_DIR}/live/vmlinuz"
    install -m 0644 "${INITRD}" "${STAGING_DIR}/live/initrd.img"

    grub-script-check "${ROOT_DIR}/configs/grub/grub.cfg" || die "configs/grub/grub.cfg is not valid."
    install -D -m 0644 "${ROOT_DIR}/configs/grub/grub.cfg" "${STAGING_DIR}/boot/grub/grub.cfg"
    make_grub_theme

    # Tells people and other boot loaders what this disc is.
    mkdir -p "${STAGING_DIR}/.disk"
    # shellcheck source=/dev/null disable=SC2153  # os-release sets these variables.
    (
        . "${ROOTFS}/usr/lib/os-release"
        printf '%s %s x86_64 (build %s)\n' "${NAME}" "${VERSION}" "${BUILD_ID}"
    ) > "${STAGING_DIR}/.disk/info"
}

build_iso() {
    log "Building ${ISO##*/}"
    rm -f -- "${ISO}" "${BUILD_DIR}/SHA256SUMS"
    grub-mkrescue --output="${ISO}" "${STAGING_DIR}" -volid "${VOLUME_ID}"
    (cd "${BUILD_DIR}" && sha256sum "${ISO##*/}" > SHA256SUMS)
}

verify_iso() {
    log "Checking the boot records"
    local report
    report=$(xorriso -indev "${ISO}" -report_el_torito plain -report_system_area plain 2>&1) \
        || die "xorriso cannot read the ISO: ${report}"
    printf '%s\n' "${report}"
    file "${ISO}"

    # DVDs and virtual machines start from El Torito, USB drives from the MBR
    # (BIOS) or the EFI partition (UEFI).
    grep -Eq '^El Torito boot img : +[0-9]+ +BIOS' <<< "${report}" || die "the ISO has no BIOS boot image."
    grep -Eq '^El Torito boot img : +[0-9]+ +UEFI' <<< "${report}" || die "the ISO has no UEFI boot image."
    grep -Eq '^System area summary:.* grub2-mbr' <<< "${report}" || die "the ISO has no MBR boot code."
    grep -Eq '^System area summary:.* GPT' <<< "${report}" || die "the ISO has no partition table for UEFI."
}

main() {
    check_host
    check_inputs
    stage_files
    build_iso
    verify_iso

    log "Done. $(du -h "${ISO}" | cut -f1) in ${ISO}"
    cat "${BUILD_DIR}/SHA256SUMS"
}

# Run only when executed, so the functions can be sourced and tested.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
