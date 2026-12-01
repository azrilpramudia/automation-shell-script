#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/redis-cli.sh

register redis-cli "Redis command-line client"

install_redis_cli() {
  if [ "${FORCE:-0}" != 1 ] && have redis-cli; then
    ok "redis-cli is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    pkg_install redis-tools
  else
    pkg_install redis
  fi
}
