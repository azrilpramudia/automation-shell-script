# PRD: automation-shell-script (my-setup)

Status: Draft v0.1 · Owner: Azril · Use: personal

## 1. Background

Whenever Linux is reinstalled or moved to a new machine, applications and tools must be installed and configured manually one by one. This takes time, makes it easy to miss steps (the `dialout` group, Go PATH, udev rules), and leads to inconsistent setups across machines.

## 2. Goal

After installing a new operating system, run one command to create a ready-to-use work environment, choosing what to install from a menu or preset.

## 3. Targets

- **Official target combinations:** Debian 13 x86_64 and Fedora 45 x86_64. These combinations pass container smoke tests; this is not full-catalog validation.
- **Other distributions:** `lib/common.sh` recognizes apt-based Debian/Ubuntu and dnf-based Fedora/RHEL/CentOS families to select a package manager. Detection does not mean every distro is supported; other derivatives are not official targets. Individual installers can be narrower—for example, Docker's DNF path is verified on Fedora only (RHEL/CentOS clones use Docker's CentOS repository and are untested).
- **Other architectures:** ARM64 is not an official target. The shared helper recognizes aarch64 for asset selection, but the full tool catalog has not been validated there and some tools are x86_64-only.
- **Validation status:** Debian 13 x86_64 and Fedora 45 x86_64 container smoke tests cover the `jq` package path and `yq` release-digest verification/install path. Full tool-catalog support is not yet established; see the README for the latest results.
- **User:** one personal user with `sudo` privileges.
- **Roles covered:** backend (Go), DevOps, network engineering, sysadmin, and IoT.

## 4. Scope

### In scope

- Interactive checklist menu (`whiptail`) and non-interactive modes: `--only`, `--profile`, and `--all`.
- One tool per file in `tools/`, automatically discovered by the menu.
- Preset profiles: `backend`, `devops`, `network`, `sysadmin`, `iot`, and `general`.
- Automatic package-manager detection and a shared `pkg_install` function for apt/dnf. Official target combinations are Debian 13 x86_64 and Fedora 45 x86_64; detection of other distro families or ARM64 does not imply support. Individual tools may have narrower support.
- Installation methods by tool type: Flatpak for GUI applications, official tarballs or version managers for developer toolchains, official vendor repositories for other tools, and GitHub `.deb`/`.rpm` packages for selected tools.
- Post-install steps: `usermod` (docker, dialout), udev rules, Go PATH, and `chsh` to zsh.
- Optional dotfiles setup from the separate `azrilpramudia/dotfiles` repository. The installer clones it to `~/.dotfiles`, creates configured symlinks, and backs up existing destinations under `~/.my-setup-backup/`.
- Idempotent scripts: safe to run repeatedly; one tool failing does not stop the others, and failures are reported at the end.
- `--dry-run` mode that only prints the commands that would be run.

### Out of scope (non-goals)

- Ansible or Nix (may be considered later; the modular structure makes migration easier).
- ARM64, other distributions (including Ubuntu, RHEL/CentOS derivatives, Arch, openSUSE, and so on), and macOS.
- Managing system configuration beyond the installer actions and configured dotfile links (partitioning, drivers, kernel tuning).
- Managing licenses or paid application accounts.

## 5. Key decisions

| Decision                            | Choice                                                                 | Rationale                                                              |
| ----------------------------------- | ---------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| Scripting language                  | Modular Bash                                                           | No additional dependencies; suitable for one personal machine          |
| Interface                           | `whiptail` checklist + CLI flags                                       | Interactive for regular use; flags for automation and testing          |
| GUI applications                    | Flatpak                                                                | The same installation command works on Debian and Fedora               |
| Go, Node.js, Neovim                 | Official tarballs / version managers                                   | Distribution repository versions are often outdated                    |
| Docker, VS Code, Chrome, etc.       | Official vendor repositories                                           | Updates are delivered through the package manager                      |
| Interactive shell                   | zsh                                                                    | Many tools and scripts are documented for Bash                         |
| Dotfiles                            | Separate Git repository plus installer-managed symlinks and backups    | Keeps personal configuration separate while avoiding a Stow dependency |
| Mister Download Manager alternative | Use directly (experimental Linux build), with Motrix/aria2 as fallback | A Linux version exists, but is still marked experimental               |

The installer currently registers 132 selectable tool entries; `./install.sh --list` is the authoritative live list. The planning catalog is maintained in `docs/linux-installer-tool-catalog.csv`; its `Availability` column and matching installer IDs indicate whether a tool is selectable, not whether its installation has been fully validated. Catalog rows may group multiple tools. The former workbook's other tabs are maintained as separate CSV files in `docs/`.

## 6. Repository structure

```
automation-shell-script/
├── bootstrap.sh        # first script to run on a new operating system
├── install.sh          # entry point: menu and CLI options
├── lib/common.sh       # distribution detection, pkg_install, register, logging
├── tools/              # one file per tool
├── profiles/           # backend.txt, devops.txt, network.txt, sysadmin.txt, iot.txt, general.txt
├── docs/               # tool catalog and notes
├── test.sh             # tests in Debian 13 and Fedora 45 containers
├── PRD.md
└── README.md
```

Dotfiles are kept in the separate `azrilpramudia/dotfiles` repository.

## 7. Functional requirements

| ID  | Requirement                                                                                                                                | Priority  |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------ | --------- |
| F1  | Detect the package-manager family through `/etc/os-release` and select apt or dnf; officially target Debian 13 x86_64 and Fedora 45 x86_64 | Required  |
| F2  | Display a checklist menu from all files in `tools/`                                                                                        | Required  |
| F3  | Run selected tools through `--only`, `--profile`, and `--all`                                                                              | Required  |
| F4  | Idempotency: skip tools that are already installed                                                                                         | Required  |
| F5  | A failed tool does not stop the process; summarize failures at the end                                                                     | Required  |
| F6  | Post-install steps (groups, udev, PATH, chsh)                                                                                              | Required  |
| F7  | `--dry-run`                                                                                                                                | Preferred |
| F8  | A `bootstrap.sh` runnable with a single `curl ... \| bash` command                                                                         | Preferred |
| F9  | Optionally clone the separate dotfiles repository and create configured symlinks with backups                                              | Preferred |

## 8. Non-functional requirements

- Pass ShellCheck without significant warnings.
- Do not store secrets (tokens, keys) in the repository.
- Pin versions for critical standalone binaries, Node.js, and Go CLI tools; verify SHA-256 digests for standalone binaries and GitHub assets against published API digests, failing clearly if a digest is missing or mismatched.
- Update pinned versions and their architecture-specific digests together. Keep Node.js and Go CLI versions explicit rather than using moving selectors such as `--lts` or `@latest`. Package-manager installs rely on apt/dnf repository signature verification.
- Do not run destructive commands (delete user data, format disks).

## 9. Test plan

1. **CI:** on pushes and pull requests, run Bash syntax checks, ShellCheck, profile-entry validation, and `test.sh`.
2. **Container smoke stage:** `test.sh` checks shell syntax, installer CLI, and profile entries in `debian:13` and `fedora:45` x86_64 containers. It dry-runs the full catalog and each profile while checking system files and installed package inventory remain unchanged; installs `jq`, digest-verified `yq`, and pinned Node.js v26.14.0/fnm v1.39.0 and checks repeat runs skip them; and injects a package-manager failure to confirm the tool failure is reported while the next tool is attempted. Real installation tests remain limited to these tools; this stage does not install the full catalog or profiles.
3. **Full stage:** use clean Debian 13 and Fedora 45 x86_64 VMs with a `clean-install` snapshot (NAT networking, no shared folders). Run `bootstrap.sh`, check the results, run it again to test idempotency, then revert the snapshot after each fix.
4. **Physical laptop:** only after both VMs pass, with data and dotfiles backed up. Manually check what cannot be tested in a VM: Arduino/ESP32 boards over USB, Wi-Fi/GPU drivers, suspend, and battery behavior.

## 10. Definition of done (v1.0)

- [ ] Passes on clean Debian 13 and Fedora 45 x86_64 VMs for the supported tool set.
- [ ] GitHub Actions passes syntax, ShellCheck, profile-validation, and container-smoke jobs.
- [ ] Runs twice without errors or duplication (repositories, PATH).
- [ ] All **High** priority tools are installed and working.
- [ ] Docker works without `sudo`, zsh is the default shell, and Go PATH is available.
- [ ] The `backend` and `iot` profiles can be installed in one command.
- [ ] The README explains usage and lists the tested distribution versions.

## 11. Risks

| Risk                                                | Impact                  | Mitigation                                                    |
| --------------------------------------------------- | ----------------------- | ------------------------------------------------------------- |
| Package names differ between distributions/versions | Installation fails      | Document package differences and test on both distributions   |
| GitHub release download formats change              | Tool installation fails | Select assets by extension and pin versions for fragile tools |
| Third-party `curl \| sh` scripts                    | Security risk           | Verify URLs and use official sources only                     |
| Mister Download Manager Linux build is experimental | May be unstable         | Test in a VM and prepare Motrix/aria2 as alternatives         |
| Flatpak Zoom/Discord issues on Wayland              | Screen sharing may fail | Fall back to official `.deb`/`.rpm` packages                  |
| Hardware cannot be tested in a VM                   | Arduino/ESP32, drivers  | Test manually on the physical laptop                          |

## 12. Work order

1. `lib/common.sh`
2. `install.sh` (menu and flags)
3. High-priority tools: Go, Docker, VS Code, Neovim, tmux, Flatpak apps, zsh
4. Remaining tools, one at a time
5. Preset profiles and dotfiles
6. `test.sh` and ShellCheck
7. `bootstrap.sh`
8. Test on Debian 13 and Fedora 45 x86_64 VMs, then on the physical laptop

## 13. Open questions

- Should ARM64 become an officially supported architecture after the installer catalog has been validated there?
- Should support expand to additional Debian-/Red Hat-derived distributions after dedicated testing?
