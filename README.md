<p align="center">
  <img src="./branding/banners/yaksha-github-banner.svg" alt="Yaksha Linux: forged from the Linux kernel, crafted in Sri Lanka" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Kernel-Linux%206.18%20LTS-E11D48?style=for-the-badge&labelColor=111118&logo=linux&logoColor=F5C451" alt="Kernel: Linux 6.18 LTS">
  <img src="https://img.shields.io/badge/Arch-x86__64-D4AF37?style=for-the-badge&labelColor=111118" alt="Arch: x86_64">
  <img src="https://img.shields.io/badge/Boot-Hybrid%20BIOS%20%2B%20UEFI-E11D48?style=for-the-badge&labelColor=111118" alt="Boot: Hybrid BIOS + UEFI">
  <br>
  <img src="https://img.shields.io/badge/Desktop-XFCE4%20%2B%20i3wm-D4AF37?style=for-the-badge&labelColor=111118" alt="Desktop: XFCE4 + i3wm">
  <img src="https://img.shields.io/badge/Origin-Sri%20Lanka-E11D48?style=for-the-badge&labelColor=111118" alt="Origin: Sri Lanka">
  <img src="https://img.shields.io/badge/Status-Active%20Development-D4AF37?style=for-the-badge&labelColor=111118" alt="Status: Active Development">
</p>

<p align="center">
  <a href="#the-three-pillars">Pillars</a> ·
  <a href="#visual-identity">Identity</a> ·
  <a href="#system-architecture">Architecture</a> ·
  <a href="#build-and-live-usb-quickstart">Quickstart</a> ·
  <a href="#development-roadmap">Roadmap</a>
</p>

---

**Yaksha Linux is a fast, dark, Live-USB operating system for people who want to own their machine.** It pairs a custom `-yaksha` build of the mainline Linux 6.18 LTS kernel with a minimal Debian base, and boots into your choice of a clean XFCE4 desktop or a ready-made i3 tiling session.

In Sri Lankan tradition, the *Yaksha* is a fierce and powerful spirit, carved into masks with staring eyes, tusks and towering crowns. This system borrows that character: powerful, watchful, and stripped to what matters.

### The vision

- **Small enough to understand.** Every package earns its place.
- **Ready on first boot.** Networking, audio, a browser and a full developer toolkit, without a setup marathon.
- **Yours to rebuild.** The whole system comes from readable scripts, from kernel configuration to bootable image.

> [!NOTE]
> Yaksha Linux is in early development. The kernel, the root filesystem, both desktops and the live ISO can be built with the scripts in this repository. There is no public release yet. See the [roadmap](#development-roadmap).

---

## The Three Pillars

| | Pillar | What it delivers |
|:---:|---|---|
| **A** | **Sleek dark daily desktop** | Minimal XFCE4 in near-black with thin line icons, a search launcher and quick settings. Firefox ESR, Thunar, PipeWire audio, and NetworkManager for Wi-Fi and Ethernet. |
| **B** | **Power user and developer ready** | A second login session with preconfigured i3wm, Rofi and Alacritty. Neovim, tmux, git, curl, python3, a C toolchain (`gcc` and `make`), network diagnostics, `btop` and `yaksha-fetch`. |
| **C** | **Ultra-lightweight and fast** | Minimal `debootstrap` base, no bloatware, zRAM on by default, a `zstd`-compressed SquashFS root, and one ISO that boots on both BIOS and UEFI. |

### Two sessions, one login

| | XFCE4 | i3wm |
|---|---|---|
| **Best for** | Everyday desktop use | Keyboard-driven development |
| **Windows** | Floating | Tiling |
| **Launcher** | Search launcher (Rofi) | Search launcher (Rofi) |
| **Terminal** | Alacritty | Alacritty |
| **Wallpaper** | [Blade](./branding/wallpapers/yaksha-blade.jpg) | [Blade](./branding/wallpapers/yaksha-blade.jpg) |

---

## Visual Identity

The design language is called **Obsidian Forge**: near-black surfaces, ember-red action, temple-gold detail, and geometry cut from the symmetry of Sri Lankan masks.

<table align="center">
  <tr>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v1-mask.svg" width="120" alt="Yaksha mask emblem"><br><b>Mask</b><br>Primary mark</td>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v2-monogram.svg" width="120" alt="Yaksha Y monogram"><br><b>Monogram</b><br>Icons and menus</td>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v3-crest.svg" width="120" alt="Yaksha crest"><br><b>Crest</b><br>Avatars and badges</td>
  </tr>
</table>

### Color palette

| Swatch | Name | Hex | Role |
|:---:|---|---|---|
| ![09090D](https://img.shields.io/badge/%2309090D-09090D?style=for-the-badge) | Obsidian | `#09090D` | Main background |
| ![111118](https://img.shields.io/badge/%23111118-111118?style=for-the-badge) | Obsidian Panel | `#111118` | Panels and windows |
| ![1A1A24](https://img.shields.io/badge/%231A1A24-1A1A24?style=for-the-badge) | Obsidian Raised | `#1A1A24` | Inputs and raised surfaces |
| ![E11D48](https://img.shields.io/badge/%23E11D48-E11D48?style=for-the-badge) | Blood Crimson | `#E11D48` | Primary accent |
| ![FF2A54](https://img.shields.io/badge/%23FF2A54-FF2A54?style=for-the-badge) | Ember Red | `#FF2A54` | Highlights and crimson text |
| ![D4AF37](https://img.shields.io/badge/%23D4AF37-D4AF37?style=for-the-badge) | Temple Gold | `#D4AF37` | Secondary accent |
| ![F5C451](https://img.shields.io/badge/%23F5C451-F5C451?style=for-the-badge) | Bright Gold | `#F5C451` | Key values and gold text |
| ![F1F5F9](https://img.shields.io/badge/%23F1F5F9-F1F5F9?style=for-the-badge) | Silver | `#F1F5F9` | Primary text |
| ![94A3B8](https://img.shields.io/badge/%2394A3B8-94A3B8?style=for-the-badge) | Slate | `#94A3B8` | Secondary text |

The full specification, including the 16-color terminal palette, is in the [Design System](./branding/DESIGN_SYSTEM.md).

---

## System Architecture

```text
 ┌──────────────────────────────────────────────────────────────────┐
 │  1. KERNEL                                                       │
 │     Mainline Linux 6.18 LTS  ·  custom -yaksha build  ·  x86_64  │
 └────────────────────────────────┬─────────────────────────────────┘
                                  ▼
 ┌──────────────────────────────────────────────────────────────────┐
 │  2. MINIMAL ROOTFS                                               │
 │     Debian base (debootstrap)  ·  systemd  ·  zRAM               │
 │     NetworkManager  ·  PipeWire  ·  developer toolkit            │
 └────────────────────────────────┬─────────────────────────────────┘
                                  ▼
 ┌──────────────────────────────────────────────────────────────────┐
 │  3. DUAL-SESSION DESKTOP                                         │
 │                       LightDM login screen                       │
 │              ┌──────────────┴──────────────┐                     │
 │     ┌────────┴─────────┐          ┌────────┴─────────┐           │
 │     │  XFCE4           │          │  i3wm            │           │
 │     │  Daily desktop   │          │  Tiling + Rofi   │           │
 │     └──────────────────┘          └──────────────────┘           │
 └────────────────────────────────┬─────────────────────────────────┘
                                  ▼
 ┌──────────────────────────────────────────────────────────────────┐
 │  4. HYBRID LIVE ISO                                              │
 │     SquashFS (zstd)  ·  GRUB  ·  BIOS + UEFI  ·  Live USB        │
 └──────────────────────────────────────────────────────────────────┘
```

| Layer | Technology |
|---|---|
| Kernel | Linux 6.18 LTS, built from the stable kernel tree |
| Userland | Minimal Debian, bootstrapped with `debootstrap` |
| Memory | zRAM compressed swap |
| Display and login | LightDM with XFCE4 and i3wm sessions |
| Audio and network | PipeWire, NetworkManager |
| Image | `zstd` SquashFS in a hybrid BIOS + UEFI ISO |

---

## Repository Structure

```text
yaksha-linux/
├── .github/workflows/
│   ├── build-kernel.yml                  # cloud kernel build
│   └── build-iso.yml                     # cloud ISO build and boot test
├── branding/
│   ├── archive/                          # earlier looks, not in the ISO
│   ├── ascii/
│   │   └── yaksha-ascii.txt              # yaksha-fetch logo
│   ├── banners/
│   │   └── yaksha-github-banner.svg
│   ├── icons/
│   │   └── Yaksha-Icons/                 # SVG icon theme of both desktops
│   ├── logos/
│   │   ├── yaksha-logo-v1-mask.svg       # primary mark
│   │   ├── yaksha-logo-v2-monogram.svg
│   │   ├── yaksha-logo-v3-crest.svg
│   │   └── yaksha-logo-mono-white.svg    # boot menu and login screen
│   ├── wallpapers/
│   │   ├── yaksha-blade.jpg              # default in both sessions
│   │   ├── yaksha-obsidian-emblem.svg
│   │   └── yaksha-dev-minimal.svg
│   └── DESIGN_SYSTEM.md
├── configs/
│   ├── alacritty/  rofi/                 # terminal and launcher
│   ├── i3/  picom/                       # i3wm session
│   ├── xfce4/                            # XFCE4 session
│   ├── gtk-3.0/  themes/                 # Yaksha-Obsidian theme
│   ├── lightdm/                          # login screen
│   ├── grub/                             # boot menu
│   └── system/                           # os-release, package sources, zRAM, yaksha-menu
├── docs/
│   ├── ARCHITECTURE.md                   # how the system is built and boots
│   └── NAME_ARCHIVE.md
├── kernel/
│   └── yaksha.config                     # kernel configuration fragment
├── scripts/
│   ├── 00-setup-host.sh
│   ├── 01-build-kernel.sh
│   ├── 02-build-rootfs.sh
│   ├── 03-build-iso.sh
│   └── 04-test-iso.sh
├── src/
│   ├── common/                           # shared code of both tools
│   ├── yaksha-ctl/                       # system status and hardware
│   └── yaksha-fetch/                     # system summary with the mask
├── .gitignore
├── LICENSE
├── Makefile                              # builds the native tools
└── README.md
```

The [architecture document](./docs/ARCHITECTURE.md) describes the full pipeline.

---

## Build and Live-USB Quickstart

> [!IMPORTANT]
> There is no public release to download yet. Build the ISO yourself, on GitHub Actions or on a Linux host.

### 1. Build the ISO

**On GitHub Actions.** This works from any computer. Open the **Actions** tab and run two workflows, one after the other:

1. **Build kernel** produces the artifact `yaksha-kernel-x86_64`. It is kept for 90 days, so you rarely need to repeat this step.
2. **Build ISO** takes the latest kernel, builds the system, tests it in a virtual machine and produces the artifact `yaksha-linux-iso-x86_64`. Unpack the downloaded ZIP file to get the ISO and its checksum.

**On an `x86_64` Debian or Ubuntu host.** Run the scripts in order. Step 2 needs `sudo`.

| Step | Script | Purpose |
|:---:|---|---|
| 0 | [`00-setup-host.sh`](./scripts/00-setup-host.sh) | Install build dependencies and check the host |
| 1 | [`01-build-kernel.sh`](./scripts/01-build-kernel.sh) | Fetch, configure and compile the `-yaksha` kernel |
| 2 | [`02-build-rootfs.sh`](./scripts/02-build-rootfs.sh) | Bootstrap Debian, install and theme both desktops, then compress the result |
| 3 | [`03-build-iso.sh`](./scripts/03-build-iso.sh) | Assemble the hybrid ISO in `build/` |
| 4 | [`04-test-iso.sh`](./scripts/04-test-iso.sh) | Optional: boot the ISO in a virtual machine and check the system |

### 2. Flash it to a USB drive

> [!WARNING]
> Flashing erases everything on the USB drive. Check that you have selected the right one.

| Tool | Runs on | How |
|---|---|---|
| [Ventoy](https://www.ventoy.net) | Windows, Linux | Install Ventoy to the drive once, then copy the ISO onto it |
| [Rufus](https://rufus.ie) | Windows | Select the ISO and the drive, press Start, and choose **DD Image** when it asks |
| [balenaEtcher](https://etcher.balena.io) | Windows, macOS, Linux | Select the ISO, select the drive, flash |

### 3. Boot

Turn Secure Boot off in the firmware settings, because the kernel is not signed. Restart, open your firmware's boot menu, choose the USB drive, and pick **XFCE4** or **i3wm** in the session menu at the top right of the login screen.

Log in as `yaksha` with the password `yaksha`. This is a live system: files you save in it are lost at shutdown.

In both sessions, `Super+Enter` opens a terminal and `Super+D` the launcher. `Super+Q` opens quick settings, `Super+Shift+E` the power screen, and `Super+/` a list of all shortcuts.

---

## Development Roadmap

- [x] **Phase 0: Identity.** Logos, banner, wallpapers, terminal art, design system
- [x] **Phase 1: Kernel.** Build host setup and the custom Linux 6.18 LTS `-yaksha` kernel
- [x] **Phase 2: Root filesystem.** Minimal Debian base, zRAM, networking, audio, developer toolkit, native `yaksha-fetch` and `yaksha-ctl`
- [x] **Phase 3: Desktop.** LightDM, themed XFCE4 and i3wm sessions, Rofi, Alacritty
- [ ] **Phase 4: Live ISO.** SquashFS image and hybrid BIOS + UEFI ISO (done), boot splash, first public release

---

## License

Original Yaksha Linux scripts, configuration and documentation are released under the [**MIT License**](./LICENSE). The Linux kernel is licensed under **GPLv2**, and any kernel patches here follow it. Bundled packages keep their own licenses.

Linux® is the registered trademark of Linus Torvalds in the U.S. and other countries. Debian is a registered trademark owned by Software in the Public Interest, Inc. Yaksha Linux is an independent project and is not affiliated with or endorsed by either.

---

<p align="center">
  <img src="./branding/logos/yaksha-logo-v2-monogram.svg" width="44" alt=""><br>
  <b>Yaksha Linux</b><br>
  Crafted with pride in Sri Lanka by <a href="https://github.com/ish4ra"><b>ish4ra</b></a>
</p>
