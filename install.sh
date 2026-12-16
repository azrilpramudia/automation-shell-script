#!/usr/bin/env bash
# shellcheck disable=SC1090,SC1091

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/common.sh"
trap cleanup_state EXIT

shopt -s globstar
for f in "$ROOT"/tools/**/*.sh; do
  [ -e "$f" ] || continue
  source "$f"
done
shopt -u globstar

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

  (no options)         interactive checklist menu
  --only a,b,c         install selected tools without the menu
  --profile NAME       install all tools in profiles/NAME.txt
  --all                install all tools
  --list               list available tools and exit
  --dry-run            print commands without running them
  -h, --help           show this help
EOF
}

list_tools() {
  local t
  for t in "${TOOLS[@]}"; do
    printf '%-22s %s\n' "$t" "${DESC[$t]}"
  done
}

choose_tools() {
  have whiptail || { warn "whiptail not found (Debian: whiptail, Fedora: newt)"; return 1; }
  local args=() t
  for t in "${TOOLS[@]}"; do
    args+=("$t" "${DESC[$t]}" OFF)
  done
  whiptail --title "my-setup" --separate-output \
    --checklist "Space = select, Enter = continue" 24 78 14 \
    "${args[@]}" 3>&1 1>&2 2>&3
}

# ---------- Read options ----------
MODE=menu
ONLY=""
PROFILE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --all)      MODE=all ;;
    --only)     [ -n "${2:-}" ] || die "--only requires a tool list (for example: --only go,docker)"
                MODE=only; ONLY="$2"; shift ;;
    --profile)  [ -n "${2:-}" ] || die "--profile requires a profile name"
                MODE=profile; PROFILE="$2"; shift ;;
    --list)     MODE=list ;;
    --dry-run)  DRY_RUN=1 ;;
    -h|--help)  usage; exit 0 ;;
    *)          die "Unknown option: $1 (try --help)" ;;
  esac
  shift
done

# Everything except --list changes the system, so check the platform first.
[ "$MODE" = list ] || require_platform

# ---------- Select tools to install ----------
SELECTED=()
case "$MODE" in
  list)    list_tools; exit 0 ;;
  all)     SELECTED=("${TOOLS[@]}") ;;
  only)    IFS=, read -ra SELECTED <<< "$ONLY" ;;
  profile)
    [ -r "$ROOT/profiles/$PROFILE.txt" ] || die "Profile not found: $PROFILE"
    mapfile -t SELECTED < <(grep -vE '^[[:space:]]*(#|$)' "$ROOT/profiles/$PROFILE.txt")
    ;;
  menu)    mapfile -t SELECTED < <(choose_tools) ;;
esac

# Trim spaces and drop empty names (for example: --only "go, docker").
CLEAN=()
for t in "${SELECTED[@]+"${SELECTED[@]}"}"; do
  t="${t//[[:space:]]/}"
  [ -z "$t" ] || CLEAN+=("$t")
done
SELECTED=("${CLEAN[@]+"${CLEAN[@]}"}")

# dotfiles replaces ~/.zshrc and ~/.bashrc with symlinks, so it must run first;
# otherwise lines other tools append to those files would be moved to the backup.
if printf '%s\n' "${SELECTED[@]+"${SELECTED[@]}"}" | grep -qx dotfiles; then
  REST=()
  for t in "${SELECTED[@]}"; do
    [ "$t" = dotfiles ] || REST+=("$t")
  done
  SELECTED=(dotfiles "${REST[@]+"${REST[@]}"}")
fi

if [ ${#SELECTED[@]} -eq 0 ]; then
  warn "No tools selected."
  exit 0
fi

log "Distribution: ${PRETTY_NAME:-unknown} (${PM})"
if [ "$DRY_RUN" = 1 ]; then
  log "Dry-run mode: no commands will be executed"
elif [ ${#SUDO[@]} -gt 0 ]; then
  log "Requesting sudo access once at startup"
  "${SUDO[@]}" -v || die "Failed to obtain sudo access"
fi


# ---------- Run selected tools ----------
DONE=()
FAILED=()
for t in "${SELECTED[@]}"; do
  fn="install_${t//-/_}"
  if ! declare -F "$fn" >/dev/null; then
    warn "Unknown tool: $t"
    FAILED+=("$t")
    continue
  fi

  log "[$t]"

  ( set -e; "$fn" )
  rc=$?
  if [ "$rc" -eq 0 ]; then
    DONE+=("$t")
  else
    warn "Failed: $t"
    FAILED+=("$t")
  fi
done

# ---------- Summary ----------
echo
log "Summary"
if [ ${#DONE[@]} -gt 0 ]; then
  ok "Installed or already present: ${DONE[*]}"
fi
if [ ${#FAILED[@]} -gt 0 ]; then
  warn "Failed: ${FAILED[*]}"
  exit 1
fi
