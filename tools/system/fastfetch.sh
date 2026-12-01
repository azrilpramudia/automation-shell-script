#!/usr/bin/env bash
# shellcheck disable=SC2329

register fastfetch "Display system information in the terminal"

install_fastfetch() {
  if [ "${FORCE:-0}" != 1 ] && have fastfetch; then
    ok "Fastfetch is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    pkg_update
    if apt-cache show fastfetch >/dev/null 2>&1; then
      pkg_install fastfetch
    else
      local arch
      case "$(get_arch)" in
        amd64) arch=amd64 ;;
        arm64) arch=aarch64 ;;
      esac
      github_install_package Fastfetch fastfetch-cli/fastfetch \
        "fastfetch-linux-${arch}\.deb$"
    fi
  else
    pkg_install fastfetch
  fi
}
