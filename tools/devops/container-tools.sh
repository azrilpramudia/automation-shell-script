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

  _devops_install_github_binary lazydocker jesseduffield/lazydocker \
    "lazydocker_.*_Linux_${arch}\.tar\.gz$" lazydocker lazydocker
}

install_dive() {
  if [ "${FORCE:-0}" != 1 ] && have dive; then
    ok "dive is already installed; skipping"
    return 0
  fi

  local arch extension
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    extension=deb
  else
    extension=rpm
  fi

  _devops_install_github_package dive wagoodman/dive \
    "_linux_${arch}\.${extension}$"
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

  _devops_install_github_binary hadolint hadolint/hadolint \
    "hadolint-linux-${arch}$" hadolint
}

install_podman() {
  if [ "${FORCE:-0}" != 1 ] && have podman; then
    ok "Podman is already installed; skipping"
    return 0
  fi

  pkg_install podman
}
