# Testing and validation

This guide describes the automated tests, how to run them safely, and the
validation results recorded for the project. Do not run installation tests on
your primary laptop.

## Automated container tests

`./test.sh` requires Docker or Podman and network access. It runs the tests in
disposable `debian:13` and `fedora:45` containers on x86_64. The repository is
mounted read-only, and each container is removed when its test finishes.

```bash
./test.sh
```

To select a runtime explicitly:

```bash
CONTAINER_RUNTIME=docker ./test.sh
CONTAINER_RUNTIME=podman ./test.sh
```

The script checks:

- Bash syntax for shell scripts, installer CLI behavior, and profile tool names.
- `--dry-run --all` and every profile, including snapshots that detect changes
  to selected system files, the home directory, local binaries, and installed
  package inventory.
- Checksum acceptance/rejection and parsing of GitHub release asset digests.
- Actual installation of `jq`, digest-verified `yq`, fnm v1.39.0, and Node.js
  v26.14.0 inside each disposable container.
- Repeat-install behavior for those tools.
- Failure reporting and continuation to the next tool using a mocked package
  manager.

The suite does **not** install the complete tool catalog or profiles, and it
does not run `bootstrap.sh`.

## Bootstrap validation

Bootstrap has not yet been validated end-to-end. The container tests invoke
`install.sh` directly, so they do not prove that bootstrap can install its
prerequisites, clone the repository, and reach the interactive menu.

When bootstrap validation is approved, use clean Debian 13 and Fedora 45
x86_64 VMs, take a snapshot first, and use NAT networking without shared
folders. Run it from a terminal with a TTY to confirm the `whiptail` checklist
appears; verify a selected tool installs, then restore the VM snapshot. This
validation has intentionally not been run yet.

## Full installation validation

The container suite does not install every catalog entry or profile. For that
validation, use clean Debian 13 and Fedora 45 x86_64 VMs with a `clean-install`
snapshot, NAT networking, and no shared folders. Install the full catalog and
each profile, review the installer summary and system behavior, repeat the
installation to check idempotency, and restore the snapshot after each run.
This stage has not been completed.

Do not move to a physical laptop until both VM targets pass and data and
dotfiles are backed up. Hardware-dependent checks such as Arduino/ESP32 USB,
Wi-Fi/GPU drivers, suspend, and battery behavior require separate manual
validation.

## GitHub Actions

The workflow in [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) is
configured for pushes, pull requests, and manual dispatch. It has static checks
and a job that runs `./test.sh`.

No successful GitHub Actions run has been recorded here yet. A local test
result is not evidence that the workflow completed on GitHub; record the
workflow run link and result here after an actual Actions run.

## Recorded results

- **Container smoke suite:** passed on Debian 13 and Fedora 45 x86_64. The
  recorded run installed `jq`, `yq`, fnm v1.39.0, and Node.js v26.14.0 in both
  containers; dry-run, repeat-install, checksum, and failure-continuation
  checks also passed.
- **Targeted static checks:** Bash syntax and ShellCheck passed for the modified
  shared helper, Node.js installer, Go tools installer, and test script.
- **Bootstrap end-to-end:** not run.
- **GitHub Actions:** workflow configured; successful hosted run not yet
  recorded.
- **Full catalog/profile installation in VMs:** not run.

These results do not validate desktop sessions, systemd behavior, hardware,
upgrades, or every installer in the catalog.
