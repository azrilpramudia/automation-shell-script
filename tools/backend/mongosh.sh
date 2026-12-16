#!/usr/bin/env bash
# shellcheck disable=SC2329
register mongosh "MongoDB shell"

install_mongosh() {
  if [ "${FORCE:-0}" != 1 ] && { have mongosh || [ -x "$HOME/.local/bin/mongosh" ]; }; then
    ok "mongosh is already installed; skipping"
    return 0
  fi

  if ! have npm; then
    install_nodejs || return 1
  fi

  run npm install --global --prefix "$HOME/.local" mongosh
  add_to_shell_rc "$LOCAL_BIN_PATH_LINE" '.local/bin'
}
