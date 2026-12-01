#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/c-build-tools.sh

register c-build-tools "C compiler, build tools, and GDB"

install_c_build_tools() {
  if [ "${FORCE:-0}" != 1 ] && have cc && have make && have gdb; then
    ok "C build tools and GDB are already installed; skipping"
    return 0
  fi

  log "Installing C build tools and GDB"
  if [ "$PM" = apt ]; then
    pkg_install build-essential gdb
  else
    run "${SUDO[@]}" dnf group install -y "Development Tools"
    pkg_install gdb
  fi
}
