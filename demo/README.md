# BayouOS demo

Evidence that BayouOS builds and runs in a virtual machine.

| Folder / file | Contents |
|---|---|
| `logs/build.log` | full `mkarchiso` build output |
| `logs/auto-demo-serial.log` | complete serial-console transcript: firmware → boot loader → kernel → systemd → auto-login → `bayou-info` and other verification commands |
| `logs/serial-*.log` | serial log from interactive runs with `run-vm.sh` |
| `screenshots/` | screenshots of the VM at each stage (list below) |
| `video/` | screen recording of a full boot (or a link to it in `video/LINK.md`) |

## Screenshots

| # | File | Shows |
|---|---|---|
| 1 | `screenshots/01-boot-menu-bios.png` | BIOS boot menu with BayouOS splash + "BayouOS live" entries |
| 2 | `screenshots/02-boot-menu-uefi.png` | UEFI boot menu |
| 3 | `screenshots/03-boot-report.png` | `bayouos-boot-report` output during boot |
| 4 | `screenshots/04-login-motd-fastfetch.png` | auto-login, BayouOS MOTD, fastfetch logo, themed prompt |
| 5 | `screenshots/05-bayou-info.png` | `bayou-info`: all checks passed |
| 6 | `screenshots/06-zram-firewall.png` | `zramctl`, `swapon --show`, `nft list ruleset` |
| 7 | `screenshots/07-tools.png` | `btop`, `nvim`, `eza -l`, `bat` running |

## Reproduce the demo

```bash
./source/tools/run-vm.sh                       # interactive, BIOS
./source/tools/run-vm.sh out/bayouos-*.iso uefi
python3 source/tools/auto-demo.py              # headless, automated
```

Inside the VM:
```bash
bayou-info
cat /var/log/bayouos/boot-report.log
zramctl; swapon --show
nft list ruleset
sysctl vm.swappiness net.ipv4.tcp_congestion_control kernel.kptr_restrict
btop
```
