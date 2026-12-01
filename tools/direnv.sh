#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/direnv.sh

register direnv "Per-directory environment variable manager"

install_direnv() {
  if [ "${FORCE:-0}" != 1 ] && have direnv; then
    ok "direnv is already installed; skipping"
    return 0
  fi

  pkg_install direnv
}
