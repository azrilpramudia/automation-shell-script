# my-setup

An automated installer for a personal Linux workstation. After reinstalling the operating system, run one command, choose tools from a checklist (or use a preset), and install everything without manual setup.

The first-version targets are **Debian 13** and **Fedora**. The installer detects apt-based and dnf-based systems, but other Debian-/Red Hat-derived distributions are not officially validated. The current container smoke test covers the `jq` package path and `yq` GitHub release checksum path, not the full tool catalog.

> **Status:** In development. See [PRD.md](PRD.md) for goals, scope, and decisions.

## Features

- Interactive checklist menu (`whiptail`) and non-interactive modes.
- Installer scripts are grouped by category; related tools may share a script.
- Preset profiles: `backend`, `devops`, `network`, `sysadmin`, `iot`, `general`.
- Idempotent: safe to run repeatedly; installed tools are skipped.
- A failure in one tool does not stop the others; failures are reported in the summary.
- Automated post-install steps (the `docker` and `dialout` groups, udev rules, Go PATH, and zsh).
- Optional dotfiles setup clones a separate repository and creates symlinks; existing files are backed up.

## Installation

On a newly installed operating system:

```bash
curl -fsSL https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh | bash
```

`bootstrap.sh` installs `git`, `curl`, and `whiptail` (`newt` on Fedora), clones this repository, and then runs `install.sh`. Installer options can be passed through:

```bash
curl -fsSL https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh | bash -s -- --profile backend
```

Or install manually:

```bash
git clone https://github.com/azrilpramudia/automation-shell-script.git
cd automation-shell-script
./install.sh
```

> Before running any script from the internet, read its contents first.

## Usage

```bash
./install.sh                     # interactive checklist menu
./install.sh --only go,docker    # install selected tools without the menu
./install.sh --profile backend   # use a preset
./install.sh --all               # install everything
./install.sh --dry-run --only go # print commands without running them
```

Log out and back in for group and shell changes to take effect. To install or refresh dotfiles from the separate `azrilpramudia/dotfiles` repository:

```bash
./install.sh --only dotfiles
```

The dotfiles checkout defaults to `~/.dotfiles`; linked files that already exist are moved to `~/.my-setup-backup/` before symlinks are created. Override the source or checkout directory with `DOTFILES_REPO` or `DOTFILES_DIR`.

## Profiles

| Profile    | Contents (examples)                                                                                         |
| ---------- | ----------------------------------------------------------------------------------------------------------- |
| `backend`  | Go, Node.js (fnm), VS Code, Neovim, tmux, Docker, DBeaver, Bruno, `sqlc`, `golang-migrate`, `gh`, `lazygit` |
| `devops`   | Docker/Compose/Buildx, lazydocker, dive, Hadolint, Podman, `kubectl`, `k9s`, Helm, kind, k3d, Ansible, OpenTofu, Terraform, Packer, `act`, Trivy, SOPS, age |
| `network`  | `mtr`, `traceroute`, `dig`, `whois`, `iproute2`, `ethtool`, `socat`, `netcat`, `tcpdump`, Wireshark/`tshark`, `termshark`, `nmap`, `arp-scan`, `iperf3`, `iftop`, `bmon`, `bandwhich`, `speedtest-cli`, `minicom`, `picocom`, `containerlab`, WireGuard, `sshuttle`, `netmiko`, `nornir`, `scapy`, `snmpwalk`, `routeros-api` |
| `sysadmin` | `htop`, `btop`, `iotop`, `glances`, `ncdu`, `lsof`, `strace`, `sysstat`, `fail2ban`, UFW/Firewalld, Lynis, `ssh-audit`, Certbot, `rsync`, Restic, BorgBackup, `rclone`, `smartmontools`, LVM2, `parted`, KVM/libvirt/virt-manager, Vagrant, Mosh, OpenSSH server, Cockpit, `ripgrep`, `fd`, `fzf`, `bat`, `eza`, `zoxide`, `tldr` |
| `iot`      | Arduino IDE 2, MQTT Explorer, Winbox                                                                        |
| `general`  | Fastfetch, Rofi, Google Chrome, Microsoft Edge, Cloudflare WARP, Tailscale, RustDesk, Mister Download Manager, Flatpak, Discord, Telegram, Spotify, Obsidian, VLC, Zoom |

The installer currently registers 132 selectable tool entries; `./install.sh --list` is the authoritative live list. [`docs/linux-installer-tool-catalog.xlsx`](docs/linux-installer-tool-catalog.xlsx) is a supplementary planning catalog and currently documents 129 entries, so it may not cover every registered tool.

## Installation methods by tool type

| Type                    | Method                                     | Examples                                                           |
| ----------------------- | ------------------------------------------ | ------------------------------------------------------------------ |
| GUI applications        | Flatpak                                    | Discord, Telegram, Spotify, Obsidian, Godot, DBeaver, Zoom         |
| Developer toolchains    | Official tarballs / version managers       | Go, Node.js (fnm), Neovim                                          |
| Vendor-repository tools | Official apt/dnf repositories              | Docker, VS Code, Chrome, Edge, WARP, Tailscale                     |
| GitHub releases         | `.deb`/`.rpm` packages or release binaries | RustDesk, Mister Download Manager, `k9s`, `lazygit`              |
| General tools           | Distribution repositories (apt/dnf)        | tmux, nginx, VLC, `ripgrep`, `htop`                                |
| Specialized tools       | User-local AppImage + desktop entry        | Arduino IDE 2, MQTT Explorer                                       |

## Download integrity

Go, Neovim, `kubectl`, Helm, and WinBox use pinned versions with checked-in SHA-256 digests. GitHub release assets selected by the installer are verified against the SHA-256 digest in the release API metadata; installation fails if the selected asset has no valid digest or the file does not match it. When updating a pinned version, update its architecture-specific digest at the same time. Packages installed from apt/dnf repositories continue to use the package manager's signature verification.

## Repository structure

```
automation-shell-script/
├── bootstrap.sh        # first script to run on a new operating system
├── install.sh          # entry point: menu and CLI options
├── lib/common.sh       # distribution detection, pkg_install, register, logging
├── tools/              # installers grouped into backend/, devops/, network/, iot/, development/, desktop/, system/, and config/
├── profiles/           # profile tool lists (backend.txt, ...)
├── docs/               # tool catalog and notes
├── test.sh             # tests in Debian and Fedora containers
├── PRD.md
└── README.md
```

Dotfiles are maintained in a separate repository, not in this checkout.

## Adding a tool

Create a file in the appropriate category, for example `tools/development/ripgrep.sh`:

```bash
register ripgrep "ripgrep: fast text search"

install_ripgrep() {
  have rg && { log "ripgrep is already installed; skipping"; return; }
  pkg_install ripgrep
}
```

Guidelines:

- `register <name> "<description>"` adds the tool to the menu.
- The `install_<name>` function performs the installation.
- Check with `have` first to keep the installation idempotent.
- Handle apt and dnf separately only when needed (`if [ "$PM" = apt ]`).
- Add the tool name to a file in `profiles/` to include it in a preset.

## Testing

Do not test on your primary laptop first.

1. **Quick stage:** `./test.sh` requires Docker or Podman and runs smoke tests in `debian:13` and `fedora:latest` containers. It checks shell syntax, installer CLI and profile entries, installs `jq` through the distro package manager, and installs `yq` after verifying its GitHub release digest. It does not install the full tool catalog.
2. **Full stage:** use clean Debian and Fedora VMs with a `clean-install` snapshot (NAT networking, no shared folders). Run the installer, check the results, run it again to test idempotency, then revert the snapshot after each fix.
3. **Physical laptop:** proceed only after both VMs pass, with data and dotfiles backed up. Manually check what cannot be tested in a VM: Arduino/ESP32 boards over USB, Wi-Fi/GPU drivers, suspend, and battery behavior.

Linting:

```bash
shellcheck install.sh bootstrap.sh lib/*.sh
find tools -type f -name '*.sh' -print0 | xargs -0 shellcheck
```

GitHub Actions runs Bash syntax checks, ShellCheck, profile validation, and the container smoke tests on pushes and pull requests.

## Container smoke-tested distributions

| Distribution | Image used              | Result |
| ------------ | ----------------------- | ------ |
| Debian       | `debian:13`             | `jq` package and `yq` checksum/install smoke tests passed |
| Fedora       | `fedora:latest` (45 at last run) | `jq` package and `yq` checksum/install smoke tests passed |

These are smoke-test results, not full validation of all tools, profiles, hardware, or upgrades.

## Notes and limitations

- Mister Download Manager: Linux builds (`.deb`/`.rpm`/AppImage) are available in GitHub releases but are still marked experimental. Alternatives: Motrix or aria2 + AriaNg.
- Flatpak Zoom and Discord may have screen-sharing issues on Wayland. Fallback: the official `.deb`/`.rpm` packages.
- Zsh does not read `~/.profile`. Add the Go PATH to `~/.zshrc` or `~/.zprofile`.
- Arduino IDE 2 and MQTT Explorer are installed as user-local AppImages, and WinBox is installed from MikroTik's official Linux x86_64 ZIP. Serial group membership (`dialout`/`uucp`) and ESP32 udev rules are manual setup steps; the installer does not change device permissions.
- Cloudflare WARP and Tailscale are installed without registration, connection, or tailnet setup; package scripts may start services during installation. RustDesk is installed without unattended-access configuration.
- Network Python libraries are installed in an isolated virtual environment under `~/.local/share/my-setup/network-python`; activate it before using them. Wireshark adds the user to its capture group. Access to serial devices may require manual membership in `dialout` or `uucp`.
- Containerlab requires Docker. GNS3, EVE-NG, Cisco Packet Tracer, and Docker Compose monitoring/configuration-backup stacks are not installed by the `network` profile.
- The `sysadmin` profile installs UFW on Debian-family systems and Firewalld on Fedora without changing firewall rules. It does not explicitly enable SSH, Fail2ban, Cockpit, or libvirt services, although a package manager may start a service during installation. Virtualization user groups and Cockpit socket activation require manual setup.
- Fedora requires RPM Fusion for full VLC codec support (or use Flatpak).

## License

Not yet specified.
