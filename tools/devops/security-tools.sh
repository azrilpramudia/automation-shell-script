#!/usr/bin/env bash
# shellcheck disable=SC2329

register trivy "Container image and dependency scanner"
register sops "Encrypt and decrypt structured secrets"
register age "Modern file encryption"

_trivy_apt_repository() {
  pkg_install ca-certificates curl
  if ! have gpg; then
    pkg_install gnupg
  fi
  run "${SUDO[@]}" install -m 0755 -d /usr/share/keyrings

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and dearmor Aqua Security public key to /usr/share/keyrings/trivy.gpg\n'
  else
    local key_tmp
    key_tmp="$(mktemp)"
    # shellcheck disable=SC2064
    trap "rm -f '$key_tmp'" EXIT
    curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key |
      gpg --dearmor > "$key_tmp"
    run "${SUDO[@]}" install -m 0644 "$key_tmp" /usr/share/keyrings/trivy.gpg
  fi

  write_root_file /etc/apt/sources.list.d/trivy.sources <<'EOF'
Types: deb
URIs: https://aquasecurity.github.io/trivy-repo/deb
Suites: generic
Components: main
Signed-By: /usr/share/keyrings/trivy.gpg
EOF

  pkg_refresh
  pkg_install trivy
}

_trivy_dnf_repository() {
  write_root_file /etc/yum.repos.d/trivy.repo <<'EOF'
[trivy]
name=Trivy repository
baseurl=https://aquasecurity.github.io/trivy-repo/rpm/releases/$basearch/
enabled=1
gpgcheck=1
gpgkey=https://aquasecurity.github.io/trivy-repo/rpm/public.key
EOF
  pkg_install trivy
}

install_trivy() {
  if [ "${FORCE:-0}" != 1 ] && have trivy; then
    ok "Trivy is already installed; skipping"
    return 0
  fi

  log "Installing Trivy from Aqua Security's repository"
  if [ "$PM" = apt ]; then
    _trivy_apt_repository
  else
    _trivy_dnf_repository
  fi
}

install_sops() {
  if [ "${FORCE:-0}" != 1 ] && have sops; then
    ok "SOPS is already installed; skipping"
    return 0
  fi

  local arch pattern
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    pattern="sops_[0-9].*_${arch}\.deb$"
  else
    case "$arch" in
      amd64) arch=x86_64 ;;
      arm64) arch=aarch64 ;;
    esac
    pattern="sops-[0-9].*-1\.${arch}\.rpm$"
  fi

  _devops_install_github_package SOPS getsops/sops "$pattern"
}

install_age() {
  if [ "${FORCE:-0}" != 1 ] && have age; then
    ok "age is already installed; skipping"
    return 0
  fi

  pkg_install age
}
