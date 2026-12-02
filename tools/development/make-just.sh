#!/usr/bin/env bash
# shellcheck disable=SC2329
register make "GNU make task runner"
register just "Just command runner"

install_make() {
  if [ "${FORCE:-0}" != 1 ] && have make; then
    ok "make is already installed; skipping"
    return 0
  fi

  pkg_install make
}

install_just() {
  if [ "${FORCE:-0}" != 1 ] && have just; then
    ok "just is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  have tar || pkg_install tar
  local arch pattern tmp asset_info url checksum
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=aarch64 ;;
  esac
  pattern="just-[0-9].*-${arch}-unknown-linux-musl\.tar\.gz$"

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and verify the latest just release for %s\n' "$arch"
    return 0
  fi

  asset_info="$(github_latest_asset_info casey/just "$pattern")" || return 1
  IFS=$'\t' read -r url checksum <<< "$asset_info"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/just.tar.gz" "$url"
  verify_sha256 "$checksum" "$tmp/just.tar.gz" just || return 1
  run tar -xzf "$tmp/just.tar.gz" -C "$tmp" just
  run "${SUDO[@]}" install -m 0755 "$tmp/just" /usr/local/bin/just
}
