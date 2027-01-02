# Yaksha Linux Editions

Yaksha Linux is planned as a family of six editions. Each one has its own codename, colors and purpose, and the Linux base that suits that purpose best. The Yaksha identity and a custom `-yaksha` kernel connect them.

**Only Agni exists today**, and you can [download it as a pre-release](https://github.com/ish4ra/yaksha-linux/releases). The other five are plans: there is nothing to download yet, they have no release dates, and their details may change.

| Edition | Purpose | Base | Colors | Status |
|---|---|---|---|:---:|
| [**Agni**](#agni) | Daily workstation | Debian 13 Stable | Crimson Red, Gold, Obsidian | **Active, v0.1.0** |
| [**Asura**](#asura) | Security and auditing | Kali Rolling | Pitch-Black, Ash Silver | Planned |
| [**Gara**](#gara) | Extreme privacy, zero-trace | Hardened minimal Debian 13 | Obsidian, Ice White, Frost Silver | Planned |
| [**Naga**](#naga) | Developers and AI forge | Ubuntu 26.04 LTS, without Snap | Toxic Green, Venom Black | Planned |
| [**Ravana**](#ravana) | High-speed rolling and gaming | Arch Linux | Electric Blue, Lightning Cyan, Midnight | Planned |
| [**Kuweni**](#kuweni) | Featherweight minimalist, old-PC revival | Void Linux | Phantom Purple, Deep Void | Planned |

---

## Agni

**The flagship · Active · v0.1.0** · *Agni* (अग्नि) is Sanskrit for "fire".

A stable system for everyday work, and the edition that this repository builds.

| | |
|---|---|
| **Colors** | Crimson Red `#E11D48`, Gold `#D4AF37`, Obsidian `#09090D` |
| **Base** | Debian 13 (`trixie`) Stable |
| **Kernel** | Linux 6.18 LTS, custom `-yaksha` build |
| **Desktop** | XFCE4 and i3wm, chosen at login |
| **Focus** | Daily workstation, stability |

The [Design System](../branding/DESIGN_SYSTEM.md) has the full palette, and the [architecture document](./ARCHITECTURE.md) describes how the system is built.

## Asura

**Security and auditing · Planned** · The *Asura* (असुर) are the powerful rivals of the gods in Sanskrit legend.

A toolkit for authorized security work and research, built from free and open-source software.

| | |
|---|---|
| **Colors** | Pure Pitch-Black `#000000`, Ash Silver |
| **Base** | Kali Rolling (`kali-rolling`) |
| **Kernel** | Hardened `-yaksha` build |
| **Desktop** | The light Yaksha Blade interface instead of a heavier default desktop |
| **Focus** | Security auditing, network diagnostics, digital forensics, security research |

## Gara

**Extreme privacy and zero-trace · Planned** · *Gara* is named after Gara Yaka, the guardian Yaksha of Sri Lankan tradition.

A live system designed to leave nothing behind.

| | |
|---|---|
| **Colors** | Obsidian, Ice White, Frost Silver |
| **Base** | Hardened minimal Debian 13, with an architecture modeled on Tails and Kicksecure |
| **Kernel** | Hardened `-yaksha` build |
| **Memory** | Amnesia mode: the session runs only in RAM, which is wiped at shutdown |
| **Network** | Tor routing enforced by the firewall, randomized MAC addresses |
| **Hardening** | AppArmor profiles, as few SUID programs as possible |
| **Records** | Zero logs, zero telemetry |

These are design goals. **Do not rely on the current Agni release for anonymity:** it does not route traffic through Tor.

## Naga

**Developers and AI forge · Planned** · *Naga* is named after Naga Raksha, the cobra of Sri Lankan masks.

A workstation that is ready to write, build and run code from the first boot.

| | |
|---|---|
| **Colors** | Toxic Green `#3F8F12`, Venom Black `#0A0F0A` |
| **Base** | Ubuntu 26.04 LTS, without Snap |
| **Kernel** | `-yaksha` build |
| **Containers** | Distrobox, ready for Fedora and Arch development containers |
| **Tools** | Neovim as an IDE, local AI and CUDA tooling |
| **Focus** | Software engineering, containers, local AI |

## Ravana

**High-speed rolling and gaming · Planned** · *Ravana* (රාවණ) is the legendary king of Lanka from the Yaksha clan, renowned for his power and mastery.

The newest software as soon as it is ready, for gamers and power users who want speed.

| | |
|---|---|
| **Colors** | Electric Blue `#1793D1`, Lightning Cyan `#67E8F9`, Midnight |
| **Base** | Arch Linux, a rolling release |
| **Kernel** | Latest version, `-yaksha` build tuned for performance |
| **Packages** | `pacman` and the AUR |
| **Focus** | Bleeding-edge speed, gaming, performance |

## Kuweni

**Featherweight minimalist and old-PC revival · Planned** · *Kuweni* (කුවේණි) is the legendary Yaksha queen of Lanka.

A clean, minimalist desktop without systemd, for older hardware and for minimalists.

| | |
|---|---|
| **Colors** | Phantom Purple `#5B21B6`, Deep Void `#120A1F` |
| **Base** | Void Linux with `glibc` and `runit` |
| **Kernel** | Ultra-slim `-yaksha` build |
| **Memory** | Target: less than 200 MB of RAM in use |
| **Compatibility** | Runs ordinary desktop programs, thanks to `glibc` |
| **Focus** | Reviving old PCs, minimalism |

---

## Where the codename appears

The release name comes from one file, [`configs/system/os-release`](../configs/system/os-release). The build installs it into the image, and everything else reads it from there:

| Field | Value | Used by |
|---|---|---|
| `PRETTY_NAME` | `Yaksha Linux 0.1.0 (Agni)` | `yaksha-fetch`, the boot messages, the title of the GitHub release |
| `VERSION` | `0.1.0 (Agni)` | `yaksha-ctl`, the label file on the ISO |
| `VERSION_ID` | `0.1.0` | The tag of the GitHub release |
| `VERSION_CODENAME` | `agni` | `yaksha-ctl version` |

## Other names

The [Name Archive](./NAME_ARCHIVE.md) keeps the edition codenames that were not chosen, and names for possible standalone operating systems in the future.

Yaksha Linux is an independent project. It is not affiliated with or endorsed by Debian, Kali Linux, Tails, Kicksecure, the Tor Project, Ubuntu, Arch Linux or Void Linux.
