#!/usr/bin/env bash
# shellcheck disable=SC2329

register rofi "Application launcher"
register google-chrome "Google Chrome browser"
register microsoft-edge "Microsoft Edge browser"
register rustdesk "RustDesk remote desktop"
register mister-download-manager "Mister Download Manager"

_general_require_amd64() {
  if [ "$(get_arch)" != amd64 ]; then
    warn "$1 currently provides Linux packages for x86_64 only"
    return 1
  fi
}

_general_chrome_apt_repository() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
    -o /etc/apt/keyrings/google-chrome.asc
  write_root_file /etc/apt/sources.list.d/google-chrome.sources <<'EOF'
Types: deb
URIs: https://dl.google.com/linux/chrome/deb/
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/google-chrome.asc
EOF
  pkg_refresh
  pkg_install google-chrome-stable
}

_general_chrome_dnf_repository() {
  write_root_file /etc/yum.repos.d/google-chrome.repo <<'EOF'
[google-chrome]
name=google-chrome
baseurl=https://dl.google.com/linux/chrome/rpm/stable/$basearch
enabled=1
gpgcheck=1
gpgkey=https://dl.google.com/linux/linux_signing_key.pub
EOF
  pkg_install google-chrome-stable
}

install_google_chrome() {
  _general_require_amd64 "Google Chrome" || return 1
  if [ "${FORCE:-0}" != 1 ] && { have google-chrome || have google-chrome-stable; }; then
    ok "Google Chrome is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    _general_chrome_apt_repository
  else
    _general_chrome_dnf_repository
  fi
}

_general_edge_apt_repository() {
  pkg_install ca-certificates curl
  run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
  run "${SUDO[@]}" curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
    -o /etc/apt/keyrings/microsoft-edge.asc
  write_root_file /etc/apt/sources.list.d/microsoft-edge.sources <<'EOF'
Types: deb
URIs: https://packages.microsoft.com/repos/edge
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/microsoft-edge.asc
EOF
  pkg_refresh
  pkg_install microsoft-edge-stable
}

_general_edge_dnf_repository() {
  write_root_file /etc/yum.repos.d/microsoft-edge.repo <<'EOF'
[microsoft-edge]
name=Microsoft Edge
baseurl=https://packages.microsoft.com/yumrepos/edge
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
  pkg_install microsoft-edge-stable
}

install_microsoft_edge() {
  _general_require_amd64 "Microsoft Edge" || return 1
  if [ "${FORCE:-0}" != 1 ] && { have microsoft-edge || have microsoft-edge-stable; }; then
    ok "Microsoft Edge is already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    _general_edge_apt_repository
  else
    _general_edge_dnf_repository
  fi
}

install_rofi() {
  if [ "${FORCE:-0}" != 1 ] && have rofi; then
    ok "rofi is already installed; skipping"
    return 0
  fi
  pkg_install rofi
}

install_rustdesk() {
  if [ "${FORCE:-0}" != 1 ] && have rustdesk; then
    ok "RustDesk is already installed; skipping"
    return 0
  fi

  local arch pattern
  case "$(get_arch)" in
    amd64) arch=x86_64 ;;
    arm64) arch=aarch64 ;;
  esac
  if [ "$PM" = apt ]; then
    pattern="rustdesk-[0-9].*-${arch}\.deb$"
  else
    [ "$arch" = x86_64 ] || {
      warn "RustDesk RPM releases are currently available for x86_64 only"
      return 1
    }
    pattern="rustdesk-[0-9].*-0\.x86_64\.rpm$"
  fi

  github_install_package RustDesk rustdesk/rustdesk "$pattern"
}

install_mister_download_manager() {
  _general_require_amd64 "Mister Download Manager" || return 1
  if [ "${FORCE:-0}" != 1 ] &&
    { have misterdownloadmanager || have mister-download-manager || have MisterDownloadManager; }; then
    ok "Mister Download Manager is already installed; skipping"
    return 0
  fi

  local extension
  if [ "$PM" = apt ]; then
    extension=deb
  else
    extension=rpm
  fi
  log "Mister Download Manager is marked experimental by its upstream project"
  github_install_package "Mister Download Manager" anefzaoui/misterdownloadmanager \
    "MisterDownloadManager-[0-9].*-linux-x86_64\.${extension}$"
}
