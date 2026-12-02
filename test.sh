#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

usage() {
  cat <<'EOF'
Usage: ./test.sh

Run syntax, CLI, profile, package-installation, dry-run, idempotency, and
failure-handling smoke tests in disposable Debian 13 and Fedora 45 containers.
Requires Docker or Podman.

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
  "$RUNTIME" run --rm -i \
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

printf '%s\n' "Checking dry-run mode"
test_tmp_dir="$(mktemp -d)"
trap 'rm -rf "$test_tmp_dir"' EXIT

system_snapshot() {
  local root
  for root in /etc /usr/local /usr/lib/sysimage /var/lib "$HOME"; do
    [[ -e "$root" ]] || continue
    find "$root" -xdev -printf '%y %m %u %g %s %T@ %C@ %p %l\n'
    find "$root" -xdev -type f -exec sha256sum {} +
  done | LC_ALL=C sort
}

system_snapshot > "$test_tmp_dir/system-before"
dry_run_output="$(./install.sh --dry-run --only jq,dotfiles,go,neovim,kubectl,helm,docker,winbox)"
grep -Fq '[dry-run]' <<< "$dry_run_output" || {
  printf 'Expected dry-run output was not produced\n' >&2
  exit 1
}
system_snapshot > "$test_tmp_dir/system-after"
before_hash="$(sha256sum "$test_tmp_dir/system-before" | awk '{print $1}')"
after_hash="$(sha256sum "$test_tmp_dir/system-after" | awk '{print $1}')"
if [[ "$before_hash" != "$after_hash" ]]; then
  printf 'Dry-run changed files in system configuration, package database, local binaries, or HOME\n' >&2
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

printf '%s\n' "Installing jq through the installer"
./install.sh --only jq
command -v jq >/dev/null
jq --version

printf '%s\n' "Installing yq and verifying the GitHub release digest"
./install.sh --only yq
command -v yq >/dev/null
yq --version

printf '%s\n' "Checking idempotent repeat"
repeat_output="$(./install.sh --only jq,yq)"
grep -Fq 'jq is already installed; skipping' <<< "$repeat_output" || {
  printf 'Second install did not skip jq\n' >&2
  exit 1
}
grep -Fq 'yq is already installed; skipping' <<< "$repeat_output" || {
  printf 'Second install did not skip yq\n' >&2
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

run_container_test debian:13 debian
run_container_test fedora:45 fedora

printf '\nAll container smoke tests passed.\n'
