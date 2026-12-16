# my-setup

An automated installer for a personal Linux workstation. After reinstalling the operating system, run one command, choose tools from a checklist (or use a preset), and install everything without manual setup.

The first-version target combinations are **Debian 13 x86_64** and **Fedora 45 x86_64**. These combinations pass the container smoke tests, but the full tool catalog has not been validated on either system. The installer detects apt- and dnf-based distribution families; detection only selects a package-manager path and does not imply support for every derivative. ARM64 is not an official target, even though the architecture helper recognizes it.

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

Bootstrap installs the prerequisites (`git`, `curl`, and `whiptail` on Debian
or `newt` on Fedora), clones this repository, and starts the installer. To use
the interactive text-based `whiptail` checklist, download and run the script
from a terminal so it has access to the terminal input. Use **Space** to select
or clear tools and **Enter** to continue.

```bash
curl -fsSLO https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh
less bootstrap.sh
bash bootstrap.sh
```

Pass installer options through bootstrap to skip the checklist. The pipe form
is suitable for non-interactive choices:

```bash
curl -fsSL https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh | bash -s -- --profile backend
curl -fsSL https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh | bash -s -- --only jq,yq
curl -fsSL https://raw.githubusercontent.com/azrilpramudia/automation-shell-script/main/bootstrap.sh | bash -s -- --all
```

For a dry-run or to inspect the available tools, clone the repository and run the
installer directly:

```bash
git clone https://github.com/azrilpramudia/automation-shell-script.git
cd automation-shell-script
./install.sh --list
./install.sh --dry-run --profile backend
```

`--dry-run` applies to tool installation only. When passed through bootstrap,
bootstrap still installs its prerequisites and clones or updates the repository.
Bootstrap supports `MY_SETUP_REPO_URL` to override the Git repository and
`MY_SETUP_DIR` to choose the checkout directory. Export these before running
bootstrap if needed:

```bash
export MY_SETUP_REPO_URL=https://github.com/azrilpramudia/automation-shell-script.git
export MY_SETUP_DIR="$HOME/.local/share/automation-shell-script"
bash bootstrap.sh --profile backend
```

Run bootstrap in a terminal with an interactive TTY to use the checklist; for
headless sessions, pass `--profile`, `--only`, or `--all`.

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

| Profile    | Contents (examples)                                                                                                                                                                                                                                                                                                               |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `backend`  | Go, Node.js (fnm), VS Code, Neovim, tmux, Docker, DBeaver, Bruno, `sqlc`, `golang-migrate`, `gh`, `lazygit`                                                                                                                                                                                                                       |
| `devops`   | Docker/Compose/Buildx, lazydocker, dive, Hadolint, Podman, `kubectl`, `k9s`, Helm, kind, k3d, Ansible, OpenTofu, Terraform, Packer, `act`, Trivy, SOPS, age                                                                                                                                                                       |
| `network`  | `mtr`, `traceroute`, `dig`, `whois`, `iproute2`, `ethtool`, `socat`, `netcat`, `tcpdump`, Wireshark/`tshark`, `termshark`, `nmap`, `arp-scan`, `iperf3`, `iftop`, `bmon`, `bandwhich`, `speedtest-cli`, `minicom`, `picocom`, `containerlab`, WireGuard, `sshuttle`, `netmiko`, `nornir`, `scapy`, `snmpwalk`, `routeros-api`     |
| `sysadmin` | `htop`, `btop`, `iotop`, `glances`, `ncdu`, `lsof`, `strace`, `sysstat`, `fail2ban`, UFW/Firewalld, Lynis, `ssh-audit`, Certbot, `rsync`, Restic, BorgBackup, `rclone`, `smartmontools`, LVM2, `parted`, KVM/libvirt/virt-manager, Vagrant, Mosh, OpenSSH server, Cockpit, `ripgrep`, `fd`, `fzf`, `bat`, `eza`, `zoxide`, `tldr` |
| `iot`      | Arduino IDE 2, MQTT Explorer, Winbox                                                                                                                                                                                                                                                                                              |
| `general`  | Fastfetch, Rofi, Google Chrome, Microsoft Edge, Cloudflare WARP, Tailscale, RustDesk, Mister Download Manager, Flatpak, Discord, Telegram, Spotify, Obsidian, VLC, Zoom                                                                                                                                                           |

The installer currently registers 132 selectable tool entries; `./install.sh --list` is the authoritative live list. The [planning catalog](docs/linux-installer-tool-catalog.csv) has an `Availability` column and matching installer IDs: `Available` means the tool is selectable, not that its installation has been fully validated. Rows can group multiple tools, so row totals differ from the live entry count. The former workbook tabs are separate CSVs: [summary](docs/linux-installer-tool-summary.csv), [package differences](docs/linux-installer-package-differences.csv), [plan and features](docs/linux-installer-plan-features.csv), and [work order](docs/linux-installer-work-order.csv).

## Installation methods by tool type

| Type                    | Method                                     | Examples                                                   |
| ----------------------- | ------------------------------------------ | ---------------------------------------------------------- |
| GUI applications        | Flatpak                                    | Discord, Telegram, Spotify, Obsidian, Godot, DBeaver, Zoom |
| Developer toolchains    | Official tarballs / version managers       | Go, Node.js (fnm), Neovim                                  |
| Vendor-repository tools | Official apt/dnf repositories              | Docker, VS Code, Chrome, Edge, WARP, Tailscale             |
| GitHub releases         | `.deb`/`.rpm` packages or release binaries | RustDesk, Mister Download Manager, `k9s`, `lazygit`        |
| General tools           | Distribution repositories (apt/dnf)        | tmux, nginx, VLC, `ripgrep`, `htop`                        |
| Specialized tools       | User-local AppImage + desktop entry        | Arduino IDE 2, MQTT Explorer                               |

## Download integrity

Go, Neovim, `kubectl`, Helm, WinBox, termshark, dive, bandwhich, and MQTT Explorer use pinned versions with checked-in SHA-256 digests. Node.js is pinned to v26.14.0 through fnm v1.39.0; Go CLI versions are pinned in [`go-tools.sh`](tools/development/go-tools.sh): gopls v0.25.0, Delve v1.27.2, golangci-lint v2.15.0, Air v1.67.4, GoReleaser v2.20.3, sqlc v1.31.1, golang-migrate v4.20.1, grpcurl v1.9.4, hey v0.1.5, and lazygit v0.66.3. GitHub release assets selected by the installer are verified against the SHA-256 digest in the release API metadata; installation fails if the selected asset has no valid digest or the file does not match it. Some other release-based installers still select the latest release, so their digest check does not pin the selected version. termshark, dive, bandwhich, and MQTT Explorer are pinned because their upstream releases publish no digest. When updating a pinned version, update its checksum or Go module version at the same time. Set `GITHUB_TOKEN` to avoid the anonymous GitHub API rate limit (60 requests per hour) when installing many GitHub-based tools; `dotfiles` always runs first so it cannot replace shell rc files after other tools edited them. Packages installed from apt/dnf repositories continue to use the package manager's signature verification.

## Repository structure

```
automation-shell-script/
├── bootstrap.sh        # first script to run on a new operating system
├── install.sh          # entry point: menu and CLI options
├── lib/common.sh       # distribution detection, pkg_install, register, logging
├── tools/              # installers grouped into backend/, devops/, network/, iot/, development/, desktop/, system/, and config/
├── profiles/           # profile tool lists (backend.txt, ...)
├── docs/               # tool catalog and notes
├── test.sh             # tests in Debian 13 and Fedora 45 containers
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

Do not run installation tests on your primary laptop. See the [testing guide](docs/testing.md) for what the automated checks cover, recorded results, and the unverified bootstrap/CI steps.

Container smoke tests (requires Docker or Podman):

```bash
./test.sh
```

The images are pulled from the public ECR mirror of Docker Hub official images to avoid Docker Hub authentication and rate-limit errors. Override them with `DEBIAN_IMAGE` and `FEDORA_IMAGE`, and select the runtime with `CONTAINER_RUNTIME=docker|podman`.

Linting:

```bash
shellcheck install.sh bootstrap.sh lib/*.sh
find tools -type f -name '*.sh' -print0 | xargs -0 shellcheck
```

GitHub Actions is configured to run Bash syntax checks, ShellCheck, profile validation, and container smoke tests on pushes and pull requests. See the [testing guide](docs/testing.md) for the recorded workflow status.

## Supported target matrix and validation

| Distribution                       | Architecture | Status                                                                                                                                 |
| ---------------------------------- | ------------ | -------------------------------------------------------------------------------------------------------------------------------------- |
| Debian 13                          | x86_64       | Official target; container smoke tests passed for `jq`, `yq` release-digest verification/install, and pinned fnm/Node.js installation. |
| Fedora 45                          | x86_64       | Official target; container smoke tests passed for `jq`, `yq` release-digest verification/install, and pinned fnm/Node.js installation. |
| Debian 13, Fedora 45               | ARM64        | Not officially supported; helper recognizes ARM64, but the full tool catalog is not validated for it.                                  |
| Other apt-/dnf-based distributions | Any          | Not officially supported or validated. Package-manager detection is not a compatibility guarantee.                                     |

Smoke-test results do not validate the full tool catalog, profiles, hardware, or upgrades. Individual installers may have narrower platform support: for example, the Docker DNF path is verified on Fedora only (RHEL, CentOS, and clones use Docker's RHEL/CentOS repository and are untested), while some desktop and IoT installers are x86_64-only.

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

This project is licensed under the MIT License. See [LICENSE](LICENSE).
