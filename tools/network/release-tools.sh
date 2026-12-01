#!/usr/bin/env bash
# shellcheck disable=SC2329

register termshark "Terminal UI for tshark"
register bandwhich "Per-process bandwidth monitor"
register containerlab "Container-based network lab tool"

install_termshark() {
  _network_install_tshark
  _network_add_user_to_group wireshark

  if [ "${FORCE:-0}" != 1 ] && have termshark; then
    ok "termshark is already installed; skipping"
    return 0
  fi

  local arch
  case "$(get_arch)" in
    amd64) arch=x64 ;;
    arm64) arch=arm64 ;;
  esac

  github_install_binary termshark gcla/termshark \
    "termshark_.*_linux_${arch}\.tar\.gz$" termshark termshark
}

install_bandwhich() {
  if [ "${FORCE:-0}" != 1 ] && have bandwhich; then
    ok "bandwhich is already installed; skipping"
    return 0
  fi

  local arch
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=aarch64 ;;
  esac

  github_install_binary bandwhich imsnif/bandwhich \
    "bandwhich-v[0-9].*-${arch}-unknown-linux-gnu\.tar\.gz$" bandwhich bandwhich
}

install_containerlab() {
  if [ "${FORCE:-0}" != 1 ] && have containerlab; then
    ok "Containerlab is already installed; skipping"
    return 0
  fi

  local arch extension
  arch="$(get_arch)"
  if [ "$PM" = apt ]; then
    extension=deb
  else
    extension=rpm
  fi

  if ! have docker; then
    warn "Containerlab requires Docker to run labs"
  fi
  github_install_package containerlab srl-labs/containerlab \
    "containerlab_[0-9].*_linux_${arch}\.${extension}$"
}
