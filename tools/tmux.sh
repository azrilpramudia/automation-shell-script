#!/usr/bin/env bash
# shellcheck disable=SC2329

register tmux "tmux: terminal multiplexer"

install_tmux() {
  if have tmux; then
    ok "tmux sudah ada, dilewati"
    return 0
  fi
  log "Memasang tmux"
  pkg_install tmux
}