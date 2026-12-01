# BayouOS 🐊

**BayouOS** is a custom, bootable live Linux distribution built on **Arch Linux** using the official
[archiso](https://gitlab.archlinux.org/archlinux/archiso) framework. It is a portable
**developer and sysadmin toolkit**: boot it from USB or in a VM and you have a themed, hardened,
memory-efficient system with modern CLI tools ready to go, with nothing installed to disk.

| | |
|---|---|
| **Base** | Arch Linux (rolling), forked from archiso's official `releng` profile |
| **Kernel** | `linux` (latest stable from Arch repos) |
| **Boot** | Hybrid ISO: BIOS (syslinux) + UEFI, USB- and CD-bootable |
| **Shell** | zsh (grml config + BayouOS prompt/aliases) |
| **Theme** | "Mardi Gras": purple `#9b59b6`, gold `#f2a900`, green `#4caf50` on night blue |
| **Hostname** | `bayouos` |

---

## Repository layout

```
.
├── README.md                     ← this file
├── source/
│   ├── build.sh                  ← main build script (Arch host, root)
│   ├── build-docker.sh           ← build from ANY Linux host via Docker
│   ├── overlay/                  ← everything that makes BayouOS BayouOS
│   │   ├── profiledef.append.sh  ← extra file permissions for our scripts
│   │   ├── packages.bayouos      ← added packages (with reasons)
│   │   ├── boot/splash.png       ← custom BIOS boot splash
│   │   └── airootfs/             ← files copied into the live root filesystem
│   │       ├── etc/sysctl.d/99-bayouos.conf          (kernel tuning + hardening)
│   │       ├── etc/systemd/zram-generator.conf       (compressed RAM swap)
│   │       ├── etc/nftables.conf                     (default-deny firewall)
│   │       ├── etc/systemd/system/bayouos-boot-report.service
│   │       ├── etc/pacman.d/hooks/90-bayouos-os-release.hook
│   │       ├── etc/{hostname,motd,issue,vconsole.conf}
│   │       ├── root/.zshrc.local, root/.config/fastfetch/
│   │       └── usr/local/bin/{bayou-info,bayou-boot-report,bayou-theme}
│   └── tools/
│       ├── make-splash.py        ← regenerates splash.png
│       ├── run-vm.sh             ← boot ISO in QEMU (window + serial log)
│       └── auto-demo.py          ← headless boot + automated verification
├── demo/                         ← screenshots, logs, video of BayouOS running
└── .github/workflows/build.yml   ← CI: builds the ISO + boot-tests it in QEMU
```

### How the build works (fork + overlay)

Rather than copy archiso's ~60 boot-loader files into this repo (where they'd go stale against
the archiso version that builds them), `build.sh` **forks the official `releng` profile at build time**
from the installed archiso package and applies the BayouOS overlay on top:

1. Copies `/usr/share/archiso/configs/releng` → `work/profile`
2. Rewrites identity in `profiledef.sh` (`iso_name=bayouos`, label `BAYOUOS_YYYYMM`, publisher, application) and appends file permissions
3. Appends `packages.bayouos` to `packages.x86_64` (de-duplicated)
4. Merges `overlay/airootfs/` into the profile's root filesystem
5. Rebrands all boot menus (syslinux, systemd-boot, GRUB): "Arch Linux" → "BayouOS", purple menu highlight, custom splash, and adds `console=ttyS0,115200 console=tty0` to every kernel entry
6. Saves the fully merged profile to `out/merged-profile/` (so you can inspect exactly what was built)
7. Runs `mkarchiso` → `out/bayouos-YYYY.MM.DD-x86_64.iso` + `.sha256` + `build.log`

---

## Reproducible build instructions

Requirements: x86_64 machine, ~15 GB free disk, internet access, 10–30 minutes.

### Option A: Any Linux host with Docker (Ubuntu, Fedora, WSL2, …) — recommended

```bash
git clone <this-repo-url> bayouos && cd bayouos
./source/build-docker.sh
# → out/bayouos-<date>-x86_64.iso
```

This runs the build inside the official `archlinux:latest` container (`--privileged` is needed because
mkarchiso mounts filesystems). It installs `archiso` + `grub` inside the container and calls `build.sh`.

### Option B: Native Arch Linux

```bash
sudo pacman -S --needed archiso grub git
git clone <this-repo-url> bayouos && cd bayouos
sudo ./source/build.sh
```

### Option C: GitHub Actions (no local Linux needed)

Every push to `main` (or **Actions → Build BayouOS ISO → Run workflow**) builds the ISO on GitHub, boot-tests
it in QEMU, and publishes two downloadable artifacts: `bayouos-iso` and `bayouos-build-and-demo-logs`.

Verify the download: `sha256sum -c bayouos-*.iso.sha256`

### Build variables (optional)

| Variable | Default | Purpose |
|---|---|---|
| `RELENG` | `/usr/share/archiso/configs/releng` | profile to fork |
| `WORK_DIR` | `./work` | scratch dir (needs ~10 GB) |
| `OUT_DIR` | `./out` | ISO, checksum, build.log, merged-profile |

---

## Running BayouOS in a virtual machine

**QEMU (logs the serial console to `demo/logs/`):**
```bash
./source/tools/run-vm.sh                 # BIOS boot
./source/tools/run-vm.sh out/bayouos-*.iso uefi   # UEFI boot (needs OVMF)
```

**Fully automated headless demo** (boots, runs all checks, saves transcript + screenshot to `demo/`):
```bash
python3 source/tools/auto-demo.py
```

**VirtualBox / VMware:** New VM → Type *Linux*, Version *Arch Linux (64-bit)*, 2 GB RAM, no disk needed →
attach the ISO as the optical drive → Start. (Enable EFI in VM settings to test UEFI boot.)

The system auto-logs in as `root`. Run **`bayou-info`** to verify every customization:
it checks branding, all added packages, zram, sysctl tuning, firewall, and the boot-report service,
and ends with *"All N checks passed"*.

---

## What was customized, and why

### 1. Unique name & identity
- **Name:** BayouOS (named for the Louisiana bayou; the theme uses Mardi Gras purple/gold/green).
- `iso_name`, volume label `BAYOUOS_YYYYMM`, publisher and application metadata in the ISO.
- `/etc/os-release` → `NAME="BayouOS"`, `ID=bayouos`, `ID_LIKE=arch`. Because `/etc/os-release` is owned by
  the `filesystem` package, shipping it directly would cause a pacman file conflict, so a **pacman hook**
  (`90-bayouos-os-release.hook`) writes it right after `filesystem` is installed.
- Hostname `bayouos`.

### 2. Appearance & configuration
| Change | File |
|---|---|
| Custom 640×480 BIOS boot splash (bayou cypress trees, moon, logo) | `overlay/boot/splash.png` |
| Boot menus renamed "BayouOS live", purple selection highlight | patched by `build.sh` |
| ANSI-colored BayouOS ASCII-art MOTD with quick-start help | `etc/motd` |
| Colored pre-login banner | `etc/issue` |
| Terminus bold 18 px console font (much more readable in VMs) | `etc/vconsole.conf` |
| Console 16-color palette replaced with the BayouOS theme | `usr/local/bin/bayou-theme` |
| fastfetch login banner with a custom BayouOS logo | `root/.config/fastfetch/`, `usr/local/share/bayouos/logo.txt` |
| Custom zsh prompt (user@host, path, git branch, exit-status arrow) + aliases (`ll`, `cat`→bat, `ls`→eza, `top`→btop, `vim`→nvim, `fw`) | `root/.zshrc.local` |

**Motivation:** the stock Arch ISO is a bare installer console. BayouOS is meant to be *used* as a live
workstation, so it should be readable (bigger font, high-contrast palette), self-explanatory (MOTD lists the
tools) and immediately recognizable as its own distribution at every stage: boot menu, login, shell.

### 3. Added software packages (14 user-facing + 3 system)
| Package | Why |
|---|---|
| `fastfetch` | system summary + branding at login |
| `btop`, `htop` | resource / process monitoring, the first thing a sysadmin needs on an unknown box |
| `ncdu` | find what's filling a disk |
| `git` | clone repos / configs onto the live system |
| `neovim` | full-featured editor |
| `tmux` | keep long jobs alive, split terminals over SSH |
| `python`, `jq` | scripting and JSON/API/log processing |
| `ripgrep`, `fd`, `bat`, `eza`, `tree` | fast modern replacements for grep/find/cat/ls |
| `zram-generator`, `nftables`, `terminus-font` | support the system modifications below |

These sit on top of releng's existing rescue tools (partitioning, networking, filesystems, `arch-install-scripts`),
so BayouOS can still install or repair systems.

### 4. System-level modifications
1. **Compressed RAM swap (zram)** via `zram-generator`: `zram0` = min(RAM/2, 4 GiB), **zstd** compression,
   priority 100. *Why:* a live system has no disk swap, so heavy tools on a small VM would be OOM-killed. zram gives roughly
   2–3× effective memory with no disk writes.
2. **Kernel tuning via sysctl** (`99-bayouos.conf`):
   - `vm.swappiness=180`, `vm.page-cluster=0`, watermark tuning: the recommended settings for zram, where swapping is
     cheap and readahead is useless.
   - **TCP BBR** congestion control + `fq` qdisc + TCP Fast Open: better throughput on lossy/high-latency links
     (`tcp_bbr` loaded at boot via `modules-load.d`).
   - **Hardening:** `kptr_restrict=2`, `dmesg_restrict=1`, `kexec_load_disabled=1`, SYN cookies, reverse-path
     filtering, ICMP redirects ignored/not sent.
3. **Default-deny firewall** (`nftables.service` enabled, `/etc/nftables.conf`): drops all unsolicited inbound traffic;
   allows loopback, established/related replies, ICMP/ICMPv6 diagnostics (rate-limited), and **rate-limited SSH** (6/min).
   *Why:* stock Arch live media boots with SSH reachable and no firewall; a live toolkit is often plugged into untrusted networks.
4. **Custom systemd service** `bayouos-boot-report.service`: runs after sysctl, swap and firewall are up, verifies
   each modification, prints the result to the console/journal, and writes `/var/log/bayouos/boot-report.log`.
5. **Serial console**: `console=ttyS0,115200` on every boot entry + root autologin on `ttyS0`, so the full boot
   is logged from a VM and the demo can be scripted (`auto-demo.py`, CI boot test).

---

## Credits & license
Built with [archiso](https://gitlab.archlinux.org/archlinux/archiso) (GPL-3.0) using its `releng` profile as the base.
BayouOS overlay, scripts and artwork: GPL-3.0. Arch Linux is a trademark of Levente Polyak and Arch Linux; BayouOS is not affiliated with Arch Linux.
