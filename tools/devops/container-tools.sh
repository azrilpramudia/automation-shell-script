#!/usr/bin/env bash
# shellcheck disable=SC2329

register lazydocker "Terminal UI for Docker"
register dive "Inspect Docker image layers"
register hadolint "Dockerfile linter"
register podman "Daemonless container engine"

install_lazydocker() {
  if [ "${FORCE:-0}" != 1 ] && have lazydocker; then
    ok "lazydocker is already installed; skipping"
    return 0
  fi

  local arch
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=arm64 ;;
  esac

  github_install_binary lazydocker jesseduffield/lazydocker \
    "lazydocker_.*_Linux_${arch}\.tar\.gz$" lazydocker lazydocker
}

install_dive() {
  if [ "${FORCE:-0}" != 1 ] && have dive; then
    ok "dive is already installed; skipping"
    return 0
  fi

  local version=0.13.1 arch extension checksum
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    extension=deb
    case "$arch" in
      amd64) checksum=0c20d18f0cc87e6e982a3289712ac3aa9fc364ba973109d1da3a473232640571 ;;
      arm64) checksum=80203401b3d7c4feffd13575755a07834a2d2f35f49e8612f0749b318c3f2fa5 ;;
    esac
  else
    extension=rpm
    case "$arch" in
      amd64) checksum=17d399388dc87c06d8b63917c256e702c0ec5c5158039a73ed20f191bc4758b1 ;;
      arm64) checksum=6372016d283b9a789808429ee361402b42c1cdad625c6856a3f6ce06726f3479 ;;
    esac
  fi

  pinned_install_package dive \
    "https://github.com/wagoodman/dive/releases/download/v${version}/dive_${version}_linux_${arch}.${extension}" \
    "$checksum"
}

install_hadolint() {
  if [ "${FORCE:-0}" != 1 ] && have hadolint; then
    ok "hadolint is already installed; skipping"
    return 0
  fi

  local arch
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=arm64 ;;
  esac

  github_install_binary hadolint hadolint/hadolint \
    "hadolint-linux-${arch}$" hadolint
}

install_podman() {
  if [ "${FORCE:-0}" != 1 ] && have podman; then
    ok "Podman is already installed; skipping"
    return 0
  fi

  pkg_install podman
}
