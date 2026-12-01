#!/usr/bin/env bash
# shellcheck disable=SC2329

register opentofu "OpenTofu infrastructure as code"
register terraform "Terraform infrastructure as code"
register packer "HashiCorp machine image builder"
register ansible "Ansible configuration management"

_hashicorp_apt_repository() {
  done_once hashicorp-repository && return 0

  local distribution codename
  if [ "${ID:-}" = debian ]; then
    distribution=debian
    codename="${VERSION_CODENAME:-}"
  else
    distribution=ubuntu
    codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
  fi
  [ -n "$codename" ] || {
    warn "Could not determine the distribution codename for the HashiCorp repository"
    return 1
  }

  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /usr/share/keyrings
  run "${SUDO[@]}" curl -fsSL https://apt.releases.hashicorp.com/gpg \
    -o /usr/share/keyrings/hashicorp-archive-keyring.asc
  run "${SUDO[@]}" chmod a+r /usr/share/keyrings/hashicorp-archive-keyring.asc

  write_root_file /etc/apt/sources.list.d/hashicorp.sources <<EOF
Types: deb
URIs: https://apt.releases.hashicorp.com
Suites: ${codename}
Components: main
Architectures: $(dpkg --print-architecture)
Signed-By: /usr/share/keyrings/hashicorp-archive-keyring.asc
EOF

  pkg_refresh
  mark_done hashicorp-repository
}

_hashicorp_dnf_repository() {
  done_once hashicorp-repository && return 0

  local distribution
  case " ${ID:-} ${ID_LIKE:-} " in
    *" rhel "*|*" centos "*) distribution=RHEL ;;
    *" fedora "*) distribution=fedora ;;
    *)
      warn "HashiCorp's DNF repository is not configured for ${ID:-unknown}"
      return 1
      ;;
  esac

  have curl || pkg_install curl
  run "${SUDO[@]}" curl -fsSL \
    "https://rpm.releases.hashicorp.com/${distribution}/hashicorp.repo" \
    -o /etc/yum.repos.d/hashicorp.repo
  mark_done hashicorp-repository
}

_hashicorp_install() {
  local package="$1"
  if [ "$PM" = apt ]; then
    _hashicorp_apt_repository || return 1
  else
    _hashicorp_dnf_repository || return 1
  fi
  pkg_install "$package"
}

install_opentofu() {
  if [ "${FORCE:-0}" != 1 ] && have tofu; then
    ok "OpenTofu is already installed; skipping"
    return 0
  fi

  local arch extension
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    extension=deb
  else
    extension=rpm
  fi

  _devops_install_github_package OpenTofu opentofu/opentofu \
    "tofu_[0-9].*_${arch}\.${extension}$"
}

install_terraform() {
  if [ "${FORCE:-0}" != 1 ] && have terraform; then
    ok "Terraform is already installed; skipping"
    return 0
  fi

  _hashicorp_install terraform
}

install_packer() {
  if [ "${FORCE:-0}" != 1 ] && have packer; then
    ok "Packer is already installed; skipping"
    return 0
  fi

  _hashicorp_install packer
}

install_ansible() {
  if [ "${FORCE:-0}" != 1 ] && { have ansible || [ -x "$HOME/.local/bin/ansible" ]; }; then
    ok "Ansible is already installed; skipping"
    return 0
  fi

  have pipx || pkg_install pipx
  if [ "${FORCE:-0}" = 1 ]; then
    run pipx install --force ansible
  else
    run pipx install ansible
  fi
  append_once "$HOME/.zshrc" "export PATH=\"\$HOME/.local/bin:\$PATH\""
  append_once "$HOME/.bashrc" "export PATH=\"\$HOME/.local/bin:\$PATH\""
}
