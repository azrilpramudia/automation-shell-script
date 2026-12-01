#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2329
# ---------- Mode ----------
DRY_RUN="${DRY_RUN:-0}"

# ---------- Output ----------
log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m OK\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERR\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- Helper ----------
have() { command -v "$1" >/dev/null 2>&1; }

run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m %s\n' "$*"
  else
    "$@"
  fi
}

# ---------- Distribution detection ----------
[ -r /etc/os-release ] || die "/etc/os-release not found; unable to identify the distribution"

. /etc/os-release

case " ${ID:-} ${ID_LIKE:-} " in
  *" debian "*|*" ubuntu "*)           PM=apt ;;
  *" fedora "*|*" rhel "*|*" centos "*) PM=dnf ;;
  *) die "Unsupported distribution: ${PRETTY_NAME:-unknown}" ;;
esac

# ---------- sudo ----------
SUDO=()
if [ "$(id -u)" -ne 0 ]; then
  have sudo || die "sudo is not installed and you are not root"
  SUDO=(sudo)
fi

# ---------- Architecture ----------
get_arch() {
  case "$(uname -m)" in
    x86_64)  echo amd64 ;;
    aarch64) echo arm64 ;;
    *) die "Unsupported architecture: $(uname -m)" ;;
  esac
}

# ---------- Cross-tool markers ----------
_STATE_DIR="${_STATE_DIR:-${TMPDIR:-/tmp}/my-setup-state.$$}"
mkdir -p "$_STATE_DIR"
done_once() { [ -e "$_STATE_DIR/$1" ]; }
mark_done() { : > "$_STATE_DIR/$1"; }

pkg_update() {
  [ "$PM" = apt ] || return 0
  done_once apt-updated && return 0
  run "${SUDO[@]}" apt-get update
  mark_done apt-updated
}
pkg_refresh() { rm -f "$_STATE_DIR/apt-updated"; }

pkg_install() {
  if [ "$PM" = apt ]; then
    pkg_update
    run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
  else
    run "${SUDO[@]}" dnf install -y "$@"
  fi
}

go_tool_install() {
  local go_bin
  if [ -x /usr/local/go/bin/go ]; then
    go_bin=/usr/local/go/bin/go
  elif have go; then
    go_bin="$(command -v go)"
  elif [ "$DRY_RUN" = 1 ]; then
    go_bin=go
  else
    warn "Go is required to install this tool"
    return 1
  fi
  run "$go_bin" install "$@"
}

github_latest_asset() {
  local repository="$1" pattern="$2" release url
  have curl || pkg_install curl
  release="$(curl -fsSL "https://api.github.com/repos/$repository/releases/latest")" || {
    warn "Failed to fetch the latest release metadata for $repository"
    return 1
  }
  url="$(printf '%s\n' "$release" |
    sed -nE 's/^[[:space:]]*"browser_download_url":[[:space:]]*"([^"]+)".*/\1/p' |
    grep -E "$pattern" |
    sed -n '1p')" || true
  [ -n "$url" ] || {
    warn "No release asset matching '$pattern' was found for $repository"
    return 1
  }
  printf '%s\n' "$url"
}

github_install_binary() {
  local tool="$1" repository="$2" pattern="$3" binary="$4"
  local archive_member="${5:-}" url tmp asset binary_path

  have curl || pkg_install curl
  if [ -n "$archive_member" ]; then
    have tar || pkg_install tar
  fi

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s release asset from %s\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  url="$(github_latest_asset "$repository" "$pattern")" || return 1
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  asset="$tmp/${url##*/}"

  run curl -fsSL -o "$asset" "$url"
  if [ -n "$archive_member" ]; then
    run tar -xzf "$asset" -C "$tmp" "$archive_member"
    binary_path="$tmp/$archive_member"
  else
    binary_path="$asset"
  fi

  [ -f "$binary_path" ] || {
    warn "The release asset for $tool did not contain the expected binary"
    return 1
  }
  run "${SUDO[@]}" install -m 0755 "$binary_path" "/usr/local/bin/$binary"
}

github_install_package() {
  local tool="$1" repository="$2" pattern="$3" url tmp package

  have curl || pkg_install curl
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s package from %s\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install package with %s\n' "$PM"
    return 0
  fi

  url="$(github_latest_asset "$repository" "$pattern")" || return 1
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  package="$tmp/${url##*/}"

  run curl -fsSL -o "$package" "$url"
  if [ "$PM" = apt ]; then
    pkg_update
    run "${SUDO[@]}" apt-get install -y "$package"
  else
    run "${SUDO[@]}" dnf install -y "$package"
  fi
}

url_install_binary() {
  local tool="$1" url="$2" binary="$3" tmp

  have curl || pkg_install curl
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s from %s\n' "$tool" "$url"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/$binary" "$url"
  run chmod 0755 "$tmp/$binary"
  run "${SUDO[@]}" install -m 0755 "$tmp/$binary" "/usr/local/bin/$binary"
}

# ---------- Tool registration ----------
TOOLS=()
declare -A DESC
register() {
  TOOLS+=("$1")
  DESC["$1"]="$2"
}
# ---------- Append a line to a file only if it is not already present ----------
append_once() {
  local file="$1" line="$2"
  if [ -f "$file" ] && grep -qxF -- "$line" "$file"; then
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m append to %s: %s\n' "$file" "$line"
    return 0
  fi
  printf '%s\n' "$line" >> "$file"
}

# ---------- Write a root-owned file from stdin ----------
write_root_file() {
  local path="$1"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m write file %s:\n' "$path"
    sed 's/^/    | /'
    return 0
  fi
  "${SUDO[@]}" tee "$path" >/dev/null
}

# ---------- Flatpak ----------
flatpak_setup() {
  done_once flatpak-ready && return 0
  have flatpak || pkg_install flatpak
  run "${SUDO[@]}" flatpak remote-add --system --if-not-exists flathub \
      https://dl.flathub.org/repo/flathub.flatpakrepo
  mark_done flatpak-ready
}

# flatpak_app <app-id>: install one application from Flathub (idempotent)
flatpak_app() {
  local id="$1"
  if [ "${FORCE:-0}" != 1 ] && have flatpak && flatpak info "$id" >/dev/null 2>&1; then
    ok "$id is already installed; skipping"
    return 0
  fi
  flatpak_setup
  log "Installing $id (Flatpak)"
  run "${SUDO[@]}" flatpak install --system -y --noninteractive flathub "$id"
}

# ---------- Idempotent symlinks with backups ----------
# Use one backup directory per install.sh run.
BACKUP_DIR="${BACKUP_DIR:-$HOME/.my-setup-backup/$(date +%Y%m%d-%H%M%S)}"

# link_file <source> <destination>: create a destination -> source symlink.
# Skip correct links; move any other existing file or directory to BACKUP_DIR.
link_file() {
  local src="$1" dst="$2" rel
  [ -e "$src" ] || { warn "Source does not exist: $src"; return 1; }

  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
    ok "Link is already correct: $dst"
    return 0
  fi

  run mkdir -p "$(dirname "$dst")"

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    rel="${dst#"$HOME"/}"
    rel="${rel#/}"
    run mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    run mv "$dst" "$BACKUP_DIR/$rel"
    log "Backed up: $dst -> $BACKUP_DIR/$rel"
  fi

  run ln -s "$src" "$dst"
  ok "Linked: $dst -> $src"
}
