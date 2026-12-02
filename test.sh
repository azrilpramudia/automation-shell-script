#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

usage() {
  cat <<'EOF'
Usage: ./test.sh

Run syntax, CLI, profile, package-installation, and idempotency smoke tests in
disposable Debian 13 and Fedora containers. Requires Docker or Podman.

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
dry_run_output="$(./install.sh --dry-run --only jq)"
grep -Fq '[dry-run]' <<< "$dry_run_output" || {
  printf 'Expected dry-run output was not produced\n' >&2
  exit 1
}
./install.sh --dry-run --only go,neovim,kubectl,helm >/dev/null

printf '%s\n' "Checking checksum verification helpers"
source lib/common.sh
checksum_test_dir="$(mktemp -d)"
trap 'rm -rf "$checksum_test_dir"' EXIT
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
repeat_output="$(./install.sh --only jq)"
grep -Fq 'already installed' <<< "$repeat_output" || {
  printf 'Second install did not skip the already installed tool\n' >&2
  exit 1
}

printf '%s\n' "Container smoke test passed for $expected_distro"
CONTAINER_TEST
}

run_container_test debian:13 debian
run_container_test fedora:latest fedora

printf '\nAll container smoke tests passed.\n'