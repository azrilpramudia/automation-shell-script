#!/usr/bin/env bash
# shellcheck disable=SC2329
register docker "Docker Engine + Compose + Buildx (official docker-ce repository)"

_docker_apt() {
  local distribution codename
  if [ "${ID:-}" = debian ]; then
    distribution=debian
    codename="${VERSION_CODENAME:-}"
  else
    distribution=ubuntu
    codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
  fi
  [ -n "$codename" ] || { warn "Could not determine the distribution codename"; return 1; }

  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL "https://download.docker.com/linux/${distribution}/gpg" \
      -o /etc/apt/keyrings/docker.asc
  run "${SUDO[@]}" chmod a+r /etc/apt/keyrings/docker.asc

  write_root_file /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/${distribution}
Suites: ${codename}
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  pkg_refresh    # Refresh package metadata after adding the repository.
  pkg_install docker-ce docker-ce-cli containerd.io \
              docker-buildx-plugin docker-compose-plugin
}

_docker_dnf() {
  local repo_os
  case "${ID:-}" in
    fedora) repo_os=fedora ;;
    rhel)   repo_os=rhel ;;
    *)      repo_os=centos   # CentOS, Rocky, AlmaLinux and other clones
            warn "Docker: using Docker's CentOS repository for ${ID:-this distribution}" ;;
  esac
  have curl || pkg_install curl
  run "${SUDO[@]}" curl -fsSL "https://download.docker.com/linux/${repo_os}/docker-ce.repo" \
      -o /etc/yum.repos.d/docker-ce.repo
  pkg_install docker-ce docker-ce-cli containerd.io \
              docker-buildx-plugin docker-compose-plugin
}

install_docker() {
  if [ "${FORCE:-0}" != 1 ] && have docker; then
    ok "Docker is already installed; skipping"
    return 0
  fi

  log "Installing Docker Engine"
  if [ "$PM" = apt ]; then
    _docker_apt
  else
    _docker_dnf
  fi

  if have systemctl && [ -d /run/systemd/system ]; then
    run "${SUDO[@]}" systemctl enable --now docker
  fi

  local me
  me="$(id -un)"
  if [ "$me" != root ]; then
    run "${SUDO[@]}" usermod -aG docker "$me"
    warn "Log out and back in (or run: newgrp docker) for the docker group change to take effect"
  fi

  ok "Docker installed"
}