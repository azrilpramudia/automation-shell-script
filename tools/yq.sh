#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/yq.sh

register yq "Mike Farah's yq YAML processor"

install_yq() {
  if [ "${FORCE:-0}" != 1 ] && have yq; then
    ok "yq is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  local arch tmp
  arch="$(get_arch)"

  log "Installing yq (${arch})"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download yq_linux_%s from the latest yq release\n' "$arch"
    printf '\033[0;36m[dry-run]\033[0m install yq to /usr/local/bin/yq\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    run curl -fsSL -o "$tmp/yq" \
      "https://github.com/mikefarah/yq/releases/latest/download/yq_linux_${arch}"
    run chmod 0755 "$tmp/yq"
    run "${SUDO[@]}" install -m 0755 "$tmp/yq" /usr/local/bin/yq
  fi
  [ "$DRY_RUN" = 1 ] || yq --version
}
