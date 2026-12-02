#!/usr/bin/env bash
# shellcheck disable=SC2329
register neovim "Neovim: terminal editor (official GitHub tarball)"

install_neovim() {
  if [ "${FORCE:-0}" != 1 ] && have nvim; then
    ok "Neovim is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl

  local arch dir version checksum tmp
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=arm64 ;;
  esac
  dir="nvim-linux-${arch}"
  version=v0.12.7
  case "$arch" in
    x86_64) checksum=bb488a65a18b75c4bf35f128ac91b962eab845ba0e89685f33609b70f6090a12 ;;
    arm64) checksum=30a7b798b35426f6d3197c6b780f6f3860125c14f8cc12d10df1d43e60aee4eb ;;
  esac
  have sha256sum || pkg_install coreutils

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  log "Installing Neovim ${version} (${arch})"
  run curl -fsSL -o "$tmp/nvim.tgz" \
      "https://github.com/neovim/neovim/releases/download/${version}/${dir}.tar.gz"
  if [ "$DRY_RUN" != 1 ]; then
    verify_sha256 "$checksum" "$tmp/nvim.tgz" "Neovim ${version}" || return 1
    run gzip -t "$tmp/nvim.tgz"
  fi
  run "${SUDO[@]}" rm -rf "/opt/${dir}"
  run "${SUDO[@]}" tar -C /opt --no-same-owner -xzf "$tmp/nvim.tgz"
  run "${SUDO[@]}" ln -sf "/opt/${dir}/bin/nvim" /usr/local/bin/nvim

  [ "$DRY_RUN" = 1 ] || nvim --version | head -n1
  ok "Neovim installed"
}