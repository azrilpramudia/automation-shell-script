#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034
# lib/common.sh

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

# ---------- Deteksi distro ----------
[ -r /etc/os-release ] || die "/etc/os-release tidak ditemukan, distro tidak dikenali"

. /etc/os-release

case " ${ID:-} ${ID_LIKE:-} " in
  *" debian "*|*" ubuntu "*)           PM=apt ;;
  *" fedora "*|*" rhel "*|*" centos "*) PM=dnf ;;
  *) die "Distro tidak didukung: ${PRETTY_NAME:-unknown}" ;;
esac

# ---------- sudo ----------
SUDO=()
if [ "$(id -u)" -ne 0 ]; then
  have sudo || die "sudo tidak ditemukan dan kamu bukan root"
  SUDO=(sudo)
fi

# ---------- Arsitektur ----------
get_arch() {
  case "$(uname -m)" in
    x86_64)  echo amd64 ;;
    aarch64) echo arm64 ;;
    *) die "Arsitektur tidak didukung: $(uname -m)" ;;
  esac
}

# ---------- Penanda lintas-tool ----------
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

# ---------- Registrasi tool ----------
TOOLS=()
declare -A DESC
register() {
  TOOLS+=("$1")
  DESC["$1"]="$2"
}
# ---------- Tulis baris ke file hanya jika belum ada ----------
append_once() {
  local file="$1" line="$2"
  if [ -f "$file" ] && grep -qxF -- "$line" "$file"; then
    return 0
  fi
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m tambah ke %s: %s\n' "$file" "$line"
    return 0
  fi
  printf '%s\n' "$line" >> "$file"
}

# ---------- Tulis file milik root dari stdin ----------
write_root_file() {
  local path="$1"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m tulis file %s:\n' "$path"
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

# flatpak_app <app-id>: pasang satu aplikasi dari Flathub (idempotent)
flatpak_app() {
  local id="$1"
  if [ "${FORCE:-0}" != 1 ] && have flatpak && flatpak info "$id" >/dev/null 2>&1; then
    ok "$id sudah ada, dilewati"
    return 0
  fi
  flatpak_setup
  log "Memasang $id (Flatpak)"
  run "${SUDO[@]}" flatpak install --system -y --noninteractive flathub "$id"
}

# ---------- Symlink idempotent dengan backup ----------
# Satu folder backup per eksekusi install.sh
BACKUP_DIR="${BACKUP_DIR:-$HOME/.my-setup-backup/$(date +%Y%m%d-%H%M%S)}"

# link_file <sumber> <tujuan>: buat symlink tujuan -> sumber.
# Sudah benar = dilewati. Sudah ada file/folder lain = dipindah ke BACKUP_DIR.
link_file() {
  local src="$1" dst="$2" rel
  [ -e "$src" ] || { warn "Sumber tidak ada: $src"; return 1; }

  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
    ok "link sudah benar: $dst"
    return 0
  fi

  run mkdir -p "$(dirname "$dst")"

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    rel="${dst#"$HOME"/}"
    rel="${rel#/}"
    run mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    run mv "$dst" "$BACKUP_DIR/$rel"
    log "Backup: $dst -> $BACKUP_DIR/$rel"
  fi

  run ln -s "$src" "$dst"
  ok "link: $dst -> $src"
}

  run mkdir -p "$(dirname "$dst")" || return 1
    run mkdir -p "$BACKUP_DIR/$(dirname "$rel")" || return 1
    run mv "$dst" "$BACKUP_DIR/$rel" || return 1
  run ln -s "$src" "$dst" || return 1