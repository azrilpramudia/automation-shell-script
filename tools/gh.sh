#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/gh.sh

register gh "GitHub CLI (official GitHub repository)"

_gh_apt() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /usr/share/keyrings
  run "${SUDO[@]}" curl -fsSL \
    https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    -o /usr/share/keyrings/githubcli-archive-keyring.gpg
  run "${SUDO[@]}" chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg

  local architecture
  architecture="$(dpkg --print-architecture)"
  write_root_file /etc/apt/sources.list.d/github-cli.sources <<EOF
Types: deb
URIs: https://cli.github.com/packages
Suites: stable
Components: main
Architectures: ${architecture}
Signed-By: /usr/share/keyrings/githubcli-archive-keyring.gpg
EOF

  pkg_refresh
  pkg_install gh
}

_gh_dnf() {
  have curl || pkg_install curl
  run "${SUDO[@]}" curl -fsSL \
    https://cli.github.com/packages/rpm/gh-cli.repo \
    -o /etc/yum.repos.d/gh-cli.repo
  pkg_install gh
}

install_gh() {
  if [ "${FORCE:-0}" != 1 ] && have gh; then
    ok "GitHub CLI is already installed; skipping"
    return 0
  fi

  log "Installing GitHub CLI from the official repository"
  if [ "$PM" = apt ]; then
    _gh_apt
  else
    _gh_dnf
  fi
}
