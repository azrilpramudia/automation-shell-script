#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/postgresql-clients.sh

register psql "PostgreSQL command-line client"
register pgcli "PostgreSQL client with interactive completion"

install_psql() {
  if [ "${FORCE:-0}" != 1 ] && have psql; then
    ok "psql is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    pkg_install postgresql-client
  else
    pkg_install postgresql
  fi
}

install_pgcli() {
  if [ "${FORCE:-0}" != 1 ] && { have pgcli || [ -x "$HOME/.local/bin/pgcli" ]; }; then
    ok "pgcli is already installed; skipping"
    return 0
  fi

  if ! have pipx; then
    pkg_install pipx
  fi
  run pipx install pgcli
  append_once "$HOME/.zshrc" "export PATH=\"\$HOME/.local/bin:\$PATH\""
  append_once "$HOME/.bashrc" "export PATH=\"\$HOME/.local/bin:\$PATH\""
}
