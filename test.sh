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

printf '%s\n' "Installing jq through the installer"
./install.sh --only jq
command -v jq >/dev/null
jq --version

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