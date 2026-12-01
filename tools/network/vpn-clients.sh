#!/usr/bin/env bash
# shellcheck disable=SC2329

register cloudflare-warp "Cloudflare WARP client"
register tailscale "Tailscale mesh VPN client"

_general_apt_distribution() {
  case " ${ID:-} ${ID_LIKE:-} " in
    *" ubuntu "*)
      printf 'ubuntu\t%s\n' "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
      ;;
    *" debian "*)
      printf 'debian\t%s\n' "${VERSION_CODENAME:-}"
      ;;
    *)
      warn "Unable to determine a supported Debian or Ubuntu repository for ${ID:-unknown}"
      return 1
      ;;
  esac
}

_cloudflare_warp_apt_repository() {
  local repository_info distribution codename
  repository_info="$(_general_apt_distribution)" || return 1
  distribution="${repository_info%%$'\t'*}"
  codename="${repository_info#*$'\t'}"
  [ -n "$codename" ] || {
    warn "Could not determine the Debian or Ubuntu codename for Cloudflare WARP"
    return 1
  }

  pkg_install ca-certificates curl gnupg
  run "${SUDO[@]}" install -m 0755 -d /usr/share/keyrings
  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and dearmor the Cloudflare WARP signing key\n'
  else
    local key_tmp
    key_tmp="$(mktemp)"
    # shellcheck disable=SC2064
    trap "rm -f '$key_tmp'" EXIT
    curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg | gpg --yes --dearmor > "$key_tmp"
    run "${SUDO[@]}" install -m 0644 "$key_tmp" /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg
  fi
  write_root_file /etc/apt/sources.list.d/cloudflare-client.list <<EOF
deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${codename} main
EOF
  pkg_refresh
  pkg_install cloudflare-warp
}

_cloudflare_warp_dnf_repository() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" rpm --import https://pkg.cloudflareclient.com/pubkey.gpg
  run "${SUDO[@]}" curl -fsSL https://pkg.cloudflareclient.com/cloudflare-warp-ascii.repo \
    -o /etc/yum.repos.d/cloudflare-warp.repo
  pkg_install cloudflare-warp
}

install_cloudflare_warp() {
  if [ "${FORCE:-0}" != 1 ] && have warp-cli; then
    ok "Cloudflare WARP is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    _cloudflare_warp_apt_repository || return 1
  else
    _cloudflare_warp_dnf_repository || return 1
  fi
  log "Cloudflare WARP is not registered or connected automatically"
}

_tailscale_apt_repository() {
  local repository_info distribution codename repository
  repository_info="$(_general_apt_distribution)" || return 1
  distribution="${repository_info%%$'\t'*}"
  codename="${repository_info#*$'\t'}"
  [ -n "$codename" ] || {
    warn "Could not determine the Debian or Ubuntu codename for Tailscale"
    return 1
  }

  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /usr/share/keyrings
  run "${SUDO[@]}" curl -fsSL \
    "https://pkgs.tailscale.com/stable/${distribution}/${codename}.noarmor.gpg" \
    -o /usr/share/keyrings/tailscale-archive-keyring.gpg
  repository="https://pkgs.tailscale.com/stable/${distribution}/${codename}.tailscale-keyring.list"
  run "${SUDO[@]}" curl -fsSL "$repository" -o /etc/apt/sources.list.d/tailscale.list
  pkg_refresh
  pkg_install tailscale
}

_tailscale_dnf_repository() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" curl -fsSL https://pkgs.tailscale.com/stable/fedora/tailscale.repo \
    -o /etc/yum.repos.d/tailscale.repo
  pkg_install tailscale
}

install_tailscale() {
  if [ "${FORCE:-0}" != 1 ] && have tailscale; then
    ok "Tailscale is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    _tailscale_apt_repository || return 1
  else
    _tailscale_dnf_repository || return 1
  fi
  log "Tailscale installation does not automatically join a tailnet"
}
