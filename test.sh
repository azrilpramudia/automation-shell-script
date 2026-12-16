#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

usage() {
  cat <<'EOF'
Usage: ./test.sh

Run syntax, CLI, full-catalog/profile dry-run, package-installation,
idempotency, and failure-handling smoke tests in disposable Debian 13 and
Fedora 45 containers. Requires Docker or Podman.

Set CONTAINER_RUNTIME=docker or CONTAINER_RUNTIME=podman to select a runtime.
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

[[ "$#" -eq 0 ]] || {
  usage >&2
  exit 2
}

if [[ -n "${CONTAINER_RUNTIME:-}" ]]; then
  RUNTIME="$CONTAINER_RUNTIME"
elif command -v docker >/dev/null 2>&1; then
  RUNTIME=docker
elif command -v podman >/dev/null 2>&1; then
  RUNTIME=podman
else
  printf 'ERROR: Docker or Podman is required to run the container tests\n' >&2
  exit 1
fi

command -v "$RUNTIME" >/dev/null 2>&1 || {
  printf 'ERROR: Container runtime not found: %s\n' "$RUNTIME" >&2
  exit 1
}

run_container_test() {
  local image="$1"
  local expected_distro="$2"

  printf '\n==> Testing %s in %s\n' "$expected_distro" "$image"
  # GITHUB_TOKEN (if set) is forwarded so GitHub API calls are not rate limited.
  "$RUNTIME" run --rm -i \
    --env GITHUB_TOKEN \
    --volume "$ROOT:/workspace:ro" \
    --workdir /workspace \
    "$image" bash -s -- "$expected_distro" <<'CONTAINER_TEST'
set -Eeuo pipefail

expected_distro="$1"
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == "$expected_distro" ]] || {
  printf 'Expected %s, found %s\n' "$expected_distro" "$ID" >&2
  exit 1
}

printf '%s\n' "Checking Bash syntax"
find . -type f -name '*.sh' -exec bash -n {} +

printf '%s\n' "Checking installer CLI and tool catalog"
./install.sh --help >/dev/null
available_tools="$(./install.sh --list | awk '{print $1}')"
grep -Fxq jq <<< "$available_tools" || {
  printf 'jq is missing from the installer catalog\n' >&2
  exit 1
}

printf '%s\n' "Checking profile tool names"
for profile in profiles/*.txt; do
  while IFS= read -r tool || [[ -n "$tool" ]]; do
    case "$tool" in
      ""|\#*) continue ;;
    esac
    grep -Fxq "$tool" <<< "$available_tools" || {
      printf 'Unknown tool "%s" in %s\n' "$tool" "$profile" >&2
      exit 1
    }
  done < "$profile"
done

printf '%s\n' "Checking dry-run for all tools and profiles"
test_tmp_dir="$(mktemp -d)"
trap 'rm -rf "$test_tmp_dir"' EXIT

system_snapshot() {
  local root
  for root in /etc /usr/local /var/cache /var/lib "$HOME"; do
    [[ -e "$root" ]] || continue
    find "$root" -xdev -printf '%y %m %u %g %s %T@ %C@ %p %l\n'
    find "$root" -xdev -type f -exec sha256sum {} +
  done
  if command -v dpkg-query >/dev/null 2>&1; then
    printf '%s\n' "Installed package inventory (dpkg)"
    dpkg-query -W -f='${binary:Package} ${Version} ${db:Status-Status}\n'
  elif command -v rpm >/dev/null 2>&1; then
    printf '%s\n' "Installed package inventory (rpm)"
    rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n'
  fi
}

snapshot_hash() {
  system_snapshot | LC_ALL=C sort | sha256sum | awk '{print $1}'
}

before_hash="$(snapshot_hash)"
./install.sh --dry-run --all > "$test_tmp_dir/dry-run-all"
grep -Fq '[dry-run]' "$test_tmp_dir/dry-run-all" || {
  printf 'Expected full-catalog dry-run output was not produced\n' >&2
  exit 1
}
grep -Fq 'fnm v1.39.0' "$test_tmp_dir/dry-run-all" &&
  grep -Fq 'fnm install v26.14.0' "$test_tmp_dir/dry-run-all" &&
  grep -Fq 'gopls@v0.25.0' "$test_tmp_dir/dry-run-all" || {
    printf 'Pinned Node.js or Go tool versions are missing from dry-run output\n' >&2
    exit 1
  }
if grep -Eq 'fnm install --lts|@latest' "$test_tmp_dir/dry-run-all"; then
  printf 'A Node.js or Go tool installer still selects a moving version\n' >&2
  exit 1
fi
for profile_file in profiles/*.txt; do
  profile="${profile_file##*/}"
  profile="${profile%.txt}"
  ./install.sh --dry-run --profile "$profile" > "$test_tmp_dir/dry-run-$profile"
  grep -Fq 'Summary' "$test_tmp_dir/dry-run-$profile" || {
    printf 'Dry-run did not complete for profile %s\n' "$profile" >&2
    exit 1
  }
done
after_hash="$(snapshot_hash)"
if [[ "$before_hash" != "$after_hash" ]]; then
  printf 'Dry-run changed system files, installed packages, local binaries, or HOME\n' >&2
  exit 1
fi

printf '%s\n' "Checking checksum verification helpers"
source lib/common.sh
checksum_test_dir="$test_tmp_dir/checksum"
mkdir -p "$checksum_test_dir"
printf 'installer checksum test\n' > "$checksum_test_dir/fixture"
expected_checksum="$(sha256sum "$checksum_test_dir/fixture" | awk '{print $1}')"
verify_sha256 "$expected_checksum" "$checksum_test_dir/fixture" fixture
if verify_sha256 "$(printf '%064d' 0)" "$checksum_test_dir/fixture" fixture 2>/dev/null; then
  printf 'Checksum verifier accepted an incorrect digest\n' >&2
  exit 1
fi

release_fixture='{
  "assets": [
    {
      "uploader": {
        "login": "fixture"
      },
      "digest": "sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      "browser_download_url": "https://example.test/tool-linux-amd64"
    }
  ]
}'
asset_info="$(github_asset_info_from_release "$release_fixture" 'tool-linux-amd64$')"
IFS=$'\t' read -r asset_url asset_checksum <<< "$asset_info"
expected_fixture_digest=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
[[ "$asset_url" == https://example.test/tool-linux-amd64 && "$asset_checksum" == "$expected_fixture_digest" ]] || {
  printf 'GitHub asset digest parsing returned unexpected data\n' >&2
  exit 1
}
missing_digest_fixture='{
  "assets": [
    {
      "browser_download_url": "https://example.test/tool-linux-amd64"
    }
  ]
}'
if github_asset_info_from_release "$missing_digest_fixture" 'tool-linux-amd64$' >/dev/null 2>&1; then
  printf 'GitHub asset parser accepted an asset without a digest\n' >&2
  exit 1
fi

printf '%s\n' "Checking unsupported-distribution handling"
printf 'ID=arch\nPRETTY_NAME="Arch Linux"\n' > "$test_tmp_dir/os-release-arch"
OS_RELEASE_FILE="$test_tmp_dir/os-release-arch" ./install.sh --help >/dev/null
OS_RELEASE_FILE="$test_tmp_dir/os-release-arch" ./install.sh --list >/dev/null
if OS_RELEASE_FILE="$test_tmp_dir/os-release-arch" ./install.sh --dry-run --only jq >/dev/null 2>&1; then
  printf 'Installer ran on an unsupported distribution\n' >&2
  exit 1
fi

printf '%s\n' "Checking tool ordering, name trimming, and state cleanup"
order_output="$(./install.sh --dry-run --only "jq, dotfiles" 2>&1)"
first_tool="$(grep -oE '\[(jq|dotfiles)\]' <<< "$order_output" | head -n1)"
[[ "$first_tool" == '[dotfiles]' ]] || {
  printf 'dotfiles did not run first (first tool: %s)\n' "$first_tool" >&2
  exit 1
}
if grep -Fq 'Unknown tool' <<< "$order_output"; then
  printf 'A tool name with spaces was not trimmed\n' >&2
  exit 1
fi
mkdir -p "$test_tmp_dir/state-tmp"
TMPDIR="$test_tmp_dir/state-tmp" ./install.sh --dry-run --only vlc >/dev/null
if compgen -G "$test_tmp_dir/state-tmp/my-setup-state.*" >/dev/null; then
  printf 'The installer left its state directory behind\n' >&2
  exit 1
fi

printf '%s\n' "Checking shell rc file handling"
rc_home="$test_tmp_dir/rc-home"
mkdir -p "$rc_home"
printf '# managed\n' > "$rc_home/target"
ln -s target "$rc_home/.zshrc"
printf '# bashrc\n' > "$rc_home/.bashrc"
HOME="$rc_home" add_to_shell_rc "$LOCAL_BIN_PATH_LINE" '.local/bin' 2>/dev/null
HOME="$rc_home" add_to_shell_rc "$LOCAL_BIN_PATH_LINE" '.local/bin' 2>/dev/null
[[ "$(grep -c '\.local/bin' "$rc_home/.bashrc")" -eq 1 ]] || {
  printf 'PATH line was not added exactly once to .bashrc\n' >&2
  exit 1
}
[[ "$(cat "$rc_home/target")" == '# managed' ]] || {
  printf 'A symlinked rc file was modified\n' >&2
  exit 1
}
empty_home="$test_tmp_dir/empty-home"
mkdir -p "$empty_home"
HOME="$empty_home" add_to_shell_rc "$LOCAL_BIN_PATH_LINE" '.local/bin'
[[ -z "$(ls -A "$empty_home")" ]] || {
  printf 'A missing rc file was created\n' >&2
  exit 1
}

printf '%s\n' "Installing jq through the installer"
./install.sh --only jq
command -v jq >/dev/null
jq --version

printf '%s\n' "Installing yq and verifying the GitHub release digest"
./install.sh --only yq
command -v yq >/dev/null
yq --version

printf '%s\n' "Installing pinned Node.js and fnm releases"
./install.sh --only nodejs
eval "$(fnm env --shell bash)"
[[ "$(node --version)" == v26.14.0 ]] || {
  printf 'Expected Node.js v26.14.0, found %s\n' "$(node --version)" >&2
  exit 1
}

printf '%s\n' "Checking idempotent repeat"
repeat_output="$(./install.sh --only jq,yq,nodejs)"
grep -Fq 'jq is already installed; skipping' <<< "$repeat_output" || {
  printf 'Second install did not skip jq\n' >&2
  exit 1
}
grep -Fq 'yq is already installed; skipping' <<< "$repeat_output" || {
  printf 'Second install did not skip yq\n' >&2
  exit 1
}
grep -Fq 'Node.js and npm are already installed; skipping' <<< "$repeat_output" || {
  printf 'Second install did not skip Node.js\n' >&2
  exit 1
}

printf '%s\n' "Checking failed-tool reporting and continuation"
mock_bin="$test_tmp_dir/mock-bin"
mkdir -p "$mock_bin"
case "$PM" in
  apt) package_manager=apt-get ;;
  dnf) package_manager=dnf ;;
esac
cat > "$mock_bin/$package_manager" <<'MOCK_PACKAGE_MANAGER'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$TEST_PACKAGE_LOG"
for arg in "$@"; do
  if [[ "$arg" == htop ]]; then
    exit 42
  fi
done
exit 0
MOCK_PACKAGE_MANAGER
chmod 0755 "$mock_bin/$package_manager"

failure_output="$test_tmp_dir/failure-output"
package_log="$test_tmp_dir/package-manager.log"
if PATH="$mock_bin:$PATH" TEST_PACKAGE_LOG="$package_log" FORCE=1 \
    _STATE_DIR="$test_tmp_dir/failure-state" \
    ./install.sh --only htop,btop > "$failure_output" 2>&1; then
  failure_status=0
else
  failure_status=$?
fi
[[ "$failure_status" -eq 1 ]] || {
  printf 'Expected a nonzero exit after the injected htop failure, got %s\n' "$failure_status" >&2
  cat "$failure_output" >&2
  exit 1
}
grep -Fq 'Failed: htop' "$failure_output" || {
  printf 'The failed htop installation was not reported\n' >&2
  cat "$failure_output" >&2
  exit 1
}
grep -Fq 'Installed or already present: btop' "$failure_output" || {
  printf 'The successful btop installation was not reported after htop failed\n' >&2
  cat "$failure_output" >&2
  exit 1
}
grep -Eq '(^|[[:space:]])btop([[:space:]]|$)' "$package_log" || {
  printf 'The package manager was not called for btop after htop failed\n' >&2
  cat "$package_log" >&2
  exit 1
}

printf '%s\n' "Container smoke test passed for $expected_distro"
CONTAINER_TEST
}

run_container_test "${DEBIAN_IMAGE:-public.ecr.aws/docker/library/debian:13}" debian
run_container_test "${FEDORA_IMAGE:-public.ecr.aws/docker/library/fedora:45}" fedora

printf '\nAll container smoke tests passed.\n'
