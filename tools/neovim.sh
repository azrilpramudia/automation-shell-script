#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/neovim.sh

register neovim "Neovim: terminal editor (official GitHub tarball)"

install_neovim() {
  if [ "${FORCE:-0}" != 1 ] && have nvim; then
    ok "Neovim is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl

  local arch dir tmp
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=arm64 ;;
  esac
  dir="nvim-linux-${arch}"

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  log "Installing Neovim (${arch})"
  run curl -fsSL -o "$tmp/nvim.tgz" \
      "https://github.com/neovim/neovim/releases/latest/download/${dir}.tar.gz"
  [ "$DRY_RUN" = 1 ] || gzip -t "$tmp/nvim.tgz"
  run "${SUDO[@]}" rm -rf "/opt/${dir}"
  run "${SUDO[@]}" tar -C /opt --no-same-owner -xzf "$tmp/nvim.tgz"
  run "${SUDO[@]}" ln -sf "/opt/${dir}/bin/nvim" /usr/local/bin/nvim

  [ "$DRY_RUN" = 1 ] || nvim --version | head -n1
  ok "Neovim installed"
}