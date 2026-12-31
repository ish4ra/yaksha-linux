#!/usr/bin/env bash
#
# Yaksha Linux, step 4: boot the ISO in a virtual machine and test the system.
#
# Usage: ./scripts/04-test-iso.sh [bios|uefi] [usb|dvd] [live|safe|toram]
#        Without arguments: bios usb live
#
# Boots through the real boot menu, logs in on the serial port, checks the
# system and its services, and starts both desktops.
#
# Environment:
#   BOOT_TIMEOUT  Seconds that each stage of the boot may take (default: 300).
#
# Input:
#   build/yaksha-linux-x86_64.iso, build/kernel/kernel.release
#
# Output, in build/boot-test/<firmware>-<drive>-<entry>/:
#   serial.log   Everything the virtual machine printed
#   *.png        Boot menu, login screen, XFCE4 and i3wm

set -euo pipefail

BOOT_TIMEOUT="${BOOT_TIMEOUT:-300}"

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
ISO="${ROOT_DIR}/build/yaksha-linux-x86_64.iso"

readonly OVMF_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
readonly OVMF_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
readonly LIVE_USER=yaksha
readonly LIVE_PASSWORD=yaksha
# Bash sends this code with every prompt, when it is ready for the next line. It
# stays the same when the prompt in configs/system/bashrc gets another look.
readonly PROMPT=$'\e\\[\\?2004h'

VM_PID=""
WORK_DIR=""
OFFSET=0

log()  { printf '[yaksha] %s\n' "$*"; }
warn() { printf '[yaksha] WARNING: %s\n' "$*" >&2; }
die()  { printf '[yaksha] ERROR: %s\n' "$*" >&2; exit 1; }

check_host() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] \
        || die "the boot test needs an x86_64 Linux host. Use the GitHub Actions workflow instead."

    command -v qemu-system-x86_64 >/dev/null \
        || die "'qemu-system-x86_64' not found. Run scripts/00-setup-host.sh first."
    [[ -f ${OVMF_CODE} && -f ${OVMF_VARS} ]] \
        || die "the UEFI firmware is missing. Run scripts/00-setup-host.sh first."
    [[ -w /dev/kvm ]] || warn "no access to /dev/kvm. The virtual machine will be slow."
}

check_inputs() {
    [[ ${FIRMWARE} =~ ^(bios|uefi)$ ]] || die "the firmware must be bios or uefi, not '${FIRMWARE}'."
    [[ ${DRIVE} =~ ^(usb|dvd)$ ]] || die "the drive must be usb or dvd, not '${DRIVE}'."
    [[ ${ENTRY} =~ ^(live|safe|toram)$ ]] || die "the menu entry must be live, safe or toram, not '${ENTRY}'."
    [[ ${BOOT_TIMEOUT} =~ ^[1-9][0-9]*$ ]] || die "BOOT_TIMEOUT must be a number of seconds."

    [[ -s ${ISO} ]] || die "missing ${ISO}. Run step 3 first."
    [[ -s ${ROOT_DIR}/build/kernel/kernel.release ]] || die "missing build/kernel/kernel.release."
    RELEASE=$(<"${ROOT_DIR}/build/kernel/kernel.release")
}

# ---------------------------------------------------------------------------
# These checks run inside the virtual machine, as root
# ---------------------------------------------------------------------------

check_system() {
    local entry=$1 release=$2 service
    # Kernel messages would end up in the middle of the output.
    dmesg --console-off
    # Wait for the end of the boot, and name the services that failed, if any.
    systemctl is-system-running --wait || systemctl list-units --failed --no-pager

    [[ $(uname -r) == "${release}" ]]
    [[ $(findmnt -n -o FSTYPE /) == overlay ]]
    case ${entry} in
        safe) grep -qw nomodeset /proc/cmdline ;;
        toram) [[ $(findmnt -n -o FSTYPE /run/live/medium) == tmpfs ]] ;;
    esac

    # One at a time: for a list, is-active is content with a single active service.
    for service in NetworkManager lightdm zramswap; do
        systemctl is-active "${service}"
    done
    [[ $(swapon --noheadings --show=NAME) == /dev/zram0 ]]
    nm-online --quiet --timeout=30

    yaksha-ctl version
    yaksha-ctl status
    yaksha-ctl hw

    # The kernel cuts program names to 15 characters: this is lightdm-gtk-greeter.
    timeout 60 sh -c 'until pgrep -x lightdm-gtk-gre; do sleep 1; done' >/dev/null
    sleep 5
}

# check_session <session> <program>...
check_session() {
    local session=$1 program
    shift
    printf '[Seat:*]\nautologin-user=yaksha\nautologin-session=%s\n' "${session}" \
        > /etc/lightdm/lightdm.conf.d/99-boot-test.conf
    systemctl restart lightdm

    for program in "$@"; do
        # shellcheck disable=SC2016  # The inner shell expands $0.
        timeout 60 sh -c 'until pgrep -u yaksha -x "$0"; do sleep 1; done' "${program}" >/dev/null
    done
    # Let the desktop draw itself. Everything must still be running after that.
    sleep 8
    for program in "$@"; do
        pgrep -u yaksha -x -l "${program}"
    done
}

# ---------------------------------------------------------------------------
# The virtual machine
# ---------------------------------------------------------------------------

# The checks above become a small disk, which the virtual machine runs as a script.
write_checks_disk() {
    local disk="${WORK_DIR}/checks"
    {
        declare -f check_system check_session
        # shellcheck disable=SC2016  # Bash expands these lines in the virtual machine.
        printf '%s\n' 'set -Eeuo pipefail' \
            'trap '\''echo "boot test: failed at: ${BASH_COMMAND}"'\'' ERR' \
            '"$@"' \
            'echo "boot test: passed"'
    } > "${disk}"
    # Disks consist of whole sectors, so fill the last one with spaces.
    printf '%*s\n' $((511 - $(stat -c %s "${disk}") % 512)) '' >> "${disk}"
}

start_vm() {
    write_checks_disk
    mkfifo "${WORK_DIR}/keyboard" "${WORK_DIR}/monitor.in" "${WORK_DIR}/monitor.out"
    # Opened for reading and writing, so that neither side waits for the other.
    exec {KEYBOARD}<>"${WORK_DIR}/keyboard" \
        {MONITOR_IN}<>"${WORK_DIR}/monitor.in" {MONITOR_OUT}<>"${WORK_DIR}/monitor.out"

    local options=(
        -name "yaksha-${FIRMWARE}-${DRIVE}-${ENTRY}"
        -machine q35 -accel kvm -accel tcg -cpu max -smp 2 -m 4096 -no-reboot
        # The boot menu looks for this name, and then also uses the serial port.
        -smbios "type=1,product=yaksha-boot-test"
        -display none -device "VGA,xres=1920,yres=1080,vgamem_mb=64"
        -nic "user,model=virtio-net-pci"
        -serial stdio
        -chardev "pipe,id=monitor,path=${WORK_DIR}/monitor" -mon "chardev=monitor,mode=control"
        -drive "if=none,id=iso,format=raw,readonly=on,file=${ISO}"
        -drive "if=virtio,format=raw,readonly=on,file=${WORK_DIR}/checks"
    )
    case ${DRIVE} in
        usb) options+=(-device qemu-xhci -device "usb-storage,drive=iso,removable=on,bootindex=0") ;;
        dvd) options+=(-device "ide-cd,drive=iso,bootindex=0") ;;
    esac
    if [[ ${FIRMWARE} == uefi ]]; then
        cp -- "${OVMF_VARS}" "${WORK_DIR}/uefi-variables"
        options+=(
            -drive "if=pflash,unit=0,format=raw,readonly=on,file=${OVMF_CODE}"
            -drive "if=pflash,unit=1,format=raw,file=${WORK_DIR}/uefi-variables"
        )
    fi

    qemu-system-x86_64 "${options[@]}" <&"${KEYBOARD}" >"${SERIAL_LOG}" 2>"${WORK_DIR}/qemu.log" &
    VM_PID=$!
    qmp '{"execute": "qmp_capabilities"}' || die "QEMU did not start: $(<"${WORK_DIR}/qemu.log")"
}

vm_is_running() {
    [[ -n ${VM_PID} ]] && kill -0 "${VM_PID}" 2>/dev/null
}

# Give QEMU a command and wait for its answer. It may report events before that.
qmp() {
    local answer
    printf '%s\n' "$1" >&"${MONITOR_IN}"
    while IFS= read -r -t 30 -u "${MONITOR_OUT}" answer; do
        case ${answer} in
            *'"return"'*) return 0 ;;
            *'"error"'*) warn "QEMU: ${answer}"; return 1 ;;
        esac
    done
    warn "QEMU did not answer: $1"
    return 1
}

press() {
    qmp "{\"execute\": \"send-key\", \"arguments\": {\"keys\": [{\"type\": \"qcode\", \"data\": \"$1\"}]}}"
}

screenshot() {
    qmp "{\"execute\": \"screendump\", \"arguments\": {\"filename\": \"${OUTPUT_DIR}/$1.png\", \"format\": \"png\"}}"
}

# Type a line on the serial port. From here on, wait_for only sees newer output.
type_line() {
    OFFSET=$(stat -c %s "${SERIAL_LOG}")
    printf '%s\r' "$1" >&"${KEYBOARD}"
}

new_output() {
    tail -c "+$((OFFSET + 1))" "${SERIAL_LOG}"
}

# wait_for <seconds> <description> <pattern>
wait_for() {
    local limit=$1 description=$2 pattern=$3
    local start=${SECONDS}
    until grep -Eaq -- "${pattern}" < <(new_output); do
        if grep -Eaq 'Kernel panic|BOOT FAILED|\(initramfs\)|boot test: failed' < <(new_output); then
            die "failed before: ${description}"
        fi
        vm_is_running || die "the virtual machine stopped before: ${description}. $(tail -n 3 "${WORK_DIR}/qemu.log")"
        ((SECONDS - start < limit)) || die "still waiting after ${limit} seconds for: ${description}"
        sleep 0.5
    done
    log "$(printf '%4d s  %s' "${SECONDS}" "${description}")"
}

# Run one of the checks inside the virtual machine, and show what it prints.
run_check() {
    type_line "sudo bash /dev/vda $*"
    wait_for 240 "$1 $2" 'boot test: passed'
    new_output | tr -d '\r' \
        | sed -e 1d -e '/boot test: passed/,$d' -e 's/\x1b\[?2004[hl]//g' -e 's/^/    /'
}

stop_vm() {
    type_line 'sudo poweroff'
    local second
    for ((second = 0; second < 90; second++)); do
        if ! vm_is_running; then
            log "$(printf '%4d s  %s' "${SECONDS}" "Power off")"
            return
        fi
        sleep 1
    done
    die "the system did not power off."
}

cleanup() {
    local status=$?
    trap - EXIT
    if vm_is_running; then
        [[ ${status} -eq 0 ]] || screenshot failed || true
        kill "${VM_PID}" 2>/dev/null || true
        wait "${VM_PID}" 2>/dev/null || true
    fi
    if [[ ${status} -ne 0 && -s ${SERIAL_LOG:-} ]]; then
        printf '\n[yaksha] The last lines of %s:\n' "${SERIAL_LOG}" >&2
        tail -n 60 "${SERIAL_LOG}" | tr -d '\r' >&2
    fi
    [[ -z ${WORK_DIR} ]] || rm -rf -- "${WORK_DIR}"
    exit "${status}"
}

main() {
    FIRMWARE="${1:-bios}"
    DRIVE="${2:-usb}"
    ENTRY="${3:-live}"
    check_host
    check_inputs

    OUTPUT_DIR="${ROOT_DIR}/build/boot-test/${FIRMWARE}-${DRIVE}-${ENTRY}"
    SERIAL_LOG="${OUTPUT_DIR}/serial.log"
    rm -rf -- "${OUTPUT_DIR}"
    mkdir -p "${OUTPUT_DIR}"
    WORK_DIR=$(mktemp -d)
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    log "Booting ${ISO##*/}: ${FIRMWARE}, ${DRIVE}, ${ENTRY}"
    SECONDS=0
    start_vm

    wait_for "${BOOT_TIMEOUT}" "Boot menu" 'Yaksha Linux \(Live'
    sleep 1
    screenshot 1-boot-menu
    # Nobody touches the first entry, so that the countdown is tested as well.
    case ${ENTRY} in
        safe) press down; press ret ;;
        toram) press down; press down; press ret ;;
    esac

    wait_for "${BOOT_TIMEOUT}" "Kernel ${RELEASE}" "Linux version ${RELEASE//./\\.} "
    wait_for "${BOOT_TIMEOUT}" "Userspace (systemd)" 'Welcome to .*Yaksha Linux'
    wait_for "${BOOT_TIMEOUT}" "Login prompt" 'yaksha login:'

    type_line "${LIVE_USER}"
    wait_for 60 "Password prompt" 'Password:'
    type_line "${LIVE_PASSWORD}"
    wait_for 60 "Shell with the yaksha-fetch banner" "Kernel.*${RELEASE//./\\.}"
    wait_for 60 "Shell prompt" "${PROMPT}"

    run_check check_system "${ENTRY}" "${RELEASE}"
    screenshot 2-login-screen
    # Linux cuts process names after 15 characters: yaksha-terminal is yaksha-terminal-icon.
    run_check check_session xfce xfce4-session xfwm4 xfce4-panel xfdesktop yaksha-terminal
    screenshot 3-xfce4
    run_check check_session i3 i3 i3bar picom yaksha-terminal
    screenshot 4-i3wm
    stop_vm

    log "Passed. The log and screenshots are in ${OUTPUT_DIR}"
}

# Run only when executed, so the functions can be sourced and tested.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
