#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/docker.sh

register docker "Docker Engine + Compose + Buildx (repo resmi docker-ce)"

_docker_apt() {
  local distro codename
  if [ "${ID:-}" = debian ]; then
    distro=debian
    codename="${VERSION_CODENAME:-}"
  else
    distro=ubuntu    
    codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
  fi
  [ -n "$codename" ] || { warn "Codename distro tidak terbaca"; return 1; }

  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL "https://download.docker.com/linux/${distro}/gpg" \
      -o /etc/apt/keyrings/docker.asc
  run "${SUDO[@]}" chmod a+r /etc/apt/keyrings/docker.asc

  write_root_file /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/${distro}
Suites: ${codename}
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  pkg_refresh    # repo baru, paksa apt-get update
  pkg_install docker-ce docker-ce-cli containerd.io \
              docker-buildx-plugin docker-compose-plugin
}

_docker_dnf() {
  [ "${ID:-}" = fedora ] || {
    warn "Docker: script ini baru mendukung Fedora (distro: ${ID:-?})"
    return 1
  }
  have curl || pkg_install curl
  run "${SUDO[@]}" curl -fsSL https://download.docker.com/linux/fedora/docker-ce.repo \
      -o /etc/yum.repos.d/docker-ce.repo
  pkg_install docker-ce docker-ce-cli containerd.io \
              docker-buildx-plugin docker-compose-plugin
}

install_docker() {
  if [ "${FORCE:-0}" != 1 ] && have docker; then
    ok "docker sudah ada, dilewati"
    return 0
  fi

  log "Memasang Docker Engine"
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
    warn "Logout lalu login lagi (atau jalankan: newgrp docker) agar grup docker berlaku"
  fi

  ok "Docker terpasang"
}