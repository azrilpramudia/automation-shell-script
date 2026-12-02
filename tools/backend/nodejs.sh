#!/usr/bin/env bash
# shellcheck disable=SC2329
register nodejs "Node.js LTS managed with fnm"

install_nodejs() {
  if [ "${FORCE:-0}" != 1 ] && have fnm && have node && have npm; then
    ok "Node.js and npm are already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have unzip || pkg_install unzip
  have sha256sum || pkg_install coreutils

  local arch asset pattern asset_info url checksum tmp zsh_line bash_line rc
  case "$(get_arch)" in
    amd64) arch=x64; asset=fnm-linux.zip; pattern='fnm-linux\.zip$' ;;
    arm64) arch=arm64; asset=fnm-linux-arm64.zip; pattern='fnm-linux-arm64\.zip$' ;;
  esac

  log "Installing fnm for ${arch}"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and verify %s from the latest fnm release\n' "$asset"
    printf '\033[0;36m[dry-run]\033[0m install fnm to /usr/local/bin/fnm\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    asset_info="$(github_latest_asset_info Schniz/fnm "$pattern")" || return 1
    IFS=$'\t' read -r url checksum <<< "$asset_info"
    run curl -fsSL -o "$tmp/fnm.zip" "$url"
    verify_sha256 "$checksum" "$tmp/fnm.zip" fnm || return 1
    run unzip -o "$tmp/fnm.zip" -d "$tmp"
    run chmod 0755 "$tmp/fnm"
    run "${SUDO[@]}" install -m 0755 "$tmp/fnm" /usr/local/bin/fnm
  fi

  zsh_line="eval \"\$(fnm env --use-on-cd --shell zsh)\""
  bash_line="eval \"\$(fnm env --use-on-cd --shell bash)\""
  for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$rc" ] || continue
    [ -L "$rc" ] && continue
    if [ "$rc" = "$HOME/.zshrc" ]; then
      append_once "$rc" "$zsh_line"
    else
      append_once "$rc" "$bash_line"
    fi
  done

  if [ "$DRY_RUN" = 1 ]; then
    run fnm install --lts
    run fnm default lts-latest
  else
    eval "$(fnm env --shell bash)"
    run fnm install --lts
    run fnm default lts-latest
    node --version
  fi

  ok "Node.js LTS installed with fnm"
}
