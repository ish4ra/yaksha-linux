# Yaksha Linux Architecture

This document describes how Yaksha Linux is built and how it boots. The [README](../README.md) covers what the system is for, and the [Design System](../branding/DESIGN_SYSTEM.md) covers how it looks.

**Status:** Phase 1 (kernel) is implemented. Everything marked *planned* describes the intended design and may change when that phase lands.

## Contents

- [Principles](#principles)
- [Pipeline](#pipeline)
- [Stage 0: Host setup](#stage-0-host-setup)
- [Stage 1: Kernel](#stage-1-kernel)
- [Stage 2: Root filesystem and desktop](#stage-2-root-filesystem-and-desktop)
- [Stage 3: Live ISO](#stage-3-live-iso)
- [Boot flow](#boot-flow)
- [Cloud builds](#cloud-builds)
- [Repository layout](#repository-layout)
- [Known limits](#known-limits)

---

## Principles

1. **Build in the cloud.** Kernel, root filesystem and ISO builds run on GitHub Actions. A laptop is only needed for editing.
2. **Each stage has a file contract.** A stage reads known files and writes known files under `build/`, so one stage can be rebuilt without the others.
3. **Fail early.** A script stops on a dropped kernel option, a missing tool or a wrong version, instead of producing a broken image.
4. **Safe to rerun.** Every script can run again on the same host.

---

## Pipeline

```text
 kernel/yaksha.config          Debian archive            branding/*.svg
          │                          │                          │
          ▼                          ▼                          ▼
 ┌──────────────────┐      ┌───────────────────────────────────────────┐
 │ 01-build-kernel  │      │ 02-build-rootfs                 (planned) │
 │                  │      │ debootstrap → packages → desktops → theme │
 └────────┬─────────┘      └─────────────────────┬─────────────────────┘
          │                                      │
          │ build/kernel/                        │ build/rootfs/
          │                                      │
          └──────────────────┬───────────────────┘
                             ▼
          ┌─────────────────────────────────────┐
          │ 03-build-iso              (planned) │
          │ SquashFS → GRUB → hybrid ISO        │
          └──────────────────┬──────────────────┘
                             ▼
                    yaksha-linux-*.iso
```

| Step | Script | Roadmap phase | Output | Status |
|:---:|---|---|---|---|
| 0 | [`00-setup-host.sh`](../scripts/00-setup-host.sh) | 1 | Installed build tools | Done |
| 1 | [`01-build-kernel.sh`](../scripts/01-build-kernel.sh) | 1 | `build/kernel/` | Done |
| 2 | `02-build-rootfs.sh` | 2 and 3 | `build/rootfs/` | Planned |
| 3 | `03-build-iso.sh` | 4 | Hybrid `.iso` | Planned |

`build/` is ignored by Git.

---

## Stage 0: Host setup

`scripts/00-setup-host.sh` prepares an x86_64 Ubuntu or Debian host. It installs the packages that are missing, then checks that the commands used by later stages exist. It covers all four stages, so a runner is prepared once.

---

## Stage 1: Kernel

### Source

| Setting | Default | Notes |
|---|---|---|
| `KERNEL_TAG` | `v6.18.71` | Release tags only. `-rc` tags are refused. |
| `KERNEL_REPO` | `https://github.com/gregkh/linux` | GitHub mirror of the stable tree. Accepts any HTTPS Git repository that has the tag |
| `JOBS` | All CPU cores | Parallel compile jobs |

The default is a release from the stable tree: mainline Linux 6.18 plus the security and driver fixes published for the LTS series. The mainline repository (`torvalds/linux`) has `v6.18` but none of the `6.18.y` releases.

> [!IMPORTANT]
> The tag is pinned, so builds do not pick up new fixes on their own. Before each public ISO, move the default to the latest `v6.18.y` tag in both `scripts/01-build-kernel.sh` and `.github/workflows/build-kernel.yml`.

To build another release once, without changing the default:

```bash
KERNEL_TAG=v6.18.70 ./scripts/01-build-kernel.sh
```

### Configuration

The kernel starts from the upstream `x86_64_defconfig`. [`kernel/yaksha.config`](../kernel/yaksha.config) is merged over it, and `make olddefconfig` resolves dependencies.

Kconfig drops options with unmet dependencies without failing. The build script therefore compares every line of the fragment with the final `.config` and stops if one was not applied. This also catches options that are renamed in a later kernel.

One rule decides whether a driver is built in or a module:

| Choice | Used for | Reason |
|---|---|---|
| Built in (`=y`) | NVMe, AHCI, USB storage, keyboards, SquashFS, OverlayFS, ISO9660, firmware framebuffer | Must work before the root filesystem is mounted |
| Module (`=m`) | GPU, Wi-Fi, Bluetooth, most Ethernet, audio | Most of these load firmware from the root filesystem, and only the hardware present should use memory |

| Area | Coverage |
|---|---|
| Boot | BIOS and UEFI, EFI stub, zstd kernel and initramfs |
| Graphics | `simpledrm` on VESA and UEFI framebuffers, then Intel, AMD, NVIDIA (nouveau) and virtual GPUs |
| Wi-Fi | Intel, Realtek, Broadcom, Qualcomm Atheros, MediaTek |
| Ethernet | Intel, Realtek, Broadcom, Qualcomm Atheros, USB adapters |
| Audio | HD Audio, USB Audio, Sound Open Firmware. PipeWire runs on top of these ALSA drivers |
| Live system | SquashFS with zstd, OverlayFS, zRAM with zstd as the default compressor |

### Output contract

Later stages depend on these files in `build/kernel/`:

| File | Content |
|---|---|
| `bzImage` | Bootable kernel image |
| `modules.tar.zst` | Stripped modules under `usr/lib/modules/<release>/` |
| `kernel.release` | Release string, for example `6.18.71-yaksha` |
| `config` | Final configuration, installed later as `/boot/config-<release>` |
| `SHA256SUMS` | Checksums of the files above |

Modules are stored below `usr/` because `/lib` is a symbolic link on Debian. Unpack the archive at the root of the target system:

```bash
tar -C build/rootfs -xf build/kernel/modules.tar.zst
```

---

## Stage 2: Root filesystem and desktop

*Planned for Phases 2 and 3.*

1. **Bootstrap.** `debootstrap --variant=minbase` creates a minimal Debian system, verified with the Debian archive keyring.
2. **Kernel.** Unpack `modules.tar.zst`, install `bzImage` and `config` in `/boot`, and generate the initramfs for the version in `kernel.release`.
3. **Base system.** systemd, NetworkManager, PipeWire, firmware packages, zRAM swap and the developer toolkit.
4. **Desktop.** LightDM offers two sessions:

   | Session | Components |
   |---|---|
   | XFCE4 | Minimal XFCE4, Thunar, Alacritty, Firefox ESR |
   | i3wm | i3, Rofi, picom, Alacritty |

5. **Theme.** Apply the colors, fonts and layouts from the Design System.

### Branding conversion

GRUB and Plymouth cannot load SVG files. The build converts the sources in `branding/` and never stores generated files there.

| Source | Output | Used by |
|---|---|---|
| `logos/yaksha-logo-mono-white.svg` | PNG at 1×, 1.5× and 2× | GRUB, Plymouth |
| `logos/yaksha-logo-v1-mask.svg` | PNG | LightDM |
| `logos/yaksha-logo-v2-monogram.svg` | PNG icon sizes | Menu button, bar |
| `wallpapers/yaksha-obsidian-emblem.svg` | PNG | XFCE4, LightDM |
| `wallpapers/yaksha-dev-minimal.svg` | PNG | i3wm |
| `ascii/yaksha-ascii.txt` | Copied to `/usr/share/yaksha/` | fastfetch |

`rsvg-convert` renders the SVG files, ImageMagick handles any compositing, and `grub-mkfont` converts JetBrains Mono for the boot menu.

---

## Stage 3: Live ISO

*Planned for Phase 4.*

1. Clean package caches and machine-specific files from the root filesystem.
2. Compress it with `mksquashfs -comp zstd`.
3. Build a GRUB image for BIOS and one for UEFI.
4. Assemble one hybrid ISO with `grub-mkrescue` and `xorriso`. It can be written to a USB drive directly or copied to a Ventoy drive.
5. Boot the ISO in QEMU twice, with SeaBIOS and with OVMF, before publishing it.

---

## Boot flow

*The kernel part exists today. The rest is planned.*

```text
 Firmware (BIOS or UEFI)
   └─ GRUB                  Yaksha menu, loads kernel and initramfs
       └─ bzImage           6.18 LTS -yaksha kernel, simpledrm console
           └─ initramfs     Finds the live medium
               ├─ SquashFS  Read-only system image (zstd)
               ├─ tmpfs     Writable layer in RAM
               └─ OverlayFS Joins both as /
                   └─ systemd
                       ├─ zRAM swap, NetworkManager, PipeWire
                       └─ LightDM → XFCE4 or i3wm
```

Changes made in a live session are kept in RAM and are lost at shutdown. zRAM compresses unused memory, which leaves more room for that writable layer.

---

## Cloud builds

[`build-kernel.yml`](../.github/workflows/build-kernel.yml) builds the kernel on `ubuntu-latest`. Start it from the repository's **Actions** tab, or with the GitHub CLI:

```bash
gh workflow run build-kernel.yml -f kernel_tag=v6.18.71
```

The job frees disk space, runs scripts 0 and 1, verifies the result, and uploads `build/kernel/` as the artifact **`yaksha-kernel-x86_64`**.

Later workflows download that artifact instead of compiling again. `actions/download-artifact` needs the `run-id` of the kernel build and a token with `actions: read`, because the artifact belongs to another workflow run. The workflow asks GitHub to keep the artifact for 90 days. Run the kernel build again once it has expired.

---

## Repository layout

```text
yaksha-linux/
├── .github/workflows/
│   └── build-kernel.yml       # cloud kernel build
├── branding/                  # SVG sources and Design System
├── docs/
│   ├── ARCHITECTURE.md
│   └── NAME_ARCHIVE.md
├── kernel/
│   └── yaksha.config          # kernel configuration fragment
├── scripts/
│   ├── 00-setup-host.sh
│   └── 01-build-kernel.sh
├── build/                     # generated, ignored by Git
├── LICENSE
└── README.md
```

---

## Known limits

- **Secure Boot:** the kernel is not signed, so Secure Boot must be turned off.
- **External modules:** kernel headers are not packaged, so DKMS drivers such as the proprietary NVIDIA driver cannot be built yet.
- **Architecture:** x86_64 only.

## Licensing

Scripts, configuration and documentation in this repository use the [MIT License](../LICENSE). The Linux kernel and any kernel patches are GPL-2.0-only.
