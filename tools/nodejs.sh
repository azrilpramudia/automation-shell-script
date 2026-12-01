#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/nodejs.sh

register nodejs "Node.js LTS managed with fnm"

install_nodejs() {
  if [ "${FORCE:-0}" != 1 ] && have fnm && have node && have npm; then
    ok "Node.js and npm are already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl
  have unzip || pkg_install unzip

  local arch asset tmp zsh_line bash_line rc
  case "$(get_arch)" in
    amd64) arch=x64; asset=fnm-linux.zip ;;
    arm64) arch=arm64; asset=fnm-linux-arm64.zip ;;
  esac

  log "Installing fnm for ${arch}"
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s from the latest fnm release\n' "$asset"
    printf '\033[0;36m[dry-run]\033[0m install fnm to /usr/local/bin/fnm\n'
  else
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    run curl -fsSL -o "$tmp/fnm.zip" \
      "https://github.com/Schniz/fnm/releases/latest/download/${asset}"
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
