#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/zsh.sh

register zsh "zsh + autosuggestions + syntax highlighting; set as the default shell"

install_zsh() {
  local me cur zsh_path
  me="$(id -un)"

  if [ "${FORCE:-0}" = 1 ] || ! { have zsh \
      && [ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] \
      && [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; }; then
    log "Installing zsh and plugins"
    pkg_install zsh zsh-autosuggestions zsh-syntax-highlighting
  else
    ok "zsh and its plugins are already installed"
  fi

  zsh_path="$(command -v zsh || echo /usr/bin/zsh)"
  cur="$(getent passwd "$me" | cut -d: -f7)"
  if [ "${FORCE:-0}" != 1 ] && [ "$(basename "$cur")" = zsh ]; then
    ok "zsh is already the default shell"
  else
    run "${SUDO[@]}" chsh -s "$zsh_path" "$me"
    warn "Log out and back in for zsh to become the default shell"
  fi

  log "Plugins are in /usr/share/zsh-autosuggestions and /usr/share/zsh-syntax-highlighting; enable them in ~/.zshrc (dotfiles)"
}