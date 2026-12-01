#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/nginx.sh

register nginx "Nginx web server and reverse proxy"

install_nginx() {
  if [ "${FORCE:-0}" != 1 ] && have nginx; then
    ok "Nginx is already installed; skipping"
    return 0
  fi

  log "Installing Nginx"
  pkg_install nginx
}
