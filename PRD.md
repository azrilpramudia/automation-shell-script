# PRD: my-setup (Automated Linux Installer)

Status: Draft v0.1 · Owner: Azril · Use: personal

## 1. Background

Whenever Linux is reinstalled or moved to a new machine, applications and tools must be installed and configured manually one by one. This takes time, makes it easy to miss steps (the `dialout` group, Go PATH, udev rules), and leads to inconsistent setups across machines.

## 2. Goal

After installing a new operating system, run one command to create a ready-to-use work environment, choosing what to install from a menu or preset.

## 3. Targets

- **Distributions:** Debian family (Debian) and Red Hat family (Fedora). Tested versions are recorded in the README.
- **Architecture:** x86_64.
- **User:** one personal user with `sudo` privileges.
- **Roles covered:** backend (Go), DevOps, network engineering, sysadmin, and IoT.

## 4. Scope

### In scope

- Interactive checklist menu (`whiptail`) and non-interactive modes: `--only`, `--profile`, and `--all`.
- One tool per file in `tools/`, automatically discovered by the menu.
- Preset profiles: `backend`, `devops`, `network`, `sysadmin`, `iot`, and `general`.
- Automatic distribution detection and a shared `pkg_install` function for apt/dnf.
- Installation methods by tool type: Flatpak for GUI applications, official tarballs or version managers for developer toolchains, official vendor repositories for other tools, and GitHub `.deb`/`.rpm` packages for selected tools.
- Post-install steps: `usermod` (docker, dialout), udev rules, Go PATH, and `chsh` to zsh.
- Dotfiles (nvim, tmux, rofi, zsh) managed with GNU Stow.
- Idempotent scripts: safe to run repeatedly; one tool failing does not stop the others, and failures are reported at the end.
- `--dry-run` mode that only prints the commands that would be run.

### Out of scope (non-goals)

- Ansible or Nix (may be considered later; the modular structure makes migration easier).
- Other distributions (Arch, openSUSE, and so on) and macOS.
- Managing system configuration beyond dotfiles (partitioning, drivers, kernel tuning).
- Managing licenses or paid application accounts.

## 5. Key decisions

| Decision                            | Choice                                                                 | Rationale                                                                     |
| ----------------------------------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Scripting language                  | Modular Bash                                                           | No additional dependencies; suitable for one personal machine                 |
| Interface                           | `whiptail` checklist + CLI flags                                       | Interactive for regular use; flags for automation and testing                 |
| GUI applications                    | Flatpak                                                                | The same installation command works on Debian and Fedora                      |
| Go, Node.js, Neovim                 | Official tarballs / version managers                                   | Distribution repository versions are often outdated                           |
| Docker, VS Code, Chrome, etc.       | Official vendor repositories                                           | Updates are delivered through the package manager                             |
| Interactive shell                   | zsh                                                                    | Many tools and scripts are documented for Bash                                |
| Dotfiles                            | GNU Stow                                                               | Keeps configuration separate from the installer and makes restoring it easier |
| Mister Download Manager alternative | Use directly (experimental Linux build), with Motrix/aria2 as fallback | A Linux version exists, but is still marked experimental                      |

The complete list of 129 tools is in `docs/linux-installer-tool-catalog.xlsx`: role, installation method, Debian/Fedora notes, priority, and status.

## 6. Repository structure

```
my-setup/
├── bootstrap.sh        # first script to run on a new operating system
├── install.sh          # entry point: menu and CLI options
├── lib/common.sh       # distribution detection, pkg_install, register, logging
├── tools/              # one file per tool
├── profiles/           # backend.txt, devops.txt, network.txt, sysadmin.txt, iot.txt, general.txt
├── dotfiles/           # nvim, tmux, rofi, zsh
├── docs/               # tool catalog and notes
├── test.sh             # tests in Debian and Fedora containers
├── PRD.md
└── README.md
```

## 7. Functional requirements

| ID  | Requirement                                                             | Priority  |
| --- | ----------------------------------------------------------------------- | --------- |
| F1  | Detect the distribution through `/etc/os-release` and select apt or dnf | Required  |
| F2  | Display a checklist menu from all files in `tools/`                     | Required  |
| F3  | Run selected tools through `--only`, `--profile`, and `--all`           | Required  |
| F4  | Idempotency: skip tools that are already installed                      | Required  |
| F5  | A failed tool does not stop the process; summarize failures at the end  | Required  |
| F6  | Post-install steps (groups, udev, PATH, chsh)                           | Required  |
| F7  | `--dry-run`                                                             | Preferred |
| F8  | A `bootstrap.sh` runnable with a single `curl ... \| bash` command      | Preferred |
| F9  | Restore dotfiles with Stow                                              | Preferred |

## 8. Non-functional requirements

- Pass ShellCheck without significant warnings.
- Do not store secrets (tokens, keys) in the repository.
- Verify every binary download (version and exit status) and report clear errors.
- Do not run destructive commands (delete user data, format disks).

## 9. Test plan

1. **Quick stage:** use `test.sh` with `debian:13` and `fedora:latest` containers to check package names, distribution detection, and syntax.
2. **Full stage:** use clean Debian and Fedora VMs with a `clean-install` snapshot (NAT networking, no shared folders). Run `bootstrap.sh`, check the results, run it again to test idempotency, then revert the snapshot after each fix.
3. **Physical laptop:** only after both VMs pass, with data and dotfiles backed up. Manually check what cannot be tested in a VM: Arduino/ESP32 boards over USB, Wi-Fi/GPU drivers, suspend, and battery behavior.

## 10. Definition of done (v1.0)

- [ ] Passes on clean Debian and Fedora VMs.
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
8. Test on Debian and Fedora VMs, then on the physical laptop

## 13. Open questions

- Which Debian and Fedora versions are official targets?
- Should the repository be public or private?
- Should dotfiles live in this repository or a separate one?
