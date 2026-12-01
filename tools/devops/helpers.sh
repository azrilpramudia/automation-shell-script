#!/usr/bin/env bash
# shellcheck disable=SC2329

_devops_install_github_binary() {
  local tool="$1" repository="$2" pattern="$3" binary="$4"
  local archive_member="${5:-}" url tmp asset binary_path

  have curl || pkg_install curl
  if [ -n "$archive_member" ]; then
    have tar || pkg_install tar
  fi

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s release asset from %s\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  url="$(github_latest_asset "$repository" "$pattern")" || return 1
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  asset="$tmp/${url##*/}"

  run curl -fsSL -o "$asset" "$url"
  if [ -n "$archive_member" ]; then
    run tar -xzf "$asset" -C "$tmp" "$archive_member"
    binary_path="$tmp/$archive_member"
  else
    binary_path="$asset"
  fi

  [ -f "$binary_path" ] || {
    warn "The release asset for $tool did not contain the expected binary"
    return 1
  }
  run "${SUDO[@]}" install -m 0755 "$binary_path" "/usr/local/bin/$binary"
}

_devops_install_github_package() {
  local tool="$1" repository="$2" pattern="$3" url tmp package

  have curl || pkg_install curl
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s package from %s\n' "$tool" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install package with %s\n' "$PM"
    return 0
  fi

  url="$(github_latest_asset "$repository" "$pattern")" || return 1
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  package="$tmp/${url##*/}"

  run curl -fsSL -o "$package" "$url"
  if [ "$PM" = apt ]; then
    pkg_update
    run "${SUDO[@]}" apt-get install -y "$package"
  else
    run "${SUDO[@]}" dnf install -y "$package"
  fi
}

_devops_install_url_binary() {
  local tool="$1" url="$2" binary="$3" tmp

  have curl || pkg_install curl
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download %s from %s\n' "$tool" "$url"
    printf '\033[0;36m[dry-run]\033[0m install %s to /usr/local/bin/%s\n' "$tool" "$binary"
    return 0
  fi

  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT

  run curl -fsSL -o "$tmp/$binary" "$url"
  run chmod 0755 "$tmp/$binary"
  run "${SUDO[@]}" install -m 0755 "$tmp/$binary" "/usr/local/bin/$binary"
}
