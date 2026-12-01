#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/buf.sh

register buf "Buf Protocol Buffers toolchain"

install_buf() {
  if [ "${FORCE:-0}" != 1 ] && have buf; then
    ok "Buf is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  local asset arch tmp
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=aarch64 ;;
  esac
  asset="buf-Linux-${arch}"

  log "Installing Buf for ${arch}"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s from the latest Buf release\n' "$asset"
    printf '\033[0;36m[dry-run]\033[0m install Buf to /usr/local/bin/buf\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    run curl -fsSL -o "$tmp/buf" \
      "https://github.com/bufbuild/buf/releases/latest/download/${asset}"
    run chmod 0755 "$tmp/buf"
    run "${SUDO[@]}" install -m 0755 "$tmp/buf" /usr/local/bin/buf
  fi
}
