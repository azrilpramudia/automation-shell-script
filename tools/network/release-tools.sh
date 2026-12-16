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

  local version=2.4.0 arch checksum
  case "$(get_arch)" in
    amd64) arch=x64;   checksum=a28b2ab534ba8bf2297bbe9846281e62aa0010832b75773369e0d48912acef74 ;;
    arm64) arch=arm64; checksum=6dc3003a48291c463f057d0151727e0d21e295d804f082f3d35d72fd94d0a56e ;;
  esac

  pinned_install_binary termshark \
    "https://github.com/gcla/termshark/releases/download/v${version}/termshark_${version}_linux_${arch}.tar.gz" \
    "$checksum" termshark "termshark_${version}_linux_${arch}/termshark"
}

install_bandwhich() {
  if [ "${FORCE:-0}" != 1 ] && have bandwhich; then
    ok "bandwhich is already installed; skipping"
    return 0
  fi

  local version=0.23.1 arch checksum
  case "$(get_arch)" in
    amd64) arch=x86_64;  checksum=0de12665fcd1ecafbed84c372fb8edc568bb9eaffee95f53710b8c0b4c687637 ;;
    arm64) arch=aarch64; checksum=46311a6e2652fc3fc386c1186baa6b986e925c686237434445b656112358ce4d ;;
  esac

  pinned_install_binary bandwhich \
    "https://github.com/imsnif/bandwhich/releases/download/v${version}/bandwhich-v${version}-${arch}-unknown-linux-gnu.tar.gz" \
    "$checksum" bandwhich bandwhich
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
