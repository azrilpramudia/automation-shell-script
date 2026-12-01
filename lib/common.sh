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

# ---------- Paket ----------
_PKG_UPDATED=0
pkg_update() {
  [ "$PM" = apt ] || return 0
  [ "$_PKG_UPDATED" = 1 ] && return 0
  run "${SUDO[@]}" apt-get update
  _PKG_UPDATED=1
}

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
