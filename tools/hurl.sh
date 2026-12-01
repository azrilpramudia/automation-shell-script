#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/hurl.sh

register hurl "Hurl: file-based HTTP testing"

install_hurl() {
  if [ "${FORCE:-0}" != 1 ] && have hurl; then
    ok "Hurl is already installed; skipping"
    return 0
  fi

  local arch pattern package tmp url
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    case "$arch" in
      amd64) pattern='_amd64\.deb$' ;;
      arm64) pattern='_arm64\.deb$' ;;
    esac
  else
    case "$arch" in
      amd64) pattern='\.x86_64\.rpm$' ;;
      arm64) pattern='\.aarch64\.rpm$' ;;
    esac
  fi

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest Hurl %s package for %s\n' "$PM" "$arch"
    return 0
  fi

  url="$(github_latest_asset Orange-OpenSource/hurl "$pattern")" || return 1
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  package="$tmp/${url##*/}"

  run curl -fsSL -o "$package" "$url"
  if [ "$PM" = apt ]; then
    run "${SUDO[@]}" apt-get install -y "$package"
  else
    run "${SUDO[@]}" dnf install -y "$package"
  fi
}
