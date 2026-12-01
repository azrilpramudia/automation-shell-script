#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/jq.sh

register jq "jq JSON processor"

install_jq() {
  if [ "${FORCE:-0}" != 1 ] && have jq; then
    ok "jq is already installed; skipping"
    return 0
  fi

  pkg_install jq
}
