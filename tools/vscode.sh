#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/vscode.sh

register vscode "Visual Studio Code (repo resmi Microsoft)"

_vscode_apt() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
      -o /etc/apt/keyrings/microsoft.asc
  run "${SUDO[@]}" chmod a+r /etc/apt/keyrings/microsoft.asc

  write_root_file /etc/apt/sources.list.d/vscode.sources <<EOF
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64,arm64,armhf
Signed-By: /etc/apt/keyrings/microsoft.asc
EOF

  run "${SUDO[@]}" bash -c 'echo "code code/add-microsoft-repo boolean false" | debconf-set-selections'

  pkg_refresh    # repo baru, paksa apt-get update
  pkg_install code
}

_vscode_dnf() {
  run "${SUDO[@]}" rpm --import https://packages.microsoft.com/keys/microsoft.asc
  write_root_file /etc/yum.repos.d/vscode.repo <<EOF
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
  pkg_install code
}

install_vscode() {
  if [ "${FORCE:-0}" != 1 ] && have code; then
    ok "vscode sudah ada, dilewati"
    return 0
  fi
  log "Memasang VS Code"
  if [ "$PM" = apt ]; then
    _vscode_apt
  else
    _vscode_dnf
  fi
  ok "VS Code terpasang"
}