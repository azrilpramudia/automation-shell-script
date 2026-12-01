#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/zsh.sh

register zsh "zsh + autosuggestions + syntax-highlighting, jadikan shell default"

install_zsh() {
  local me cur zsh_path
  me="$(id -un)"

  if [ "${FORCE:-0}" = 1 ] || ! { have zsh \
      && [ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] \
      && [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; }; then
    log "Memasang zsh dan plugin"
    pkg_install zsh zsh-autosuggestions zsh-syntax-highlighting
  else
    ok "zsh dan plugin sudah ada"
  fi

  zsh_path="$(command -v zsh || echo /usr/bin/zsh)"
  cur="$(getent passwd "$me" | cut -d: -f7)"
  if [ "${FORCE:-0}" != 1 ] && [ "$(basename "$cur")" = zsh ]; then
    ok "zsh sudah jadi shell default"
  else
    run "${SUDO[@]}" chsh -s "$zsh_path" "$me"
    warn "Logout lalu login lagi agar shell default zsh berlaku"
  fi

  log "Plugin ada di /usr/share/zsh-autosuggestions dan /usr/share/zsh-syntax-highlighting; aktifkan lewat ~/.zshrc (dotfiles)"
}