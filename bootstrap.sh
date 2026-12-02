#!/usr/bin/env bash

set -Eeuo pipefail

usage() {
  cat <<'EOF'
Usage: bootstrap.sh [install options]

Install the prerequisites, clone or update this repository, then pass any
remaining options to install.sh (for example: --profile backend or --only go).

Environment:
  MY_SETUP_REPO_URL  Repository URL to clone
  MY_SETUP_DIR       Checkout directory
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

REPO_URL="${MY_SETUP_REPO_URL:-https://github.com/azrilpramudia/automation-shell-script.git}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
REPO_DIR="${MY_SETUP_DIR:-$DATA_HOME/automation-shell-script}"

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '==> %s\n' "$*"
}

[[ -r /etc/os-release ]] || die "/etc/os-release not found; unable to identify the distribution"
# shellcheck disable=SC1091
. /etc/os-release

case " ${ID:-} ${ID_LIKE:-} " in
  *" debian "*|*" ubuntu "*) PACKAGE_MANAGER=apt ;;
  *" fedora "*|*" rhel "*|*" centos "*) PACKAGE_MANAGER=dnf ;;
  *) die "Unsupported distribution: ${PRETTY_NAME:-unknown}" ;;
esac

SUDO=()
if [[ "$(id -u)" -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || die "sudo is required to install prerequisites"
  SUDO=(sudo)
  log "Requesting sudo access to install prerequisites"
  sudo -v || die "Failed to obtain sudo access"
fi

as_root() {
  if [[ "${#SUDO[@]}" -gt 0 ]]; then
    "${SUDO[@]}" "$@"
  else
    "$@"
  fi
}

log "Installing prerequisite packages"
if [[ "$PACKAGE_MANAGER" == apt ]]; then
  command -v apt-get >/dev/null 2>&1 || die "apt-get is not available"
  as_root apt-get update
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    ca-certificates curl git whiptail
else
  command -v dnf >/dev/null 2>&1 || die "dnf is not available"
  as_root dnf install -y ca-certificates curl git newt
fi

SCRIPT_DIR=""
if [[ -f "${BASH_SOURCE[0]}" ]]; then
  candidate_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
  if [[ -f "$candidate_dir/install.sh" ]]; then
    SCRIPT_DIR="$candidate_dir"
  fi
fi

if [[ -n "$SCRIPT_DIR" ]]; then
  REPO_DIR="$SCRIPT_DIR"
elif [[ -d "$REPO_DIR/.git" ]]; then
  if [[ -n "$(git -C "$REPO_DIR" status --porcelain)" ]]; then
    die "Local changes found in $REPO_DIR; refusing to update it"
  fi
  log "Updating repository in $REPO_DIR"
  git -C "$REPO_DIR" pull --ff-only
elif [[ -e "$REPO_DIR" ]]; then
  die "$REPO_DIR exists but is not a Git repository; set MY_SETUP_DIR to another path"
else
  log "Cloning $REPO_URL into $REPO_DIR"
  mkdir -p "$(dirname -- "$REPO_DIR")"
  git clone -- "$REPO_URL" "$REPO_DIR"
fi

[[ -f "$REPO_DIR/install.sh" ]] || die "install.sh was not found in $REPO_DIR"
log "Starting installer"
exec bash "$REPO_DIR/install.sh" "$@"