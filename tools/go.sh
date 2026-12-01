#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/go.sh

register go "Go: language and toolchain (official go.dev tarball)"

install_go() {
  if [ "${FORCE:-0}" != 1 ] && { have go || [ -x /usr/local/go/bin/go ]; }; then
    ok "Go is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl

  local ver arch url tmp
  arch="$(get_arch)"
  ver="$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n1)"
  if ! [[ "$ver" =~ ^go[0-9]+\.[0-9]+ ]]; then
    warn "Failed to read the latest Go version (received: '${ver}')"
    return 1
  fi
  url="https://go.dev/dl/${ver}.linux-${arch}.tar.gz"

  log "Installing ${ver} (${arch})"
  tmp="$(mktemp -d)"
# shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/go.tgz" "$url"
  [ "$DRY_RUN" = 1 ] || gzip -t "$tmp/go.tgz"
  run "${SUDO[@]}" rm -rf /usr/local/go
  run "${SUDO[@]}" tar -C /usr/local -xzf "$tmp/go.tgz"

# shellcheck disable=SC2016
  local line='export PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"' rc
  for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$rc" ] || continue
    [ -L "$rc" ] && continue                        
    grep -qs '/usr/local/go/bin' "$rc" && continue  
    append_once "$rc" "$line"
  done

  if [ "$DRY_RUN" != 1 ]; then
    /usr/local/go/bin/go version
  fi
  ok "Go installed. Open a new terminal or run: source ~/.zshrc"
}