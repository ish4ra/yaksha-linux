#!/usr/bin/env bash
#
# Yaksha Linux, step 1: fetch, configure and compile the -yaksha kernel.
#
# Usage: ./scripts/01-build-kernel.sh
#
# Environment:
#   KERNEL_TAG   Release tag to build (default: v6.18.71). -rc tags are refused.
#   KERNEL_REPO  Git repository that has the tag
#                (default: https://github.com/gregkh/linux, the GitHub mirror
#                of the stable tree, which has every 6.18.y LTS release).
#   JOBS         Parallel compile jobs (default: all CPU cores).
#
# Output, in build/kernel/:
#   bzImage          Bootable kernel image
#   modules.tar.zst  Modules, stored under usr/lib/modules/<release>/
#   kernel.release   Full release string, for example 6.18.71-yaksha
#   config           Final kernel configuration
#   SHA256SUMS       Checksums of the files above

set -euo pipefail

KERNEL_TAG="${KERNEL_TAG:-v6.18.71}"
KERNEL_REPO="${KERNEL_REPO:-https://github.com/gregkh/linux}"

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
FRAGMENT="${ROOT_DIR}/kernel/yaksha.config"
BUILD_DIR="${ROOT_DIR}/build"
SRC_DIR="${BUILD_DIR}/linux-src"
STAGE_DIR="${BUILD_DIR}/modules-stage"
OUT_DIR="${BUILD_DIR}/kernel"

readonly MIN_FREE_GB=15

log()  { printf '[yaksha] %s\n' "$*"; }
warn() { printf '[yaksha] WARNING: %s\n' "$*" >&2; }
die()  { printf '[yaksha] ERROR: %s\n' "$*" >&2; exit 1; }

check_inputs() {
    [[ ${KERNEL_TAG} != *-rc* ]] \
        || die "KERNEL_TAG '${KERNEL_TAG}' is a release candidate. Use a stable tag such as v6.18.71."
    [[ ${KERNEL_TAG} =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] \
        || die "KERNEL_TAG '${KERNEL_TAG}' is not a release tag such as v6.18 or v6.18.71."
    [[ ${KERNEL_REPO} =~ ^https://[A-Za-z0-9._/-]+$ ]] \
        || die "KERNEL_REPO '${KERNEL_REPO}' must be a plain https:// URL."
    [[ -z ${JOBS:-} || ${JOBS} =~ ^[1-9][0-9]*$ ]] \
        || die "JOBS '${JOBS}' must be a positive number."
    [[ -f ${FRAGMENT} ]] || die "missing config fragment: ${FRAGMENT}"
}

check_host() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] \
        || die "kernel builds need an x86_64 Linux host. Use the GitHub Actions workflow instead."

    local command
    for command in git make gcc bc bison flex zstd depmod sha256sum; do
        command -v "${command}" >/dev/null \
            || die "'${command}' not found. Run scripts/00-setup-host.sh first."
    done

    mkdir -p "${BUILD_DIR}"
    local free_gb
    free_gb=$(df -Pk "${BUILD_DIR}" | awk 'NR == 2 { print int($4 / 1048576) }')
    [[ ${free_gb} -ge ${MIN_FREE_GB} ]] \
        || warn "only ${free_gb} GB free. A full build may need ${MIN_FREE_GB} GB."
}

# True when SRC_DIR already holds the requested tag from the requested repo.
source_is_current() {
    [[ -d ${SRC_DIR}/.git ]] || return 1
    local origin tag_commit head_commit
    origin=$(git -C "${SRC_DIR}" remote get-url origin 2>/dev/null) || return 1
    tag_commit=$(git -C "${SRC_DIR}" rev-parse -q --verify "refs/tags/${KERNEL_TAG}^{commit}") || return 1
    head_commit=$(git -C "${SRC_DIR}" rev-parse -q --verify HEAD) || return 1
    [[ ${origin} == "${KERNEL_REPO}" && ${tag_commit} == "${head_commit}" ]]
}

fetch_source() {
    if source_is_current; then
        log "Reusing ${KERNEL_TAG} source in ${SRC_DIR}"
        return
    fi

    log "Cloning ${KERNEL_TAG} from ${KERNEL_REPO}"
    # Clone beside the final path, so an interrupted clone is never reused.
    local partial="${SRC_DIR}.partial"
    rm -rf -- "${partial}" "${SRC_DIR}"
    git -c advice.detachedHead=false clone --depth 1 --branch "${KERNEL_TAG}" \
        "${KERNEL_REPO}" "${partial}"
    mv -- "${partial}" "${SRC_DIR}"
}

# Kconfig silently drops options with unmet dependencies or unknown names.
# Every setting in the fragment must survive into the final .config.
verify_config() {
    local config=$1
    local line symbol
    local failed=0

    while IFS= read -r line || [[ -n ${line} ]]; do
        if [[ ${line} =~ ^CONFIG_[A-Za-z0-9_]+= ]]; then
            if ! grep -Fxq -- "${line}" "${config}"; then
                symbol=${line%%=*}
                warn "wanted ${line}, got: $(grep -E "^(# )?${symbol}[= ]" "${config}" || echo 'no such option')"
                failed=$((failed + 1))
            fi
        elif [[ ${line} =~ ^#\ (CONFIG_[A-Za-z0-9_]+)\ is\ not\ set$ ]]; then
            symbol=${BASH_REMATCH[1]}
            if grep -q -- "^${symbol}=" "${config}"; then
                warn "wanted ${symbol} off, got: $(grep -- "^${symbol}=" "${config}")"
                failed=$((failed + 1))
            fi
        fi
    done < "${FRAGMENT}"

    [[ ${failed} -eq 0 ]] || die "${failed} settings from kernel/yaksha.config were not applied."
    log "Every setting in kernel/yaksha.config is active."
}

configure_kernel() {
    log "Configuring: x86_64_defconfig + kernel/yaksha.config"
    (
        cd "${SRC_DIR}"
        make ARCH=x86_64 x86_64_defconfig
        # -m merges only; olddefconfig then resolves the dependencies.
        ARCH=x86_64 ./scripts/kconfig/merge_config.sh -m .config "${FRAGMENT}"
        make ARCH=x86_64 olddefconfig
    )
    verify_config "${SRC_DIR}/.config"
}

compile_kernel() {
    local jobs="${JOBS:-$(nproc)}"
    log "Compiling bzImage and modules with ${jobs} jobs"

    # Fixed build identity and timestamp, taken from the source commit.
    local commit_time
    commit_time=$(git -C "${SRC_DIR}" log -1 --format=%ct)
    export KBUILD_BUILD_USER=yaksha
    export KBUILD_BUILD_HOST=yaksha
    KBUILD_BUILD_TIMESTAMP=$(LC_ALL=C date -u -d "@${commit_time}")
    export KBUILD_BUILD_TIMESTAMP

    # An empty LOCALVERSION stops kbuild from appending "+" to the release.
    make -C "${SRC_DIR}" ARCH=x86_64 LOCALVERSION= -j "${jobs}" bzImage modules
}

package_kernel() {
    local release
    release=$(<"${SRC_DIR}/include/config/kernel.release")
    [[ ${release} == *-yaksha ]] || die "unexpected kernel release '${release}'."

    log "Packaging ${release}"
    rm -rf -- "${STAGE_DIR}" "${OUT_DIR}"
    mkdir -p "${STAGE_DIR}/usr" "${OUT_DIR}"

    # Install below usr/, because /lib is a symlink on Debian.
    make -C "${SRC_DIR}" ARCH=x86_64 LOCALVERSION= \
        INSTALL_MOD_PATH="${STAGE_DIR}/usr" INSTALL_MOD_STRIP=1 modules_install

    local module_dir="${STAGE_DIR}/usr/lib/modules/${release}"
    [[ -s ${module_dir}/modules.dep ]] || die "module install is incomplete: ${module_dir}"
    # These links point into the build machine's source tree.
    rm -f -- "${module_dir}/build" "${module_dir}/source"

    tar -C "${STAGE_DIR}" --sort=name --owner=0 --group=0 --numeric-owner \
        -I 'zstd -T0 -15' -cf "${OUT_DIR}/modules.tar.zst" "usr/lib/modules/${release}"
    install -m 0644 "${SRC_DIR}/arch/x86/boot/bzImage" "${OUT_DIR}/bzImage"
    install -m 0644 "${SRC_DIR}/.config" "${OUT_DIR}/config"
    printf '%s\n' "${release}" > "${OUT_DIR}/kernel.release"
    (cd "${OUT_DIR}" && sha256sum bzImage modules.tar.zst kernel.release config > SHA256SUMS)

    rm -rf -- "${STAGE_DIR}"
}

main() {
    check_inputs
    check_host
    fetch_source
    configure_kernel
    compile_kernel
    package_kernel
    log "Done. Output in ${OUT_DIR}:"
    ls -lh "${OUT_DIR}"
}

# Run only when executed, so the functions can be sourced and tested.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
