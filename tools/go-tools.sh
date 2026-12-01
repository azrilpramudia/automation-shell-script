#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/go-tools.sh

register gopls "Go language server"
register delve "Go debugger"
register golangci-lint "Go linter"
register air "Go live-reload tool"
register goreleaser "Go release automation"
register sqlc "Generate Go code from SQL"
register golang-migrate "Database migration CLI"
register grpcurl "gRPC command-line client"
register hey "HTTP load-testing tool"
register lazygit "Terminal UI for Git"

_install_go_cli() {
  local binary="$1"
  shift
  if [ "${FORCE:-0}" != 1 ] && { have "$binary" || [ -x "$HOME/go/bin/$binary" ]; }; then
    ok "$binary is already installed; skipping"
    return 0
  fi
  go_tool_install "$@"
}

install_gopls() {
  _install_go_cli gopls golang.org/x/tools/gopls@latest
}

install_delve() {
  _install_go_cli dlv github.com/go-delve/delve/cmd/dlv@latest
}

install_golangci_lint() {
  _install_go_cli golangci-lint github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest
}

install_air() {
  _install_go_cli air github.com/air-verse/air@latest
}

install_goreleaser() {
  _install_go_cli goreleaser github.com/goreleaser/goreleaser/v2@latest
}

install_sqlc() {
  _install_go_cli sqlc github.com/sqlc-dev/sqlc/cmd/sqlc@latest
}

install_golang_migrate() {
  _install_go_cli migrate -tags postgres github.com/golang-migrate/migrate/v4/cmd/migrate@latest
}

install_grpcurl() {
  _install_go_cli grpcurl github.com/fullstorydev/grpcurl/cmd/grpcurl@latest
}

install_hey() {
  _install_go_cli hey github.com/rakyll/hey@latest
}

install_lazygit() {
  _install_go_cli lazygit github.com/jesseduffield/lazygit@latest
}
