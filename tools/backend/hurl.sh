#!/usr/bin/env bash
# shellcheck disable=SC2329
register hurl "Hurl: file-based HTTP testing"

# Hurl publishes .deb packages but no .rpm, so on dnf systems install the
# official release tarball (hurl and hurlfmt) into /usr/local/bin.
_hurl_install_tarball() {
  local arch triple pattern tmp asset_info url checksum binary path
  arch="$(get_arch)"
  case "$arch" in
    amd64) triple=x86_64-unknown-linux-gnu ;;
    arm64) triple=aarch64-unknown-linux-gnu ;;
  esac
  pattern="hurl-[0-9].*-${triple}\\.tar\\.gz\$"

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  have tar || pkg_install tar

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest Hurl release tarball for %s and verify its SHA-256 digest\n' "$arch"
    printf '\033[0;36m[dry-run]\033[0m install hurl and hurlfmt to /usr/local/bin\n'
    return 0
  fi

  asset_info="$(github_latest_asset_info Orange-OpenSource/hurl "$pattern")" || return 1
  IFS=$'\t' read -r url checksum <<< "$asset_info"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/hurl.tar.gz" "$url"
  verify_sha256 "$checksum" "$tmp/hurl.tar.gz" Hurl || return 1
  run tar -xzf "$tmp/hurl.tar.gz" -C "$tmp"
  for binary in hurl hurlfmt; do
    path="$(find "$tmp" -path "*/bin/$binary" -type f -print -quit)"
    [ -n "$path" ] || {
      warn "The Hurl release did not contain the expected $binary binary"
      return 1
    }
    run "${SUDO[@]}" install -m 0755 "$path" "/usr/local/bin/$binary"
  done
}

install_hurl() {
  if [ "${FORCE:-0}" != 1 ] && have hurl; then
    ok "Hurl is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    local pattern
    case "$(get_arch)" in
      amd64) pattern='_amd64\.deb$' ;;
      arm64) pattern='_arm64\.deb$' ;;
    esac
    github_install_package Hurl Orange-OpenSource/hurl "$pattern"
  else
    _hurl_install_tarball
  fi
}
