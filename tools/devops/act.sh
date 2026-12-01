#!/usr/bin/env bash
# shellcheck disable=SC2329

register act "Run GitHub Actions locally"

install_act() {
  if [ "${FORCE:-0}" != 1 ] && have act; then
    ok "act is already installed; skipping"
    return 0
  fi

  local arch
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=arm64 ;;
  esac

  _devops_install_github_binary act nektos/act \
    "act_Linux_${arch}\.tar\.gz$" act act
}
