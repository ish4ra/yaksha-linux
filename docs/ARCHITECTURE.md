# Yaksha Linux Architecture

This document describes how Yaksha Linux is built and how it boots. The [README](../README.md) covers what the system is for, and the [Design System](../branding/DESIGN_SYSTEM.md) covers how it looks.

**Status:** The whole pipeline is implemented, from the kernel to the live ISO. The ISO builds in the cloud, passes all four boot tests, and is published as the pre-release [Yaksha Linux 0.1.0 (Agni)](https://github.com/ish4ra/yaksha-linux/releases). The boot splash is still open.

## Contents

- [Principles](#principles)
- [Pipeline](#pipeline)
- [Stage 0: Host setup](#stage-0-host-setup)
- [Stage 1: Kernel](#stage-1-kernel)
- [Stage 2: Root filesystem and desktop](#stage-2-root-filesystem-and-desktop)
- [Stage 3: Live ISO](#stage-3-live-iso)
- [Stage 4: Boot test](#stage-4-boot-test)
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
 kernel/yaksha.config          Debian archive        branding/, configs/, src/
          │                          │                          │
          ▼                          ▼                          ▼
 ┌──────────────────┐      ┌───────────────────────────────────────────┐
 │ 01-build-kernel  │ ───► │ 02-build-rootfs                           │
 │                  │      │ debootstrap → packages → kernel → tools   │
 └──────────────────┘      │ → branding → desktops → SquashFS          │
    build/kernel/          └─────────────────────┬─────────────────────┘
                                                 │ build/rootfs/
                                                 │ build/iso-staging/
                                                 ▼
                           ┌───────────────────────────────────────────┐
                           │ 03-build-iso                              │
                           │ kernel + initramfs → GRUB → hybrid ISO    │
                           └─────────────────────┬─────────────────────┘
                                                 │ build/yaksha-linux-x86_64.iso
                                                 ▼
                           ┌───────────────────────────────────────────┐
                           │ 04-test-iso                               │
                           │ BIOS and UEFI, USB and DVD, both desktops │
                           └───────────────────────────────────────────┘
```

| Step | Script | Roadmap phase | Output |
|:---:|---|---|---|
| 0 | [`00-setup-host.sh`](../scripts/00-setup-host.sh) | 1 | Installed build tools |
| 1 | [`01-build-kernel.sh`](../scripts/01-build-kernel.sh) | 1 | `build/kernel/` |
| 2 | [`02-build-rootfs.sh`](../scripts/02-build-rootfs.sh) | 2 and 3 | `build/rootfs/`, `build/iso-staging/live/` |
| 3 | [`03-build-iso.sh`](../scripts/03-build-iso.sh) | 3 | `build/yaksha-linux-x86_64.iso`, `build/SHA256SUMS` |
| 4 | [`04-test-iso.sh`](../scripts/04-test-iso.sh) | 3 | `build/boot-test/` |

`build/` is ignored by Git.

---

## Stage 0: Host setup

`scripts/00-setup-host.sh` prepares an x86_64 Ubuntu or Debian host. It installs the packages that are missing, then checks that the commands used by later stages exist. It covers every stage below, so a runner is prepared once.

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

`scripts/02-build-rootfs.sh` needs root on an x86_64 Linux host. It works in this order:

1. **Bootstrap.** `debootstrap --variant=minbase` creates a minimal Debian 13 (trixie) system, verified with the Debian archive keyring.
2. **Packages.** They are listed in four groups at the top of the script: core, firmware, desktop and developer.
3. **Kernel.** The files from stage 1 are checked against their checksums, then installed.
4. **Tools.** `yaksha-fetch` and `yaksha-ctl` are compiled inside the new system, so they match its C library.
5. **Branding and configuration.** Wallpapers and logos are exported from `branding/`, and the icon theme is installed. The files in `configs/` become the defaults for new users.
6. **Identity and user.** Name, version, locale and the live user.
7. **Initramfs.** Contains live-boot, which finds the live medium and mounts it.
8. **Checks.** The build stops if a service is not enabled, i3 rejects its configuration, a font is missing, an icon link is broken or the initramfs is incomplete.
9. **Compression.** `mksquashfs` with zstd at level 19, after caches, logs and machine-specific files are gone.

Packages are installed without their recommendations, which keeps the system small. Something that Debian only recommends has to be named in the script.

`/proc`, `/sys`, `/dev` and `/dev/pts` of the host are mounted while the script works in the new system. They are private mounts, removed when the script ends for any reason. A new run never deletes an old root filesystem while something is still mounted in it.

### Sessions

LightDM offers exactly two sessions. It reads them from `/usr/share/yaksha/sessions`, because the packages also install Wayland and debug entries.

| Session | Components |
|---|---|
| XFCE4 | Minimal XFCE4 with its own compositor, Thunar, Alacritty, Firefox ESR |
| i3wm | i3, i3status, Rofi, picom, Alacritty |

Both use the GTK theme **Yaksha-Obsidian** in `configs/themes/`. It is a layer of CSS over the dark theme that GTK includes, so it needs no other theme package. `Super+Enter` opens a terminal and `Super+D` the launcher, in either session.

### Look

Panels are near-black, icons are thin silver lines, and crimson marks only what is active. The wallpaper has one blade of light and is the same in the boot menu, on the login screen and on the desktop.

`yaksha-menu` opens everything that is not a window. All of it is Rofi, with the themes in `configs/rofi/`, so both sessions share it:

| Command | Opens | XFCE4 | i3wm |
|---|---|---|---|
| `yaksha-menu apps` | Search for programs | `Super+D` | `Super+D` |
| `yaksha-menu windows` | List of open windows | `Super+W` | `Super+Tab` |
| `yaksha-menu quick` | Quick settings: network, sound, notifications, brightness | `Super+Q` | `Super+Q` |
| `yaksha-menu power` | Lock, log out, suspend, restart, shut down | `Super+Shift+E` | `Super+Shift+E` |
| `yaksha-menu keys` | List of shortcuts | `Super+/` | `Super+/` |

The build draws the window borders and buttons of XFCE4, because `xfwm4` themes consist of images.

### Icon theme

**Yaksha-Icons** in `branding/icons/` is used by both sessions, the login screen and Rofi. Icons are silver lines (`#E2E8F0`). Crimson (`#FF2A54`) appears only for a warning state, such as a muted speaker or an empty battery.

- Every icon is an SVG drawing on a 16-pixel grid with lines of one pixel. The build makes two more copies with thinner lines, for icons from 22 and from 41 pixels, so that big icons stay light. The versions in `symbolic/` take their color from the GTK theme.
- Programs often use different names for the same icon. These names are links to one drawing. The build adds a link for every file type that the system knows.
- Papirus-Dark is only the fallback, for programs that have no icon here.
- Alacritty has its own icon built in, and window managers prefer that one. `yaksha-terminal-icon` starts with both sessions and gives every terminal window the icon of the theme.

### Native tools

| Command | Shows |
|---|---|
| `yaksha-fetch` | The mask and a system summary. Every new terminal starts with it |
| `yaksha-ctl status` | Release, kernel, live mode, memory, zRAM and CPU governor |
| `yaksha-ctl hw` | Processor, memory, disks and network interfaces |
| `yaksha-ctl version` | Release information |

Both are C11 programs without dependencies. They read `/proc`, `/sys` and `os-release` directly and never start another program. `make` builds them in `build/bin/`, `make install DESTDIR=<dir>` installs them, and `make clean` removes only what `make` built.

### Branding conversion

GRUB cannot load SVG files, and large ones are slow to draw on a desktop. The build converts these sources in `branding/` and never stores generated files there. Only the icon theme stays SVG, and the Blade wallpaper is a JPEG already.

| Source | Output | Used by |
|---|---|---|
| `logos/yaksha-logo-mono-white.svg` | PNG, 96 px for the login screen and 128 px on the menu background | LightDM, GRUB |
| `logos/yaksha-logo-v1-mask.svg` | PNG icons from 16 to 256 px | System logo |
| `logos/yaksha-logo-v2-monogram.svg` | PNG icons from 16 to 256 px | Fallback of the menu button |
| `icons/Yaksha-Icons/apps/yaksha-menu.svg` | Stays SVG | XFCE4 menu button |
| `wallpapers/yaksha-blade.jpg` | Copied, and a PNG of 1920 × 1080 for the boot menu | XFCE4, i3wm, LightDM, GRUB |
| `wallpapers/yaksha-obsidian-emblem.svg` | PNG, 3840 × 2160 | Optional wallpaper |
| `wallpapers/yaksha-dev-minimal.svg` | PNG, 3840 × 2160 | Optional wallpaper |
| `ascii/yaksha-ascii.txt` | Compiled into the program | `yaksha-fetch` |

`rsvg-convert` renders the SVG files, and `grub-mkfont` converts Inter for the boot menu.

---

## Stage 3: Live ISO

`scripts/03-build-iso.sh` does not need root.

1. Copy the kernel and the initramfs next to the compressed root filesystem.
2. Make the GRUB theme: background, menu panel, selection, countdown and fonts.
3. Assemble one hybrid ISO with `grub-mkrescue` and `xorriso`, and write its checksum.
4. Read the ISO back. The build stops unless it has a boot image for BIOS and one for UEFI, boot code for BIOS in the first sector, and a partition table for UEFI.

The same file can be written to a USB drive, copied to a Ventoy drive or burned to a DVD.

| Menu entry | Use |
|---|---|
| Yaksha Linux (Live — x86_64) | Normal start |
| Yaksha Linux (Safe Graphics / Debug) | Basic graphics driver and visible boot messages, for a black screen or other trouble |
| Yaksha Linux (Copy to RAM — Ultra Fast) | Copies the system to RAM first. The drive can be removed afterwards. Needs 4 GB of RAM or more |

---

## Stage 4: Boot test

`scripts/04-test-iso.sh` starts the finished ISO in QEMU, through the real boot menu. It then logs in on a serial port and checks:

- the running kernel, the overlay root filesystem and the chosen menu entry
- NetworkManager with a working connection, LightDM and zRAM swap
- both native tools
- the login screen, then an XFCE4 and an i3 session whose programs keep running
- a clean power off

The cloud build runs it four times:

| Firmware | Drive | Menu entry |
|---|---|---|
| BIOS | USB | Live |
| UEFI | USB | Live |
| BIOS | DVD | Copy to RAM |
| UEFI | DVD | Safe graphics |

Serial log and screenshots are kept in `build/boot-test/`, also when a test fails.

The boot menu recognizes the test by the product name of the virtual machine, `yaksha-boot-test`. Only then does it send its output and the kernel messages to the serial port as well.

---

## Boot flow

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

The job frees disk space, runs scripts 0 and 1, verifies the result, and uploads `build/kernel/` as the artifact **`yaksha-kernel-x86_64`**. GitHub keeps it for 90 days. Run the kernel build again once it has expired.

[`build-iso.yml`](../.github/workflows/build-iso.yml) downloads that artifact instead of compiling again, runs scripts 2, 3 and 4, and uploads the ISO with its checksum as **`yaksha-linux-iso-x86_64`**:

```bash
gh workflow run build-iso.yml
```

| Input | Default | Notes |
|---|---|---|
| `kernel_run_id` | Latest successful kernel build on `main` | The number in the address of a kernel run |
| `publish_release` | `false` | Publishes the ISO as the pre-release `v<version>-pre.<run number>`. Its title and version come from `configs/system/os-release` |

The logs and screenshots of the boot tests are in the artifact `yaksha-boot-test`, also when a test fails. The job that publishes a release is separate, and the only one that may write to the repository.

---

## Repository layout

```text
yaksha-linux/
├── .github/workflows/
│   ├── build-kernel.yml       # cloud kernel build
│   └── build-iso.yml          # cloud ISO build and boot test
├── branding/                  # SVG sources, icon theme, Design System, screenshots and archived looks
├── configs/
│   ├── alacritty/, rofi/      # terminal and launcher, in both sessions
│   ├── i3/, picom/            # i3wm session
│   ├── xfce4/                 # XFCE4 session
│   ├── gtk-3.0/, themes/      # Yaksha-Obsidian theme
│   ├── lightdm/               # login screen and its two sessions
│   ├── grub/                  # boot menu and its theme
│   └── system/                # os-release, package sources, zRAM, yaksha-menu, terminal prompt and icon
├── docs/
│   ├── archive/               # earlier README and banners
│   ├── ARCHITECTURE.md
│   ├── EDITIONS.md
│   ├── FUTURE_IDEAS.md
│   └── NAME_ARCHIVE.md
├── kernel/
│   └── yaksha.config          # kernel configuration fragment
├── scripts/
│   ├── 00-setup-host.sh
│   ├── 01-build-kernel.sh
│   ├── 02-build-rootfs.sh
│   ├── 03-build-iso.sh
│   └── 04-test-iso.sh
├── src/
│   ├── common/                # readers for /proc, /sys and os-release
│   ├── yaksha-ctl/
│   └── yaksha-fetch/
├── build/                     # generated, ignored by Git
├── LICENSE
├── Makefile                   # builds the native tools
└── README.md
```

---

## Known limits

- **Secure Boot:** the kernel is not signed, so Secure Boot must be turned off.
- **External modules:** kernel headers are not packaged, so DKMS drivers such as the proprietary NVIDIA driver cannot be built yet.
- **Architecture:** x86_64 only.
- **Persistence:** a live session cannot save its changes, and there is no installer yet.
- **Boot splash:** Plymouth is not installed, so `splash` in the first menu entry has no effect yet. The same goes for `components`, which only matters to live-config.
- **Login screen:** the GTK greeter has the session menu in its top bar and a fixed layout, which differs from the login panel in the Design System.
- **Live user:** `yaksha` has a public password and may use `sudo` without one. No SSH server is installed.

## Licensing

Scripts, configuration and documentation in this repository use the [MIT License](../LICENSE). The Linux kernel and any kernel patches are GPL-2.0-only.
