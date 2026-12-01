#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/flatpak.sh

register flatpak "Flatpak + Flathub remote (prerequisite for GUI applications)"

install_flatpak() {
  if [ "${FORCE:-0}" != 1 ] && have flatpak \
     && flatpak remotes --system 2>/dev/null | grep -qw flathub; then
    ok "Flatpak and Flathub are already set up; skipping"
    return 0
  fi
  flatpak_setup
  warn "Log out and back in for Flatpak applications to appear in the application menu"
  ok "Flatpak siap"
}