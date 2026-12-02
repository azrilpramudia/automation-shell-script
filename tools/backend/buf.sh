#!/usr/bin/env bash
# shellcheck disable=SC2329
register buf "Buf Protocol Buffers toolchain"

install_buf() {
  if [ "${FORCE:-0}" != 1 ] && have buf; then
    ok "Buf is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  local asset arch tmp asset_info url checksum
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=aarch64 ;;
  esac
  asset="buf-Linux-${arch}"

  log "Installing Buf for ${arch}"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and verify %s from the latest Buf release\n' "$asset"
    printf '\033[0;36m[dry-run]\033[0m install Buf to /usr/local/bin/buf\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    asset_info="$(github_latest_asset_info bufbuild/buf "${asset}$")" || return 1
    IFS=$'\t' read -r url checksum <<< "$asset_info"
    run curl -fsSL -o "$tmp/buf" "$url"
    verify_sha256 "$checksum" "$tmp/buf" Buf || return 1
    run chmod 0755 "$tmp/buf"
    run "${SUDO[@]}" install -m 0755 "$tmp/buf" /usr/local/bin/buf
  fi
}
