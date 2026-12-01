#!/usr/bin/env bash
# shellcheck disable=SC2329

register kubectl "Kubernetes command-line client"
register k9s "Terminal UI for Kubernetes"
register helm "Kubernetes package manager"
register kind "Run local Kubernetes clusters with Docker"
register k3d "Run k3s clusters in Docker"

install_kubectl() {
  if [ "${FORCE:-0}" != 1 ] && have kubectl; then
    ok "kubectl is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils

  local arch version url tmp checksum
  arch="$(get_arch)"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m resolve the latest stable kubectl release and verify its SHA-256 checksum\n'
    printf '\033[0;36m[dry-run]\033[0m install kubectl for linux/%s to /usr/local/bin/kubectl\n' "$arch"
    return 0
  fi

  version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)" || {
    warn "Could not determine the latest stable kubectl release"
    return 1
  }
  url="https://dl.k8s.io/release/${version}/bin/linux/${arch}/kubectl"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/kubectl" "$url"
  run curl -fsSL -o "$tmp/kubectl.sha256" "${url}.sha256"
  checksum="$(cat "$tmp/kubectl.sha256")"
  if ! printf '%s  %s\n' "$checksum" "$tmp/kubectl" | sha256sum --check --status; then
    warn "kubectl checksum verification failed"
    return 1
  fi
  run "${SUDO[@]}" install -m 0755 "$tmp/kubectl" /usr/local/bin/kubectl
}

install_k9s() {
  if [ "${FORCE:-0}" != 1 ] && have k9s; then
    ok "k9s is already installed; skipping"
    return 0
  fi

  local arch extension
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    extension=deb
  else
    extension=rpm
  fi

  _devops_install_github_package k9s derailed/k9s \
    "k9s_linux_${arch}\.${extension}$"
}

install_helm() {
  if [ "${FORCE:-0}" != 1 ] && have helm; then
    ok "Helm is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have tar || pkg_install tar

  local arch release version url tmp checksum binary_path
  arch="$(get_arch)"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m resolve the latest Helm release and download its linux/%s archive\n' "$arch"
    printf '\033[0;36m[dry-run]\033[0m verify and install Helm to /usr/local/bin/helm\n'
    return 0
  fi

  release="$(curl -fsSL https://api.github.com/repos/helm/helm/releases/latest)" || {
    warn "Could not determine the latest Helm release"
    return 1
  }
  version="$(printf '%s\n' "$release" |
    sed -nE 's/^[[:space:]]*"tag_name":[[:space:]]*"v([^"]+)".*/\1/p' |
    sed -n '1p')"
  [ -n "$version" ] || {
    warn "The latest Helm release response did not contain a valid version"
    return 1
  }

  url="https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/helm.tar.gz" "$url"
  run curl -fsSL -o "$tmp/helm.sha256sum" "${url}.sha256sum"
  checksum="$(awk 'NR == 1 { print $1 }' "$tmp/helm.sha256sum")"
  if ! printf '%s  %s\n' "$checksum" "$tmp/helm.tar.gz" | sha256sum --check --status; then
    warn "Helm checksum verification failed"
    return 1
  fi
  run tar -xzf "$tmp/helm.tar.gz" -C "$tmp" "linux-${arch}/helm"
  binary_path="$tmp/linux-${arch}/helm"
  [ -f "$binary_path" ] || {
    warn "The Helm archive did not contain the expected binary"
    return 1
  }
  run "${SUDO[@]}" install -m 0755 "$binary_path" /usr/local/bin/helm
}

install_kind() {
  if [ "${FORCE:-0}" != 1 ] && have kind; then
    ok "kind is already installed; skipping"
    return 0
  fi

  local arch
  arch="$(get_arch)"
  _devops_install_url_binary kind \
    "https://kind.sigs.k8s.io/dl/latest/kind-linux-${arch}" kind
}

install_k3d() {
  if [ "${FORCE:-0}" != 1 ] && have k3d; then
    ok "k3d is already installed; skipping"
    return 0
  fi

  local arch
  arch="$(get_arch)"
  _devops_install_github_binary k3d k3d-io/k3d \
    "k3d-linux-${arch}$" k3d
}
