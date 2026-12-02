#!/usr/bin/env bash
# shellcheck disable=SC2329
register yq "Mike Farah's yq YAML processor"

install_yq() {
  if [ "${FORCE:-0}" != 1 ] && have yq; then
    ok "yq is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have sha256sum || pkg_install coreutils
  local arch tmp asset_info url checksum
  arch="$(get_arch)"

  log "Installing yq (${arch})"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and verify yq_linux_%s from the latest yq release\n' "$arch"
    printf '\033[0;36m[dry-run]\033[0m install yq to /usr/local/bin/yq\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    asset_info="$(github_latest_asset_info mikefarah/yq "yq_linux_${arch}$")" || return 1
    IFS=$'\t' read -r url checksum <<< "$asset_info"
    run curl -fsSL -o "$tmp/yq" "$url"
    verify_sha256 "$checksum" "$tmp/yq" yq || return 1
    run chmod 0755 "$tmp/yq"
    run "${SUDO[@]}" install -m 0755 "$tmp/yq" /usr/local/bin/yq
  fi
  [ "$DRY_RUN" = 1 ] || yq --version
}
