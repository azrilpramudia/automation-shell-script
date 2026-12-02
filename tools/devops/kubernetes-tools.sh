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
  version=v1.37.3
  case "$arch" in
    amd64) checksum=9a1b55af2795b25dd288dbef62387db9b5530087ab918d28c6ad067f2e3cb07c ;;
    arm64) checksum=da160b41491cc5c5e575d78bb665810fb900f70fad666d834094b24ec56d304f ;;
  esac
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download kubectl %s and verify its pinned SHA-256 checksum\n' "$version"
    printf '\033[0;36m[dry-run]\033[0m install kubectl for linux/%s to /usr/local/bin/kubectl\n' "$arch"
    return 0
  fi

  url="https://dl.k8s.io/release/${version}/bin/linux/${arch}/kubectl"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/kubectl" "$url"
  verify_sha256 "$checksum" "$tmp/kubectl" "kubectl ${version}" || return 1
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

  github_install_package k9s derailed/k9s \
    "k9s_linux_${arch}\.${extension}$"
}

install_helm() {
  if [ "${FORCE:-0}" != 1 ] && have helm; then
    ok "Helm is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have tar || pkg_install tar

  local arch version url tmp checksum binary_path
  arch="$(get_arch)"
  version=4.3.2
  case "$arch" in
    amd64) checksum=d1c0278d46beab79582d7e50f5b3dc206944ba8e577cde618513fd07daa53983 ;;
    arm64) checksum=df31cb61680ef728f82c770e5280dd565617bee6b039d37e85c677288be4bbb0 ;;
  esac
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download Helm %s and verify its pinned SHA-256 checksum for linux/%s\n' "$version" "$arch"
    printf '\033[0;36m[dry-run]\033[0m verify and install Helm to /usr/local/bin/helm\n'
    return 0
  fi

  url="https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/helm.tar.gz" "$url"
  verify_sha256 "$checksum" "$tmp/helm.tar.gz" "Helm ${version}" || return 1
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
  github_install_binary kind kubernetes-sigs/kind \
    "kind-linux-${arch}$" kind
}

install_k3d() {
  if [ "${FORCE:-0}" != 1 ] && have k3d; then
    ok "k3d is already installed; skipping"
    return 0
  fi

  local arch
  arch="$(get_arch)"
  github_install_binary k3d k3d-io/k3d \
    "k3d-linux-${arch}$" k3d
}
