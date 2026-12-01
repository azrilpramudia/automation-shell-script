#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/flatpak.sh

register flatpak "Flatpak + remote Flathub (dasar untuk aplikasi GUI)"

install_flatpak() {
  if [ "${FORCE:-0}" != 1 ] && have flatpak \
     && flatpak remotes --system 2>/dev/null | grep -qw flathub; then
    ok "flatpak dan Flathub sudah ada, dilewati"
    return 0
  fi
  flatpak_setup
  warn "Logout lalu login lagi agar aplikasi Flatpak muncul di menu aplikasi"
  ok "Flatpak siap"
}