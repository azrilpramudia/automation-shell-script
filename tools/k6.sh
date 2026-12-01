#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/k6.sh

register k6 "Grafana k6 load testing"

_k6_apt() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL https://dl.k6.io/key.gpg -o /etc/apt/keyrings/k6.asc
  run "${SUDO[@]}" chmod a+r /etc/apt/keyrings/k6.asc

  write_root_file /etc/apt/sources.list.d/k6.sources <<'EOF'
Types: deb
URIs: https://dl.k6.io/deb
Suites: stable
Components: main
Signed-By: /etc/apt/keyrings/k6.asc
EOF

  pkg_refresh
  pkg_install k6
}

_k6_dnf() {
  have curl || pkg_install curl
  write_root_file /etc/yum.repos.d/k6.repo <<'EOF'
[k6]
name=k6
baseurl=https://dl.k6.io/rpm
enabled=1
gpgcheck=1
gpgkey=https://dl.k6.io/key.gpg
repo_gpgcheck=1
EOF
  pkg_install k6
}

install_k6() {
  if [ "${FORCE:-0}" != 1 ] && have k6; then
    ok "k6 is already installed; skipping"
    return 0
  fi

  log "Installing k6 from Grafana's official repository"
  if [ "$PM" = apt ]; then
    _k6_apt
  else
    _k6_dnf
  fi
}
