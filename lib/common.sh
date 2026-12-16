#!/usr/bin/env bash
# shellcheck disable=SC1090,SC1091,SC2016,SC2034,SC2329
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
# Detection never exits here, so --help and --list work on any distribution.
# Commands that change the system call require_platform first.
OS_RELEASE_FILE="${OS_RELEASE_FILE:-/etc/os-release}"
PM=""
PLATFORM_ERROR=""

if [ -r "$OS_RELEASE_FILE" ]; then
  . "$OS_RELEASE_FILE"
  case " ${ID:-} ${ID_LIKE:-} " in
    *" debian "*|*" ubuntu "*)           PM=apt ;;
    *" fedora "*|*" rhel "*|*" centos "*) PM=dnf ;;
    *) PLATFORM_ERROR="Unsupported distribution: ${PRETTY_NAME:-unknown}" ;;
  esac
else
  PLATFORM_ERROR="$OS_RELEASE_FILE not found; unable to identify the distribution"
fi

# ---------- sudo ----------
SUDO=()
SUDO_MISSING=0
if [ "$(id -u)" -ne 0 ]; then
  if have sudo; then
    SUDO=(sudo)
  else
    SUDO_MISSING=1
  fi
fi

# require_platform: stop unless the distribution is supported and sudo works.
require_platform() {
  [ -z "$PLATFORM_ERROR" ] || die "$PLATFORM_ERROR"
  [ "$SUDO_MISSING" != 1 ] || die "sudo is not installed and you are not root"
}

# ---------- Architecture ----------
get_arch() {
  case "$(uname -m)" in
    x86_64)  echo amd64 ;;
    aarch64) echo arm64 ;;
    *) die "Unsupported architecture: $(uname -m)" ;;
  esac
}

# ---------- Cross-tool markers ----------
# The directory is created on first use and removed by cleanup_state when this
# process created the name itself (a caller-supplied _STATE_DIR is left alone).
if [ -z "${_STATE_DIR:-}" ]; then
  _STATE_DIR="${TMPDIR:-/tmp}/my-setup-state.$$"
  _STATE_DIR_OWNED=1
fi
done_once() { [ -e "$_STATE_DIR/$1" ]; }
mark_done() { mkdir -p "$_STATE_DIR" && : > "$_STATE_DIR/$1"; }
cleanup_state() {
  if [ "${_STATE_DIR_OWNED:-0}" = 1 ]; then rm -rf "$_STATE_DIR"; fi
  return 0
}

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

verify_sha256() {
  local expected="$1" file="$2" label="${3:-$2}"

  if ! [[ "$expected" =~ ^[[:xdigit:]]{64}$ ]]; then
    warn "$label has an invalid SHA-256 checksum"
    return 1
  fi
  if ! have sha256sum; then
    warn "sha256sum is required to verify $label"
    return 1
  fi
  if ! printf '%s  %s\n' "$expected" "$file" | sha256sum --check --status; then
    warn "$label checksum verification failed"
    return 1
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

github_asset_info_from_release() {
  local release="$1" pattern="$2" asset_info url checksum

  asset_info="$(printf '%s\n' "$release" | awk -v pattern="$pattern" '
    function brace_delta(text, i, char, in_string, escaped, delta) {
      in_string=0
      escaped=0
      delta=0
      for (i=1; i<=length(text); i++) {
        char=substr(text, i, 1)
        if (escaped) {
          escaped=0
          continue
        }
        if (char == "\\" && in_string) {
          escaped=1
          continue
        }
        if (char == "\"") {
          in_string=!in_string
        } else if (!in_string && char == "{") {
          delta++
        } else if (!in_string && char == "}") {
          delta--
        }
      }
      return delta
    }
    /"assets"[[:space:]]*:[[:space:]]*\[/ { in_assets=1; next }
    in_assets && /^[[:space:]]*\][,]?[[:space:]]*$/ { exit }
    in_assets {
      if (depth == 1 && /"digest"[[:space:]]*:/) {
        value=$0
        if (value ~ /"digest"[[:space:]]*:[[:space:]]*null/) {
          checksum=""
        } else {
          sub(/^.*"digest"[[:space:]]*:[[:space:]]*"/, "", value)
          sub(/".*$/, "", value)
          checksum=value
        }
      }
      if (depth == 1 && /"browser_download_url"[[:space:]]*:/) {
        value=$0
        sub(/^.*"browser_download_url"[[:space:]]*:[[:space:]]*"/, "", value)
        sub(/".*$/, "", value)
        url=value
      }
      depth+=brace_delta($0)
      if (depth == 0 && url ~ pattern) {
        print url "\t" checksum
        found=1
        exit
      }
      if (depth == 0) {
        url=""
        checksum=""
      }
    }
    END { if (!found) exit 1 }
  ')"
  if [ -z "$asset_info" ]; then
    warn "No release asset matching '$pattern' was found"
    return 1
  fi

  IFS=$'\t' read -r url checksum <<< "$asset_info"
  if ! [[ "$checksum" =~ ^sha256:[[:xdigit:]]{64}$ ]]; then
    warn "The release asset for $url does not provide a valid SHA-256 digest"
    return 1
  fi
  printf '%s\t%s\n' "$url" "${checksum#sha256:}"
}

github_release_asset_info() {
  local repository="$1" release_ref="$2" pattern="$3" release
  have curl || { warn "curl is required to fetch GitHub release metadata"; return 1; }
  have sha256sum || { warn "sha256sum is required to verify GitHub release assets"; return 1; }
  # Set GITHUB_TOKEN to avoid the unauthenticated rate limit (60 requests/hour).
  local auth=()
  [ -z "${GITHUB_TOKEN:-}" ] || auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  release="$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$repository/releases/$release_ref")" || {
    warn "Failed to fetch release metadata ($release_ref) for $repository (HTTP 403 usually means the GitHub API rate limit; set GITHUB_TOKEN and retry)"
    return 1
  }
  github_asset_info_from_release "$release" "$pattern" || {
    warn "Unable to select a checksummed release asset from $repository"
    return 1
  }
}

github_latest_asset_info() {
  github_release_asset_info "$1" latest "$2"
}

github_install_binary() {
  local tool="$1" repository="$2" pattern="$3" binary="$4"
  local archive_member="${5:-}" asset_info url checksum tmp asset binary_path

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  if [ -n "$archive_member" ]; then
    have tar || pkg_install tar
  fi

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s release asset from %s and verify its SHA-256 digest\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  asset_info="$(github_latest_asset_info "$repository" "$pattern")" || return 1
  IFS=$'\t' read -r url checksum <<< "$asset_info"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  asset="$tmp/${url##*/}"

  run curl -fsSL -o "$asset" "$url"
  verify_sha256 "$checksum" "$asset" "$tool" || return 1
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
  local tool="$1" repository="$2" pattern="$3" asset_info url checksum tmp package

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s package from %s and verify its SHA-256 digest\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install package with %s\n' "$PM"
    return 0
  fi

  asset_info="$(github_latest_asset_info "$repository" "$pattern")" || return 1
  IFS=$'\t' read -r url checksum <<< "$asset_info"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  package="$tmp/${url##*/}"

  run curl -fsSL -o "$package" "$url"
  verify_sha256 "$checksum" "$package" "$tool" || return 1
  if [ "$PM" = apt ]; then
    pkg_update
    run "${SUDO[@]}" apt-get install -y "$package"
  else
    run "${SUDO[@]}" dnf install -y "$package"
  fi
}

# Install from a pinned URL + SHA-256, for upstream releases that publish no
# GitHub asset digest (so github_install_* cannot verify them).
# pinned_install_binary <tool> <url> <sha256> <binary> [archive-member]
pinned_install_binary() {
  local tool="$1" url="$2" checksum="$3" binary="$4" archive_member="${5:-}"
  local tmp asset binary_path

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  [ -z "$archive_member" ] || have tar || pkg_install tar

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s and verify its pinned SHA-256 checksum\n' "$url"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  asset="$tmp/${url##*/}"
  run curl -fsSL -o "$asset" "$url"
  verify_sha256 "$checksum" "$asset" "$tool" || return 1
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

# pinned_install_package <tool> <url> <sha256>
pinned_install_package() {
  local tool="$1" url="$2" checksum="$3" tmp package

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s and verify its pinned SHA-256 checksum\n' "$url"
    printf '\033[0;36m[dry-run]\033[0m install package with %s\n' "$PM"
    return 0
  fi

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  package="$tmp/${url##*/}"
  run curl -fsSL -o "$package" "$url"
  verify_sha256 "$checksum" "$package" "$tool" || return 1
  if [ "$PM" = apt ]; then
    pkg_update
    run "${SUDO[@]}" apt-get install -y "$package"
  else
    run "${SUDO[@]}" dnf install -y "$package"
  fi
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

# ---------- Shell rc files ----------
LOCAL_BIN_PATH_LINE='export PATH="$HOME/.local/bin:$PATH"'

# add_to_rc_file <rc> <line> [marker]: append a line to one shell rc file.
# Skips missing files (never creates them), files that already contain the
# marker, and symlinks (for example rc files managed by the dotfiles tool):
# for a symlink the user is told which line to add to the dotfiles themselves.
add_to_rc_file() {
  local rc="$1" line="$2" marker="${3:-}"
  if [ -L "$rc" ]; then
    warn "$rc is a symlink (managed by dotfiles?) and was not changed; add this line to it yourself: $line"
    return 0
  fi
  [ -f "$rc" ] || return 0
  if [ -n "$marker" ] && grep -qs -- "$marker" "$rc"; then
    return 0
  fi
  append_once "$rc" "$line"
}

# add_to_shell_rc <line> [marker]: add_to_rc_file for ~/.zshrc and ~/.bashrc.
add_to_shell_rc() {
  add_to_rc_file "$HOME/.zshrc" "$@"
  add_to_rc_file "$HOME/.bashrc" "$@"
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
