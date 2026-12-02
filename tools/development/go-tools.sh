#!/usr/bin/env bash
# shellcheck disable=SC2329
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

GOPLS_VERSION=v0.53.0
DELVE_VERSION=v1.27.2
GOLANGCI_LINT_VERSION=v2.15.0
AIR_VERSION=v1.67.4
GORELEASER_VERSION=v2.20.3
SQLC_VERSION=v1.31.1
GOLANG_MIGRATE_VERSION=v4.20.1
GRPCURL_VERSION=v1.9.4
HEY_VERSION=v0.1.5
LAZYGIT_VERSION=v0.66.3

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
  _install_go_cli gopls "golang.org/x/tools/gopls@${GOPLS_VERSION}"
}

install_delve() {
  _install_go_cli dlv "github.com/go-delve/delve/cmd/dlv@${DELVE_VERSION}"
}

install_golangci_lint() {
  _install_go_cli golangci-lint "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@${GOLANGCI_LINT_VERSION}"
}

install_air() {
  _install_go_cli air "github.com/air-verse/air@${AIR_VERSION}"
}

install_goreleaser() {
  _install_go_cli goreleaser "github.com/goreleaser/goreleaser/v2@${GORELEASER_VERSION}"
}

install_sqlc() {
  _install_go_cli sqlc "github.com/sqlc-dev/sqlc/cmd/sqlc@${SQLC_VERSION}"
}

install_golang_migrate() {
  _install_go_cli migrate -tags postgres "github.com/golang-migrate/migrate/v4/cmd/migrate@${GOLANG_MIGRATE_VERSION}"
}

install_grpcurl() {
  _install_go_cli grpcurl "github.com/fullstorydev/grpcurl/cmd/grpcurl@${GRPCURL_VERSION}"
}

install_hey() {
  _install_go_cli hey "github.com/rakyll/hey@${HEY_VERSION}"
}

install_lazygit() {
  _install_go_cli lazygit "github.com/jesseduffield/lazygit@${LAZYGIT_VERSION}"
}
