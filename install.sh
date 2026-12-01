#!/usr/bin/env bash
# shellcheck disable=SC1090,SC1091

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/common.sh"

for f in "$ROOT"/tools/*.sh; do
  [ -e "$f" ] || continue
  source "$f"
done

usage() {
  cat <<'EOF'
Pemakaian: ./install.sh [opsi]

  (tanpa opsi)        menu checklist interaktif
  --only a,b,c        pasang tool tertentu tanpa menu
  --profile NAMA      pasang semua tool di profiles/NAMA.txt
  --all               pasang semua tool
  --list              tampilkan daftar tool lalu keluar
  --dry-run           hanya cetak perintah, tidak menjalankan apa pun
  -h, --help          bantuan ini
EOF
}

list_tools() {
  local t
  for t in "${TOOLS[@]}"; do
    printf '%-22s %s\n' "$t" "${DESC[$t]}"
  done
}

choose_tools() {
  have whiptail || { warn "whiptail tidak ditemukan (Debian: whiptail, Fedora: newt)"; return 1; }
  local args=() t
  for t in "${TOOLS[@]}"; do
    args+=("$t" "${DESC[$t]}" OFF)
  done
  whiptail --title "my-setup" --separate-output \
    --checklist "Spasi = pilih, Enter = lanjut" 24 78 14 \
    "${args[@]}" 3>&1 1>&2 2>&3
}

# ---------- Baca flag ----------
MODE=menu
ONLY=""
PROFILE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --all)      MODE=all ;;
    --only)     [ -n "${2:-}" ] || die "--only butuh daftar tool (contoh: --only go,docker)"
                MODE=only; ONLY="$2"; shift ;;
    --profile)  [ -n "${2:-}" ] || die "--profile butuh nama profile"
                MODE=profile; PROFILE="$2"; shift ;;
    --list)     MODE=list ;;
    --dry-run)  DRY_RUN=1 ;;
    -h|--help)  usage; exit 0 ;;
    *)          die "Opsi tidak dikenal: $1 (coba --help)" ;;
  esac
  shift
done

# ---------- Tentukan tool yang dipasang ----------
SELECTED=()
case "$MODE" in
  list)    list_tools; exit 0 ;;
  all)     SELECTED=("${TOOLS[@]}") ;;
  only)    IFS=, read -ra SELECTED <<< "$ONLY" ;;
  profile)
    [ -r "$ROOT/profiles/$PROFILE.txt" ] || die "Profile tidak ditemukan: $PROFILE"
    mapfile -t SELECTED < <(grep -vE '^[[:space:]]*(#|$)' "$ROOT/profiles/$PROFILE.txt")
    ;;
  menu)    mapfile -t SELECTED < <(choose_tools) ;;
esac

if [ ${#SELECTED[@]} -eq 0 ]; then
  warn "Tidak ada tool yang dipilih."
  exit 0
fi

log "Distro: ${PRETTY_NAME:-unknown} (${PM})"
if [ "$DRY_RUN" = 1 ]; then
  log "Mode dry-run: tidak ada yang benar-benar dijalankan"
elif [ ${#SUDO[@]} -gt 0 ]; then
  log "Meminta akses sudo sekali di awal"
  "${SUDO[@]}" -v || die "Gagal mendapatkan akses sudo"
fi

pkg_update  

# ---------- Jalankan ----------
DONE=()
FAILED=()
for t in "${SELECTED[@]}"; do
  fn="install_${t//-/_}"
  if ! declare -F "$fn" >/dev/null; then
    warn "Tool tidak dikenal: $t"
    FAILED+=("$t")
    continue
  fi

  log "[$t]"

  ( set -e; "$fn" )
  rc=$?
  if [ "$rc" -eq 0 ]; then
    DONE+=("$t")
  else
    warn "Gagal: $t"
    FAILED+=("$t")
  fi
done

# ---------- Ringkasan ----------
echo
log "Ringkasan"
if [ ${#DONE[@]} -gt 0 ]; then
  ok "Berhasil atau sudah ada: ${DONE[*]}"
fi
if [ ${#FAILED[@]} -gt 0 ]; then
  warn "Gagal: ${FAILED[*]}"
  exit 1
fi
