#!/usr/bin/env bash
# shellcheck disable=SC2329

register tmux "tmux: terminal multiplexer"

install_tmux() {
  if have tmux; then
    ok "tmux is already installed; skipping"
    return 0
  fi
  log "Installing tmux"
  pkg_install tmux
}