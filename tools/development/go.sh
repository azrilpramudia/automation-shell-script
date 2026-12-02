#!/usr/bin/env bash
# shellcheck disable=SC2329
register go "Go: language and toolchain (official go.dev tarball)"

install_go() {
  if [ "${FORCE:-0}" != 1 ] && { have go || [ -x /usr/local/go/bin/go ]; }; then
    ok "Go is already installed; skipping"
    return 0
  fi

  have curl || pkg_install curl

  local ver arch url checksum tmp
  arch="$(get_arch)"
  ver=1.27.4
  case "$arch" in
    amd64) checksum=7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840 ;;
    arm64) checksum=3392582988a273a87ab5043ee1b2c9c17a2c3c00580bf9326c47a2e0aaaeac92 ;;
  esac
  have sha256sum || pkg_install coreutils
  url="https://go.dev/dl/go${ver}.linux-${arch}.tar.gz"

  log "Installing ${ver} (${arch})"
  tmp="$(mktemp -d)"
# shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/go.tgz" "$url"
  if [ "$DRY_RUN" != 1 ]; then
    verify_sha256 "$checksum" "$tmp/go.tgz" "Go ${ver}" || return 1
    run gzip -t "$tmp/go.tgz"
  fi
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