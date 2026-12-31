#!/usr/bin/env bash
#
# Yaksha Linux, step 2: build the root filesystem and compress it for the ISO.
#
# Usage: sudo ./scripts/02-build-rootfs.sh
#
# Environment:
#   BUILD_ID  Name of this build in os-release (default: the date, in UTC).
#
# Input, in build/kernel/:
#   The output of step 1, or the unpacked yaksha-kernel-x86_64 artifact
#
# Output:
#   build/rootfs/                                The root filesystem
#   build/iso-staging/live/filesystem.squashfs   The same, compressed
#   build/iso-staging/live/filesystem.packages   Installed packages and versions

set -euo pipefail

BUILD_ID="${BUILD_ID:-$(date -u +%Y%m%d)}"

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BRANDING_DIR="${ROOT_DIR}/branding"
CONFIG_DIR="${ROOT_DIR}/configs"
KERNEL_DIR="${ROOT_DIR}/build/kernel"
ROOTFS="${ROOT_DIR}/build/rootfs"
STAGING_DIR="${ROOT_DIR}/build/iso-staging"
LIVE_DIR="${STAGING_DIR}/live"

readonly SUITE=trixie
readonly MIRROR=http://deb.debian.org/debian
readonly KEYRING=/usr/share/keyrings/debian-archive-keyring.gpg
readonly LIVE_USER=yaksha
readonly LIVE_PASSWORD=yaksha
readonly MIN_FREE_GB=12

# Packages are installed without their recommendations, which keeps the system
# small. Everything it needs is therefore named here.
readonly CORE_PACKAGES=(
    # Init, live boot and swap in RAM. rsync shows the progress of copy to RAM.
    systemd-sysv dbus-user-session systemd-timesyncd
    live-boot initramfs-tools zstd rsync zram-tools
    sudo locales ca-certificates less iputils-ping

    # Network, Wi-Fi with its regional rules, and the tray applet
    network-manager network-manager-gnome wpasupplicant wireless-regdb

    # Password prompts for administrator tasks
    polkitd mate-polkit

    # Sound, and the speaker and microphone profiles of newer laptops
    pipewire pipewire-pulse wireplumber pulseaudio-utils rtkit alsa-ucm-conf
)
readonly FIRMWARE_PACKAGES=(
    firmware-linux-free firmware-misc-nonfree
    firmware-amd-graphics firmware-intel-graphics firmware-nvidia-graphics
    firmware-iwlwifi firmware-realtek firmware-atheros firmware-mediatek firmware-brcm80211
    firmware-sof-signed
)
readonly DESKTOP_PACKAGES=(
    xorg lightdm lightdm-gtk-greeter
    xfce4-session xfwm4 xfce4-panel xfdesktop4 xfce4-settings
    xfce4-notifyd xfce4-power-manager xfce4-power-manager-plugins
    xfce4-pulseaudio-plugin pulsemixer
    thunar gvfs udisks2 xdg-user-dirs xdg-utils
    # libavcodec lets Firefox play H.264 video.
    firefox-esr libavcodec61
    # Papirus has icons for the programs that Yaksha-Icons does not know. Both
    # themes consist of SVG files, which GTK reads through librsvg.
    papirus-icon-theme librsvg2-common
    fonts-inter fonts-jetbrains-mono fonts-dejavu
)
readonly DEVELOPER_PACKAGES=(
    i3-wm i3status feh rofi alacritty picom brightnessctl
    neovim tmux git curl wget python3
    gcc libc6-dev make
    btop iproute2 bind9-dnsutils openssh-client mtr-tiny
)

log()  { printf '[yaksha] %s\n' "$*"; }
warn() { printf '[yaksha] WARNING: %s\n' "$*" >&2; }
die()  { printf '[yaksha] ERROR: %s\n' "$*" >&2; exit 1; }

check_host() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] \
        || die "the root filesystem needs an x86_64 Linux host. Use the GitHub Actions workflow instead."
    [[ ${EUID} -eq 0 ]] \
        || die "run this script with sudo. It mounts file systems and changes file owners."
    [[ ${ROOT_DIR} != *[[:space:]]* ]] \
        || die "the path of the repository must not contain spaces: ${ROOT_DIR}"

    local command
    for command in debootstrap chroot mount umount tar zstd sha256sum mksquashfs rsvg-convert; do
        command -v "${command}" >/dev/null \
            || die "'${command}' not found. Run scripts/00-setup-host.sh first."
    done
    [[ -r ${KEYRING} ]] || die "missing ${KEYRING}. Run scripts/00-setup-host.sh first."

    local free_gb
    free_gb=$(df -Pk "${ROOT_DIR}" | awk 'NR == 2 { print int($4 / 1048576) }')
    [[ ${free_gb} -ge ${MIN_FREE_GB} ]] \
        || warn "only ${free_gb} GB free. The build may need ${MIN_FREE_GB} GB."
}

check_inputs() {
    [[ ${BUILD_ID} =~ ^[A-Za-z0-9._-]+$ ]] \
        || die "BUILD_ID '${BUILD_ID}' may only have letters, digits, dots, hyphens and underscores."

    local file
    for file in bzImage modules.tar.zst kernel.release config SHA256SUMS; do
        [[ -f ${KERNEL_DIR}/${file} ]] \
            || die "missing ${KERNEL_DIR}/${file}. Run step 1, or unpack the yaksha-kernel-x86_64 artifact there."
    done
    (cd "${KERNEL_DIR}" && sha256sum --check --strict --quiet SHA256SUMS) \
        || die "the kernel files do not match their checksums."

    RELEASE=$(<"${KERNEL_DIR}/kernel.release")
    [[ ${RELEASE} =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?-yaksha$ ]] \
        || die "unexpected kernel release '${RELEASE}'."

    # Without these the live system cannot find or unpack its own root.
    local option
    for option in BLK_DEV_INITRD RD_ZSTD SQUASHFS_ZSTD; do
        grep -Fxq "CONFIG_${option}=y" "${KERNEL_DIR}/config" \
            || die "the kernel was built without CONFIG_${option}."
    done
    for option in SQUASHFS OVERLAY_FS ISO9660_FS BLK_DEV_LOOP USB_STORAGE BLK_DEV_NVME SATA_AHCI; do
        grep -Exq "CONFIG_${option}=[ym]" "${KERNEL_DIR}/config" \
            || die "the kernel was built without CONFIG_${option}."
    done
}

# ---------------------------------------------------------------------------
# Mounts and the chroot
# ---------------------------------------------------------------------------

# Mount points below the root filesystem, the deepest first.
list_mounts() {
    awk -v prefix="${ROOTFS}/" 'index($5, prefix) == 1 { print $5 }' /proc/self/mountinfo | sort -r
}

unmount_rootfs() {
    local mount_point
    while IFS= read -r mount_point; do
        umount -- "${mount_point}" 2>/dev/null || umount --lazy -- "${mount_point}" || true
    done < <(list_mounts)
    [[ -z $(list_mounts) ]]
}

# Private mounts, so that unmounting them never reaches the /dev/pts of the host.
mount_rootfs() {
    local path
    for path in /proc /sys /dev /dev/pts; do
        mount --bind --make-private "${path}" "${ROOTFS}${path}"
    done
}

cleanup() {
    local status=$?
    trap - EXIT
    unmount_rootfs || warn "some mounts below ${ROOTFS} are still active."
    exit "${status}"
}

# Run a command inside the root filesystem, with a clean environment.
in_rootfs() {
    chroot "${ROOTFS}" /usr/bin/env -i \
        HOME=/root LANG=C.UTF-8 DEBIAN_FRONTEND=noninteractive \
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
        "$@"
}

# ---------------------------------------------------------------------------
# Debian, packages and kernel
# ---------------------------------------------------------------------------

bootstrap() {
    # An interrupted run can leave the /dev of the host mounted in the old tree.
    # Nothing is deleted before every mount is gone.
    unmount_rootfs || die "cannot unmount everything below ${ROOTFS}. Restart the host and try again."
    rm -rf --one-file-system -- "${ROOTFS}" "${LIVE_DIR}"
    mkdir -p "${ROOTFS}" "${LIVE_DIR}"

    log "Bootstrapping Debian ${SUITE}"
    debootstrap --arch=amd64 --variant=minbase --force-check-gpg --keyring="${KEYRING}" \
        --components=main,contrib,non-free-firmware "${SUITE}" "${ROOTFS}" "${MIRROR}"
}

install_packages() {
    log "Installing packages"
    rm -f -- "${ROOTFS}/etc/apt/sources.list"
    install -m 0644 "${CONFIG_DIR}/system/debian.sources" "${ROOTFS}/etc/apt/sources.list.d/"
    cp --dereference /etc/resolv.conf "${ROOTFS}/etc/resolv.conf"

    # Package scripts must not start services on the build host.
    printf '#!/bin/sh\nexit 101\n' > "${ROOTFS}/usr/sbin/policy-rc.d"
    chmod 0755 "${ROOTFS}/usr/sbin/policy-rc.d"

    local apt=(
        in_rootfs apt-get -q -y --no-install-recommends
        -o Acquire::Retries=5 -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-unsafe-io
    )
    "${apt[@]}" update
    "${apt[@]}" dist-upgrade
    "${apt[@]}" install "${CORE_PACKAGES[@]}" "${FIRMWARE_PACKAGES[@]}" \
        "${DESKTOP_PACKAGES[@]}" "${DEVELOPER_PACKAGES[@]}"
}

install_kernel() {
    log "Installing kernel ${RELEASE}"
    # The archive starts at usr/lib/modules/, because /lib is a link on Debian.
    tar -C "${ROOTFS}" -xf "${KERNEL_DIR}/modules.tar.zst"
    install -m 0644 "${KERNEL_DIR}/bzImage" "${ROOTFS}/boot/vmlinuz-${RELEASE}"
    install -m 0644 "${KERNEL_DIR}/config" "${ROOTFS}/boot/config-${RELEASE}"
    in_rootfs depmod -a "${RELEASE}"
}

# Includes the live-boot scripts and every storage driver that is a module.
build_initramfs() {
    log "Generating the initramfs"
    # Without RESUME, the swap space of the build host could end up in the image.
    printf 'COMPRESS=zstd\nRESUME=none\n' > "${ROOTFS}/etc/initramfs-tools/conf.d/yaksha"
    # live-boot would add three graphics drivers with all their firmware. The boot
    # is visible without them, and they load from the root filesystem later.
    in_rootfs dpkg-statoverride --update --add root root 0644 /usr/share/initramfs-tools/hooks/kms
    in_rootfs update-initramfs -c -k "${RELEASE}"
    chmod 0644 "${ROOTFS}/boot/initrd.img-${RELEASE}"
}

# ---------------------------------------------------------------------------
# Yaksha: tools, branding, desktop and identity
# ---------------------------------------------------------------------------

# Compile inside the root filesystem, so that the tools match its C library.
install_tools() {
    log "Compiling yaksha-fetch and yaksha-ctl"
    local source_dir="${ROOTFS}/tmp/yaksha-tools"
    mkdir -p "${source_dir}/branding"
    cp -R "${ROOT_DIR}/Makefile" "${ROOT_DIR}/src" "${source_dir}/"
    cp -R "${BRANDING_DIR}/ascii" "${source_dir}/branding/"
    in_rootfs make -C /tmp/yaksha-tools install
    rm -rf -- "${source_dir}"
}

# render <svg> <width> <height> <png>
render() {
    rsvg-convert --width "$2" --height "$3" --output "$4" "$1"
}

install_branding() {
    log "Exporting wallpapers, logos and icons"
    local share="${ROOTFS}/usr/share/yaksha"
    local logos="${BRANDING_DIR}/logos"
    local wallpapers="${BRANDING_DIR}/wallpapers"
    mkdir -p "${share}/logos" "${share}/wallpapers"
    install -m 0644 "${BRANDING_DIR}/ascii/yaksha-ascii.txt" "${share}/ascii.txt"

    render "${wallpapers}/yaksha-obsidian-emblem.svg" 3840 2160 "${share}/wallpapers/obsidian-emblem.png"
    render "${wallpapers}/yaksha-dev-minimal.svg" 3840 2160 "${share}/wallpapers/dev-minimal.png"
    # The wallpaper of the desktop and the login screen
    install -m 0644 "${wallpapers}/yaksha-blade.jpg" "${share}/wallpapers/blade.jpg"

    render "${logos}/yaksha-logo-v1-mask.svg" 512 512 "${share}/logos/mask.png"
    render "${logos}/yaksha-logo-v2-monogram.svg" 512 512 "${share}/logos/monogram.png"
    render "${logos}/yaksha-logo-v3-crest.svg" 512 512 "${share}/logos/crest.png"
    render "${logos}/yaksha-logo-mono-white.svg" 512 512 "${share}/logos/mono-white.png"

    # The login screen shows the mask in the white of the desktop icons.
    sed 's/#FFFFFF/#F1F5F9/' "${logos}/yaksha-logo-mono-white.svg" \
        | rsvg-convert --width 96 --height 96 --output "${share}/logos/mask-white.png"

    # "yaksha" is the mask, and "yaksha-menu" the monogram. The icon theme has a
    # white version of the second.
    local icons="${ROOTFS}/usr/share/icons/hicolor"
    local size
    for size in 16 22 24 32 48 64 128 256; do
        mkdir -p "${icons}/${size}x${size}/apps"
        render "${logos}/yaksha-logo-v1-mask.svg" "${size}" "${size}" "${icons}/${size}x${size}/apps/yaksha.png"
        render "${logos}/yaksha-logo-v2-monogram.svg" "${size}" "${size}" "${icons}/${size}x${size}/apps/yaksha-menu.png"
    done
    install -D -m 0644 "${logos}/yaksha-logo-v1-mask.svg" "${icons}/scalable/apps/yaksha.svg"
    install -D -m 0644 "${logos}/yaksha-logo-v2-monogram.svg" "${icons}/scalable/apps/yaksha-menu.svg"
    in_rootfs gtk-update-icon-cache --force --quiet /usr/share/icons/hicolor
}

install_icons() {
    log "Installing the icon theme"
    local theme="${ROOTFS}/usr/share/icons/Yaksha-Icons"
    cp -R "${BRANDING_DIR}/icons/Yaksha-Icons" "${theme}"

    # Programs first look for the icon of the exact file type, such as
    # "image-png", and would find it in Papirus. Point every type to its family.
    local type name family
    local -A families=()
    while IFS=: read -r type family; do
        families[${type}]=${family}
    done < "${ROOTFS}/usr/share/mime/generic-icons"
    while read -r type; do
        name=${type/\//-}
        family=${families[${type}]:-${type%%/*}-x-generic}
        if [[ -e ${theme}/mimetypes/${family}.svg && ! -e ${theme}/mimetypes/${name}.svg ]]; then
            ln -s "${family}.svg" "${theme}/mimetypes/${name}.svg"
        fi
    done < "${ROOTFS}/usr/share/mime/types"

    # Lines get heavier as an icon grows. These copies have thinner ones, for
    # icons from 22 and from 41 px. index.theme says which size uses which.
    local contexts=(actions apps categories devices emblems mimetypes places status)
    local copy
    for copy in medium:0.8 large:0.5; do
        mkdir "${theme}/${copy%:*}"
        (cd "${theme}" && cp -R "${contexts[@]}" "${copy%:*}/")
        find "${theme}/${copy%:*}" -type f -name '*.svg' \
            -exec sed -i "s/stroke-width=\"1\"/stroke-width=\"${copy#*:}\"/" {} +
    done
    chmod -R u=rwX,go=rX "${theme}"

    in_rootfs gtk-update-icon-cache --force --quiet /usr/share/icons/Yaksha-Icons
}

# write_xpm <file> <edge color> <row>...
# In a row, "#" is the edge, "." the title bar and a space is transparent.
write_xpm() {
    local file=$1 edge=$2
    shift 2
    {
        printf '/* XPM */\nstatic char *image[] = {\n"%d %d 3 1",\n' "${#1}" "$#"
        printf '"# c %s",\n". c #0D0D12",\n"  c None",\n' "${edge}"
        printf '"%s",\n' "$@"
        printf '};\n'
    } > "${file}"
}

# write_button <file without .png> <color> <path data on a grid of 16 units>
write_button() {
    rsvg-convert --output "$1.png" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="30" height="40" viewBox="-7 -12 30 40">
  <path fill="#0D0D12" d="M-7-12h30v40h-30z"/>
  <path fill="none" stroke="$2" stroke-width="1.1" stroke-linecap="round" stroke-linejoin="round" d="$3"/>
</svg>
SVG
}

# Images for the XFCE window borders: a flat title bar with round upper corners,
# a frame of 1 px, and buttons made of thin lines.
make_window_theme() {
    local theme="${ROOTFS}/usr/share/themes/Yaksha-Obsidian/xfwm4"
    local name state edge color i

    local square='M5.5 4.5h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-5a1 1 0 0 1 1-1z'
    local -A buttons=(
        [hide]='M4 8h8'
        [maximize]="${square}"
        [maximize-toggled]='M4.5 6.5h5v5h-5zM6.5 6.5v-2h5v5h-2'
        [close]='M4.5 4.5l7 7M11.5 4.5l-7 7'
        [shade]='M4.5 9.5L8 6l3.5 3.5'
        [shade-toggled]='M4.5 6.5L8 10l3.5-3.5'
        [stick]='M8 6.5a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3z'
        [stick-toggled]='M8 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6z'
        [menu]='M4 5.5h8M4 10.5h8'
    )
    for name in "${!buttons[@]}"; do
        for state in active inactive prelight pressed; do
            case ${state} in
                active)   color='#8A93A3' ;;
                inactive) color='#4A5160' ;;
                *)        color='#FFFFFF' ;;
            esac
            [[ ${name} != close || ${color} != '#FFFFFF' ]] || color='#FF2A54'
            write_button "${theme}/${name}-${state}" "${color}" "${buttons[${name}]}"
        done
    done

    # The title bar is as high as the buttons, plus the edge above them.
    local title=("#") side=("#") bottom_left=() bottom_right=()
    local left=("   #" " ##." " #.." "#...") right=("#   " ".## " "..# " "...#")
    for ((i = 1; i < 41; i++)); do
        title+=(".")
        side+=("#")
    done
    for ((i = 4; i < 41; i++)); do
        left+=("#...")
        right+=("...#")
    done
    for ((i = 1; i < 16; i++)); do
        bottom_left+=("#               ")
        bottom_right+=("               #")
    done
    bottom_left+=(" ###############")
    bottom_right+=("############### ")

    for state in active inactive; do
        edge='#363642'
        [[ ${state} == active ]] || edge='#26262F'
        for i in 1 2 3 4 5; do
            write_xpm "${theme}/title-${i}-${state}.xpm" "${edge}" "${title[@]}"
        done
        write_xpm "${theme}/top-left-${state}.xpm" "${edge}" "${left[@]}"
        write_xpm "${theme}/top-right-${state}.xpm" "${edge}" "${right[@]}"
        for name in left right; do
            write_xpm "${theme}/${name}-${state}.xpm" "${edge}" "${side[@]}"
        done
        write_xpm "${theme}/bottom-${state}.xpm" "${edge}" "################"
        write_xpm "${theme}/bottom-left-${state}.xpm" "${edge}" "${bottom_left[@]}"
        write_xpm "${theme}/bottom-right-${state}.xpm" "${edge}" "${bottom_right[@]}"
    done
}

install_configs() {
    log "Installing the desktop configuration"

    # Defaults for every new user, including the live user.
    local skel="${ROOTFS}/etc/skel"
    local name
    mkdir -p "${skel}/.config"
    for name in alacritty gtk-3.0 i3 picom rofi xfce4; do
        cp -R "${CONFIG_DIR}/${name}" "${skel}/.config/"
    done
    cat "${CONFIG_DIR}/system/bashrc" >> "${skel}/.bashrc"
    chmod -R u=rwX,go=rX "${skel}"

    # Theme and window borders.
    cp -R "${CONFIG_DIR}/themes/Yaksha-Obsidian" "${ROOTFS}/usr/share/themes/"
    make_window_theme
    chmod -R u=rwX,go=rX "${ROOTFS}/usr/share/themes/Yaksha-Obsidian"

    # XFCE stores wallpapers by monitor name, which is unknown until it runs.
    # Replace the image that it shows on monitors without a setting.
    local fallback=/usr/share/backgrounds/xfce/xfce-x.svg
    in_rootfs dpkg-divert --local --rename --add "${fallback}"
    ln -sfn /usr/share/yaksha/wallpapers/blade.jpg "${ROOTFS}${fallback}"

    # Hide what is of no use in a program menu: parts of the i3 session, second
    # entries for the same program, and what yaksha-menu does. Files in /usr/local
    # win over those in /usr/share.
    local applications="${ROOTFS}/usr/local/share/applications"
    mkdir -p "${applications}"
    for name in picom rofi rofi-theme-selector thunar-bulk-rename xfce4-mail-reader \
        xfce4-terminal-emulator xfce4-file-manager xfce4-web-browser; do
        printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nNoDisplay=true\n' "${name}" "${name}" \
            > "${applications}/${name}.desktop"
    done

    # The menu shows what a program is for, and then its name.
    local entry title generic
    for entry in 'Alacritty|Terminal|Alacritty' 'thunar|Files|Thunar' 'firefox-esr|Browser|Firefox' \
        'nvim|Text Editor|Neovim' 'btop|System Monitor|btop'; do
        IFS='|' read -r name title generic <<< "${entry}"
        awk -v title="${title}" -v generic="${generic}" '
            /^\[/ { main = ($0 == "[Desktop Entry]"); print
                     if (main) print "Name=" title "\nGenericName=" generic; next }
            main && /^(Name|GenericName)(\[|=)/ { next }
            # This puts a program at the top of the desktop menu, see below.
            main && /^Categories=/ && generic ~ /^(Alacritty|Thunar|Firefox)$/ { $0 = $0 "X-Xfce-Toplevel;" }
            { print }' "${ROOTFS}/usr/share/applications/${name}.desktop" > "${applications}/${name}.desktop"
    done

    # "Log Out" opens the power screen instead of the XFCE dialog.
    printf '[Desktop Entry]\nType=Application\nName=Power\nComment=%s\nExec=yaksha-menu power\nIcon=system-shutdown\nCategories=System;X-Xfce-Toplevel;\n' \
        'Lock, log out, suspend, restart or shut down' > "${applications}/xfce4-session-logout.desktop"

    # The desktop menu starts with these programs. XFCE has general names there.
    mkdir -p "${skel}/.config/menus" "${skel}/.cache"
    sed -e 's/xfce4-terminal-emulator\.desktop/Alacritty.desktop/' \
        -e 's/xfce4-file-manager\.desktop/thunar.desktop/' \
        -e 's/xfce4-web-browser\.desktop/firefox-esr.desktop/' \
        "${ROOTFS}/etc/xdg/menus/xfce-applications.menu" > "${skel}/.config/menus/xfce-applications.menu"
    # Rofi lists the most used programs first. Start with these.
    printf '%s\n' '5 Alacritty.desktop' '4 firefox-esr.desktop' '3 thunar.desktop' \
        '2 nvim.desktop' '1 btop.desktop' > "${skel}/.cache/rofi3.druncache"
    chmod -R u=rwX,go=rX "${skel}"

    # Login screen. These files leave the ones that belong to packages alone.
    install -D -m 0644 "${CONFIG_DIR}/lightdm/50-yaksha.conf" \
        "${ROOTFS}/etc/lightdm/lightdm.conf.d/50-yaksha.conf"
    install -D -m 0644 "${CONFIG_DIR}/lightdm/lightdm-gtk-greeter.conf" \
        "${ROOTFS}/usr/share/lightdm/lightdm-gtk-greeter.conf.d/50-yaksha.conf"
    install -D -m 0644 -t "${ROOTFS}/usr/share/yaksha/sessions" "${CONFIG_DIR}"/lightdm/sessions/*.desktop

    install -m 0644 "${CONFIG_DIR}/system/zramswap" "${ROOTFS}/etc/default/zramswap"
    install -m 0644 "${CONFIG_DIR}/system/yaksha-banner.sh" "${ROOTFS}/etc/profile.d/yaksha-banner.sh"
    install -m 0755 "${CONFIG_DIR}/system/yaksha-menu" "${ROOTFS}/usr/bin/yaksha-menu"
    install -D -m 0755 "${CONFIG_DIR}/system/yaksha-terminal-icon" "${ROOTFS}/usr/libexec/yaksha-terminal-icon"
    install -D -m 0644 "${CONFIG_DIR}/system/yaksha-terminal-icon.desktop" \
        "${ROOTFS}/etc/xdg/autostart/yaksha-terminal-icon.desktop"
}

set_identity() {
    log "Setting the system identity"
    # The diversion keeps package updates from restoring the Debian file.
    in_rootfs dpkg-divert --local --no-rename --add \
        --divert /usr/lib/os-release.debian /usr/lib/os-release
    install -m 0644 "${CONFIG_DIR}/system/os-release" "${ROOTFS}/usr/lib/os-release"
    printf 'BUILD_ID=%s\n' "${BUILD_ID}" >> "${ROOTFS}/usr/lib/os-release"

    printf 'yaksha\n' > "${ROOTFS}/etc/hostname"
    printf '%s\n' '127.0.0.1 localhost' '127.0.1.1 yaksha' \
        '::1       localhost ip6-localhost ip6-loopback' \
        'ff02::1   ip6-allnodes' 'ff02::2   ip6-allrouters' > "${ROOTFS}/etc/hosts"
    printf 'Yaksha Linux \\n \\l\n\n' > "${ROOTFS}/etc/issue"
    printf 'Yaksha Linux\n' > "${ROOTFS}/etc/issue.net"
    # The terminal banner takes the place of the message of the day.
    : > "${ROOTFS}/etc/motd"

    printf 'en_US.UTF-8 UTF-8\n' > "${ROOTFS}/etc/locale.gen"
    in_rootfs locale-gen
    in_rootfs update-locale LANG=en_US.UTF-8
}

create_live_user() {
    log "Creating the live user"
    local group
    local groups=()
    for group in sudo adm audio video render plugdev netdev cdrom dip users; do
        if in_rootfs getent group "${group}" >/dev/null; then
            groups+=("${group}")
        fi
    done
    in_rootfs useradd --create-home --shell /bin/bash --comment Yaksha \
        --groups "$(IFS=,; printf '%s' "${groups[*]}")" "${LIVE_USER}"
    printf '%s:%s\n' "${LIVE_USER}" "${LIVE_PASSWORD}" | in_rootfs chpasswd

    local sudoers="${ROOTFS}/etc/sudoers.d/yaksha-live"
    printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "${LIVE_USER}" > "${sudoers}"
    chmod 0440 "${sudoers}"
}

enable_services() {
    log "Enabling services"
    in_rootfs systemctl enable NetworkManager.service lightdm.service zramswap.service
    in_rootfs systemctl set-default graphical.target
    # These would slow down every live boot: nothing they do outlasts a reboot.
    in_rootfs systemctl disable NetworkManager-wait-online.service \
        apt-daily.timer apt-daily-upgrade.timer man-db.timer
}

# ---------------------------------------------------------------------------
# Check, clean and compress
# ---------------------------------------------------------------------------

verify_rootfs() {
    log "Checking the root filesystem"
    local name
    for name in NetworkManager lightdm zramswap; do
        in_rootfs systemctl is-enabled --quiet "${name}.service" || die "${name} is not enabled."
    done
    in_rootfs visudo --check --quiet || die "the sudo configuration is not valid."
    in_rootfs yaksha-fetch
    in_rootfs yaksha-ctl version
    in_rootfs yaksha-menu help

    # i3 only reads the file here. It needs no screen for that.
    in_rootfs i3 -C -c "/home/${LIVE_USER}/.config/i3/config" || die "i3 rejects its configuration."

    for name in "JetBrains Mono" "Inter"; do
        [[ $(in_rootfs fc-match --format='%{family}' "${name}") == "${name}"* ]] \
            || die "the font '${name}' is missing."
    done

    # A link without its target would leave a gap in a menu.
    name=$(find "${ROOTFS}/usr/share/icons/Yaksha-Icons" -xtype l -print -quit)
    [[ -z ${name} ]] || die "the icon theme has a broken link: ${name}"

    local contents
    contents=$(in_rootfs lsinitramfs "/boot/initrd.img-${RELEASE}")
    for name in scripts/live usr/bin/rsync "usr/lib/modules/${RELEASE}/modules.dep"; do
        grep -Fxq "${name}" <<< "${contents}" || die "the initramfs has no ${name}."
    done
}

clean_rootfs() {
    log "Cleaning up"
    in_rootfs apt-get clean
    # An empty machine-id makes every boot create its own.
    : > "${ROOTFS}/etc/machine-id"
    rm -f -- "${ROOTFS}/usr/sbin/policy-rc.d" "${ROOTFS}/etc/resolv.conf" \
        "${ROOTFS}/var/lib/dbus/machine-id" "${ROOTFS}/var/lib/systemd/random-seed"
    unmount_rootfs || die "cannot unmount everything below ${ROOTFS}."
    find "${ROOTFS}/var/lib/apt/lists" "${ROOTFS}/var/log" -type f -delete
    find "${ROOTFS}/run" "${ROOTFS}/tmp" "${ROOTFS}/var/tmp" -mindepth 1 -delete
}

compress_rootfs() {
    log "Compressing the root filesystem"
    # shellcheck disable=SC2016  # dpkg-query expands these, not the shell.
    in_rootfs dpkg-query -W -f='${Package} ${Version}\n' > "${LIVE_DIR}/filesystem.packages"
    # Step 3 puts the kernel and the initramfs next to this file on the ISO.
    mksquashfs "${ROOTFS}" "${LIVE_DIR}/filesystem.squashfs" \
        -noappend -comp zstd -Xcompression-level 19 -b 1M -no-progress \
        -wildcards -e 'boot/vmlinuz-*' 'boot/initrd.img-*'
    # Step 3 does not need root, so it must be able to write here.
    chown -R --reference="${ROOT_DIR}" "${STAGING_DIR}"
}

main() {
    check_host
    check_inputs

    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    bootstrap
    mount_rootfs
    install_packages
    install_kernel
    install_tools
    install_branding
    install_icons
    install_configs
    set_identity
    create_live_user
    enable_services
    build_initramfs
    verify_rootfs
    clean_rootfs
    compress_rootfs

    log "Done. $(du -sh "${ROOTFS}" | cut -f1) of files, compressed in ${LIVE_DIR}:"
    ls -lh "${LIVE_DIR}"
}

# Run only when executed, so the functions can be sourced and tested.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
