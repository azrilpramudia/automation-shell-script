#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/httpie.sh

register httpie "HTTPie command-line HTTP client"

install_httpie() {
  if [ "${FORCE:-0}" != 1 ] && have http; then
    ok "HTTPie is already installed; skipping"
    return 0
  fi

  pkg_install httpie
}
