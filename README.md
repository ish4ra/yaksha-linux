<p align="center">
  <img src="./branding/banners/yaksha-banner-v4.svg" alt="Yaksha Linux: forged from the Linux kernel, crafted in Sri Lanka" width="100%">
</p>

<p align="center">
  <a href="https://github.com/ish4ra/yaksha-linux/releases"><img src="https://img.shields.io/badge/Pre--release-0.1.0%20(Agni)-E11D48?style=for-the-badge&labelColor=111118" alt="Pre-release: 0.1.0 (Agni)"></a>
  <br>
  <img src="https://img.shields.io/badge/Kernel-6.18.71%20LTS-E11D48?style=for-the-badge&labelColor=111118&logo=linux&logoColor=F5C451" alt="Kernel: 6.18.71 LTS">
  <img src="https://img.shields.io/badge/Code-Pure%20C%20%2B%20Shell-D4AF37?style=for-the-badge&labelColor=111118" alt="Code: Pure C + Shell">
  <img src="https://img.shields.io/badge/Desktop-XFCE4%20%2B%20i3wm-E11D48?style=for-the-badge&labelColor=111118" alt="Desktop: XFCE4 + i3wm">
  <br>
  <img src="https://img.shields.io/badge/Boot-Hybrid%20BIOS%20%2B%20UEFI-D4AF37?style=for-the-badge&labelColor=111118" alt="Boot: Hybrid BIOS + UEFI">
  <img src="https://img.shields.io/badge/Arch-x86__64-E11D48?style=for-the-badge&labelColor=111118" alt="Arch: x86_64">
  <img src="https://img.shields.io/badge/Origin-Sri%20Lanka-D4AF37?style=for-the-badge&labelColor=111118" alt="Origin: Sri Lanka">
</p>

<p align="center">
  <a href="#the-three-pillars">Pillars</a> ·
  <a href="#yaksha-editions">Editions</a> ·
  <a href="#design--blade-identity">Design</a> ·
  <a href="#terminal-showcase">Terminal</a> ·
  <a href="#system-architecture">Architecture</a> ·
  <a href="#build-and-live-usb-quickstart">Quickstart</a> ·
  <a href="#development-roadmap">Roadmap</a>
</p>

---

**Yaksha Linux is a fast, dark, Live-USB operating system for people who want to own their machine.** It pairs a custom `-yaksha` build of the Linux 6.18 LTS kernel with a minimal Debian base and system tools written in pure C. It boots into your choice of a calm XFCE4 desktop or a ready-made i3 tiling session.

In Sri Lankan tradition, the *Yaksha* is a fierce and powerful spirit, carved into masks with staring eyes, tusks and towering crowns. This system borrows that character: powerful, watchful, and stripped to what matters.

### The vision

- **Small enough to understand.** Every package earns its place.
- **Ready on first boot.** Networking, audio, a browser and a full developer toolkit, without a setup marathon.
- **Yours to rebuild.** The whole system comes from readable scripts, from kernel configuration to bootable image.

### [⬇ Download Yaksha Linux 0.1.0 (Agni)](https://github.com/ish4ra/yaksha-linux/releases)

Live ISO for 64-bit PCs, 776 MiB. Then [flash it to a USB drive](#2-flash-it-to-a-usb-drive) and boot.

> [!NOTE]
> This is the first public pre-release, made for testing. It passed all four automated boot tests in a virtual machine, on BIOS and UEFI. See the [roadmap](#development-roadmap) for what comes next.

---

## The Three Pillars

| | Pillar | What it delivers |
|:---:|---|---|
| **A** | **The Blade desktop** | Minimal XFCE4 in near-black, with the custom `Yaksha-Obsidian` theme and the `Yaksha-Icons` line icons. A search launcher, quick settings and a power screen, all from the keyboard. Firefox ESR, Thunar, PipeWire audio, and NetworkManager for Wi-Fi and Ethernet. |
| **B** | **Native tools for power users** | [`yaksha-fetch`](./src/yaksha-fetch/main.c) and [`yaksha-ctl`](./src/yaksha-ctl/main.c), written in pure C with no dependencies. A second session with i3wm, Rofi and Alacritty. Neovim, tmux, git, curl, python3, `gcc`, `make`, network diagnostics and `btop`. |
| **C** | **Ultra-lightweight and fast** | Minimal `debootstrap` base, no bloatware, zRAM on by default, a `zstd`-compressed SquashFS root, and one ISO that boots on both BIOS and UEFI. |

### Two sessions, one login

| | XFCE4 | i3wm |
|---|---|---|
| **Best for** | Everyday desktop use | Keyboard-driven development |
| **Windows** | Floating | Tiling |
| **Shared** | Launcher, quick settings, power screen, terminal, icons, wallpaper | The same |

---

## Yaksha Editions

One family, six editions. Each pairs its own colors with the Linux base that suits its purpose. **Agni** is the flagship, and the one that this repository builds today.

| Edition&nbsp;&&nbsp;Signature&nbsp;Color | Base | Best for | Status |
|---|---|---|:---:|
| [**Agni**](./docs/EDITIONS.md#agni)<br>![Crimson and Gold](https://img.shields.io/badge/Crimson-Gold-D4AF37?style=flat-square&labelColor=E11D48) | **Debian 13 Stable** | **Everyday work that has to be reliable.** A calm XFCE4 desktop or i3wm tiling, on a long-term support kernel. | **Active&nbsp;—&nbsp;v0.1.0** |
| [**Asura**](./docs/EDITIONS.md#asura)<br>![Pitch Black and Ash Silver](https://img.shields.io/badge/Pitch%20Black-Ash%20Silver-B2B6BC?style=flat-square&labelColor=000000) | **Kali Rolling** | **Security professionals and researchers.** Auditing, network diagnostics and digital forensics on a light desktop. | Planned |
| [**Gara**](./docs/EDITIONS.md#gara)<br>![Obsidian and Ice White](https://img.shields.io/badge/Obsidian-Ice%20White-E8F1F8?style=flat-square&labelColor=09090D) | **Hardened Minimal Debian** | **People who need privacy.** Runs only in RAM, sends traffic through Tor and is designed to leave no trace. | Planned |
| [**Naga**](./docs/EDITIONS.md#naga)<br>![Toxic Green and Venom Black](https://img.shields.io/badge/Toxic%20Green-Venom%20Black-0A0F0A?style=flat-square&labelColor=3F8F12) | **Ubuntu&nbsp;26.04&nbsp;LTS**<br>Zero-Snap + Distrobox | **Developers and AI builders.** Containers, Neovim and local AI with CUDA, ready to code from the first boot. | Planned |
| [**Ravana**](./docs/EDITIONS.md#ravana)<br>![Electric Blue and Lightning Cyan](https://img.shields.io/badge/Electric%20Blue-Lightning%20Cyan-67E8F9?style=flat-square&labelColor=1793D1) | **Arch Linux** | **Gamers and power users.** The newest kernel and packages, tuned for speed, with `pacman` and the AUR. | Planned |
| [**Kuweni**](./docs/EDITIONS.md#kuweni)<br>![Phantom Purple and Deep Void](https://img.shields.io/badge/Phantom%20Purple-Deep%20Void-120A1F?style=flat-square&labelColor=5B21B6) | **Void Linux**<br>`glibc` + `runit` | **Minimalists and old PCs that deserve a second life.** A featherweight desktop without systemd that still runs everyday apps. | Planned |

Kernels, tools and technical details are in [**Yaksha Linux Editions**](./docs/EDITIONS.md).

---

## Design & Blade Identity

**One blade of light on obsidian.** The same picture carries you from the first second to the desktop: boot menu, login screen, then XFCE4 or i3. Panels are near-black, icons are thin silver lines, and crimson marks only what is active.

<table align="center">
  <tr>
    <td align="center" width="50%"><img src="./branding/screenshots/boot-menu.jpg" alt="Boot menu with the white Yaksha mask above three start options"><br><b>1. Boot menu</b><br>GRUB, on BIOS and UEFI</td>
    <td align="center" width="50%"><img src="./branding/screenshots/login.jpg" alt="Login screen with the white Yaksha mask beside the password field"><br><b>2. Login</b><br>LightDM, with both sessions</td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="./branding/screenshots/quick-settings.jpg" alt="XFCE4 desktop with the quick settings panel open"><br><b>3. Desktop</b><br>Quick settings, <code>Super+Q</code></td>
    <td align="center" width="50%"><img src="./branding/screenshots/power.jpg" alt="Power screen with lock, log out, suspend, restart and shut down"><br><b>4. Power</b><br>Lock to shut down, <code>Super+Shift+E</code></td>
  </tr>
</table>

<p align="center"><sub>Development previews, rendered with the real programs and themes.</sub></p>

| Part | What makes it Yaksha |
|---|---|
| [`Yaksha-Icons`](./branding/icons/Yaksha-Icons) | 386 custom SVG icons on a 16-pixel grid. Silver lines at every size, with crimson only for a warning state such as a muted speaker. |
| [`Yaksha-Obsidian`](./configs/themes/Yaksha-Obsidian) | The GTK theme of both sessions and the login screen, with matching window borders and notifications. |
| [Launcher and panels](./configs/rofi) | Search, windows, quick settings, power and shortcuts. One Rofi design, shared by XFCE4 and i3. |
| [Blade wallpaper](./branding/wallpapers/yaksha-blade.jpg) | One edge of light in 4K, from the boot menu to the desktop. |

### The marks

<table align="center">
  <tr>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v1-mask.svg" width="120" alt="Yaksha mask emblem"><br><b>Mask</b><br>Primary mark</td>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v2-monogram.svg" width="120" alt="Yaksha Y monogram"><br><b>Monogram</b><br>Icons and menus</td>
    <td align="center" width="25%"><img src="./branding/logos/yaksha-logo-v3-crest.svg" width="120" alt="Yaksha crest"><br><b>Crest</b><br>Avatars and badges</td>
  </tr>
</table>

### Obsidian, crimson and gold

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

## Terminal Showcase

Two native tools, written in C11 with no dependencies. They read `/proc`, `/sys` and `os-release` directly and never start another program.

**`yaksha-fetch`** greets you in every new terminal. The values are from a real cloud boot of the ISO:

```text
~ › yaksha-fetch

    ,              /\              .
   d#.            /##\            ,#b
  .###b.     .#. \####/ ,#,     ,d###,
  `######b,  ###. \##/ ,###  .d######'
   `########b.`##  \/  ##',d########'    yaksha@yaksha
    `Y##########b,    .d##########P'     -------------
  .   `"Y#########b.,d#########P"'   ,   OS      Yaksha Linux 0.1.0 (Agni)
  `#b,    `""Y#####||#####P""'    .d#'   Kernel  6.18.71-yaksha x86_64
   `###, ####b,.`Y#||#P',.d#### .###'    Uptime  7 secs
    Y###, Y#  ###b,  .d###  #P .###P     CPU     Intel Xeon 6973P-C (2C/2T)
    `####b, `Y###P'.,`Y###P' .d####'     Memory  298.4 MiB / 3.8 GiB (8%)
     #######b,    d##b    .d#######      Shell   bash
     `#####P"  .d######b,  "Y#####'      DE/WM   Console
       `YP' ,d  `"Y##P"'  b. `YP'
         ' d#P            Y#b `
         b.`#b            d#',d
         `#b,"' .d####b, `".d#'
           `"Y############P"'
               `"Y####P"'
```

**`yaksha-ctl`** answers what the machine is doing. It only reads, so it needs no root. The values here are examples:

```text
~ › yaksha-ctl status

Yaksha Linux 0.1.0 (Agni)
  Kernel      6.18.71-yaksha x86_64
  Mode        Live. Changes are lost at shutdown
  Uptime      47 mins
  Memory      1.7 GiB used of 15.5 GiB (11%)
  Swap        256.0 MiB used of 7.8 GiB (3%)
  zRAM        zstd, 7.8 GiB device
              256.0 MiB stored in 76.8 MiB of RAM, compressed 3.5:1
  Governor    schedutil (intel_cpufreq driver)
```

| Command | Shows |
|---|---|
| `yaksha-fetch` | The mask and a system summary. `--no-logo` leaves out the mask |
| `yaksha-ctl status` | Release, kernel, live mode, memory, zRAM and CPU governor |
| `yaksha-ctl hw` | Processor, memory, disks and network interfaces |
| `yaksha-ctl version` | Release, codename, build and Debian base |

Both use the Yaksha colors in the terminal, and plain text in a pipe or when `NO_COLOR` is set. On any Linux machine with a C compiler, `make` builds them in `build/bin/`.

---

## System Architecture

```text
 ┌──────────────────────────────────────────────────────────────────┐
 │  1. KERNEL                                                       │
 │     Linux 6.18.71 LTS  ·  custom -yaksha build  ·  x86_64        │
 └────────────────────────────────┬─────────────────────────────────┘
                                  ▼
 ┌──────────────────────────────────────────────────────────────────┐
 │  2. MINIMAL ROOTFS                                               │
 │     Debian base (debootstrap)  ·  systemd  ·  zRAM               │
 │     NetworkManager  ·  PipeWire  ·  developer toolkit            │
 │     Native C tools: yaksha-fetch  ·  yaksha-ctl                  │
 └────────────────────────────────┬─────────────────────────────────┘
                                  ▼
 ┌──────────────────────────────────────────────────────────────────┐
 │  3. BLADE DESKTOP                                                │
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
| Kernel | Linux 6.18.71 LTS, built from the stable kernel tree |
| Userland | Minimal Debian 13, bootstrapped with `debootstrap` |
| Native tools | C11, compiled inside the image |
| Memory | zRAM compressed swap |
| Display and login | LightDM with XFCE4 and i3wm sessions |
| Audio and network | PipeWire, NetworkManager |
| Image | `zstd` SquashFS in a hybrid BIOS + UEFI ISO |

The [architecture document](./docs/ARCHITECTURE.md) describes the full pipeline.

---

## Build and Live-USB Quickstart

### 1. Get the ISO

**[Download Yaksha Linux 0.1.0 (Agni)](https://github.com/ish4ra/yaksha-linux/releases)**: open **Assets** and take `yaksha-linux-x86_64.iso` and `SHA256SUMS`. On Linux, check the download in the folder with both files:

```bash
sha256sum --check SHA256SUMS
```

Continue with [step 2](#2-flash-it-to-a-usb-drive), or build the ISO yourself:

<details>
<summary><b>Build it from source</b>, on GitHub Actions or on a Linux host</summary>

<br>

**In the cloud, with GitHub Actions.** This works from any computer. In your fork, open the **Actions** tab and run two workflows, one after the other:

| | Workflow | Result |
|:---:|---|---|
| 1 | [**Build kernel**](./.github/workflows/build-kernel.yml) | Artifact `yaksha-kernel-x86_64`. It is kept for 90 days, so you rarely need to repeat this step |
| 2 | [**Build ISO**](./.github/workflows/build-iso.yml) | Artifact `yaksha-linux-iso-x86_64`, once the ISO has passed its boot tests in a virtual machine |

Unpack the downloaded ZIP file to get the ISO and its checksum.

**On an `x86_64` Debian or Ubuntu host.** Run the scripts in order. Step 2 needs `sudo`.

| Step | Script | Purpose |
|:---:|---|---|
| 0 | [`00-setup-host.sh`](./scripts/00-setup-host.sh) | Install build dependencies and check the host |
| 1 | [`01-build-kernel.sh`](./scripts/01-build-kernel.sh) | Fetch, configure and compile the `-yaksha` kernel |
| 2 | [`02-build-rootfs.sh`](./scripts/02-build-rootfs.sh) | Bootstrap Debian, install and theme both desktops, then compress the result |
| 3 | [`03-build-iso.sh`](./scripts/03-build-iso.sh) | Assemble the hybrid ISO in `build/` |
| 4 | [`04-test-iso.sh`](./scripts/04-test-iso.sh) | Optional: boot the ISO in a virtual machine and check the system |

</details>

### 2. Flash it to a USB drive

> [!WARNING]
> Flashing erases everything on the USB drive. Check that you have selected the right one.

| Tool | Runs on | How |
|---|---|---|
| [Ventoy](https://www.ventoy.net) | Windows, Linux | Install Ventoy to the drive once, then copy the ISO onto it |
| [Rufus](https://rufus.ie) | Windows | Select the ISO and the drive, press Start, and choose **DD Image** when it asks |
| [balenaEtcher](https://etcher.balena.io) | Windows, macOS, Linux | Select the ISO, select the drive, flash |

### 3. Boot

1. **Turn Secure Boot off** in the firmware settings, because the kernel is not signed.
2. Restart, open your firmware's boot menu and choose the USB drive.
3. Pick **XFCE4** or **i3wm** in the session menu at the top right of the login screen.
4. Log in as `yaksha` with the password `yaksha`.

This is a live system: files you save in it are lost at shutdown.

| Shortcut | Opens |
|---|---|
| `Super+Enter` | Terminal |
| `Super+D` | Launcher |
| `Super+Q` | Quick settings |
| `Super+Shift+E` | Power screen |
| `Super+/` | List of all shortcuts |

---

## Repository Structure

```text
yaksha-linux/
├── .github/workflows/
│   ├── build-kernel.yml                  # cloud kernel build
│   └── build-iso.yml                     # cloud ISO build and boot test
├── branding/
│   ├── archive/                          # earlier looks, not in the ISO
│   ├── ascii/                            # the yaksha-fetch mask
│   ├── banners/                          # animated README banner
│   ├── icons/
│   │   └── Yaksha-Icons/                 # SVG icon theme of both desktops
│   ├── logos/                            # mask, monogram, crest, mono white
│   ├── screenshots/                      # boot menu, login, desktop
│   ├── wallpapers/                       # Blade and two alternatives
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
│   ├── archive/                          # earlier README and banners
│   ├── ARCHITECTURE.md                   # how the system is built and boots
│   ├── EDITIONS.md                       # the six editions and their status
│   ├── FUTURE_IDEAS.md                   # backlog for later releases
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
├── LICENSE
├── Makefile                              # builds the native tools
└── README.md
```

---

## Development Roadmap

| Phase | Scope | Status |
|---|---|:---:|
| **0. Brand identity** | Logos, banner, wallpapers, terminal art, design system | ✅ Done |
| **1. Kernel** | Build host setup and the custom `6.18.71-yaksha` kernel, built in the cloud | ✅ Done |
| **2. Native system** | Minimal Debian base, zRAM, networking, audio, developer toolkit, `yaksha-fetch` and `yaksha-ctl` in C | ✅ Done |
| **3. Blade desktop and ISO** | LightDM, XFCE4 and i3wm in the Blade look, `Yaksha-Icons`, hybrid BIOS + UEFI Live-USB image, built in the cloud and through all four boot tests | ✅ Done |
| **4. First public release** | [`0.1.0 (Agni)`](https://github.com/ish4ra/yaksha-linux/releases), published as a pre-release | ✅ Done |
| **5. Agni improvements** | Boot splash, disk installer, Live-USB persistence and Bluetooth. See [Future Ideas](./docs/FUTURE_IDEAS.md) | Planned |
| **6. Editions** | Asura, Gara, Naga, Ravana and Kuweni, each with its own theme. See [Editions](./docs/EDITIONS.md) | Planned |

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
