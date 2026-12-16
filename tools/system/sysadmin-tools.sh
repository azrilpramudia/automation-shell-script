#!/usr/bin/env bash
# shellcheck disable=SC2329

register htop "Interactive process viewer"
register btop "Resource monitor"
register iotop "Monitor disk I/O by process"
register glances "System monitoring dashboard"
register ncdu "Analyze disk usage"
register lsof "List open files"
register strace "Trace system calls"
register sysstat "System performance statistics"
register fail2ban "Block repeated authentication attempts"
register firewall "Install the distro's firewall frontend"
register lynis "System security auditing"
register ssh-audit "Audit SSH server configuration"
register certbot "Manage Let's Encrypt certificates"
register rsync "Synchronize files"
register restic "Encrypted backup tool"
register borgbackup "Deduplicating encrypted backup tool"
register rclone "Synchronize files with cloud storage"
register smartmontools "Inspect disk SMART health"
register lvm2 "Logical volume management"
register parted "Manage disk partitions"
register kvm "KVM, libvirt, and virt-manager"
register vagrant "Automate virtual machine provisioning"
register mosh "Roaming remote shell"
register openssh-server "OpenSSH server"
register cockpit "Web-based server management"
register ripgrep "Fast recursive text search"
register fd "Fast file finder"
register fzf "Fuzzy finder"
register bat "Syntax-highlighted cat replacement"
register eza "Modern ls replacement"
register zoxide "Smarter directory navigation"
register tldr "Concise command-line help"

_sysadmin_install_package() {
  local command_name="$1"
  shift
  if [ "${FORCE:-0}" != 1 ] && have "$command_name"; then
    ok "$command_name is already installed; skipping"
    return 0
  fi
  pkg_install "$@"
}

_sysadmin_package_installed() {
  if [ "$PM" = apt ]; then
    dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null | grep -qx installed
  else
    rpm -q "$1" >/dev/null 2>&1
  fi
}

install_htop() {
  _sysadmin_install_package htop htop
}

install_btop() {
  _sysadmin_install_package btop btop
}

install_iotop() {
  _sysadmin_install_package iotop iotop
}

install_glances() {
  _sysadmin_install_package glances glances
}

install_ncdu() {
  _sysadmin_install_package ncdu ncdu
}

install_lsof() {
  _sysadmin_install_package lsof lsof
}

install_strace() {
  _sysadmin_install_package strace strace
}

install_sysstat() {
  _sysadmin_install_package iostat sysstat
}

install_fail2ban() {
  _sysadmin_install_package fail2ban-client fail2ban
}

install_firewall() {
  if [ "$PM" = apt ]; then
    _sysadmin_install_package ufw ufw
    log "UFW is installed only; firewall rules are not changed or enabled"
  else
    _sysadmin_install_package firewall-cmd firewalld
    log "Firewalld is installed only; firewall rules are not changed"
  fi
}

install_lynis() {
  _sysadmin_install_package lynis lynis
}

install_ssh_audit() {
  _sysadmin_install_package ssh-audit ssh-audit
}

install_certbot() {
  _sysadmin_install_package certbot certbot
}

install_rsync() {
  _sysadmin_install_package rsync rsync
}

install_restic() {
  _sysadmin_install_package restic restic
}

install_borgbackup() {
  _sysadmin_install_package borg borgbackup
}

install_rclone() {
  _sysadmin_install_package rclone rclone
}

install_smartmontools() {
  _sysadmin_install_package smartctl smartmontools
}

install_lvm2() {
  _sysadmin_install_package lvm lvm2
}

install_parted() {
  _sysadmin_install_package parted parted
}

install_kvm() {
  if [ "${FORCE:-0}" != 1 ] && have virsh && have virt-manager; then
    ok "KVM, libvirt, and virt-manager are already installed; skipping"
    return 0
  fi

  if [ "$PM" = apt ]; then
    pkg_install qemu-system-x86 libvirt-daemon-system libvirt-clients virt-manager
  else
    pkg_install @virtualization
  fi
  log "Virtualization packages are installed; services and user group membership are not changed"
}

install_vagrant() {
  if [ "${FORCE:-0}" != 1 ] && have vagrant; then
    ok "Vagrant is already installed; skipping"
    return 0
  fi
  _hashicorp_install vagrant
}

install_mosh() {
  _sysadmin_install_package mosh mosh
}

install_openssh_server() {
  _sysadmin_install_package sshd openssh-server
}

install_cockpit() {
  if [ "${FORCE:-0}" != 1 ] && _sysadmin_package_installed cockpit; then
    ok "Cockpit is already installed; skipping"
    return 0
  fi
  pkg_install cockpit
  log "Cockpit is installed only; cockpit.socket is not enabled"
}

install_ripgrep() {
  _sysadmin_install_package rg ripgrep
}

install_fd() {
  if [ "$PM" = apt ]; then
    _sysadmin_install_package fdfind fd-find
    log "On Debian, the fd command is named fdfind"
  else
    _sysadmin_install_package fd fd-find
  fi
}

install_fzf() {
  _sysadmin_install_package fzf fzf
}

install_bat() {
  if [ "$PM" = apt ]; then
    _sysadmin_install_package batcat bat
    log "On Debian, the bat command is named batcat"
  else
    _sysadmin_install_package bat bat
  fi
}

install_eza() {
  _sysadmin_install_package eza eza
}

install_zoxide() {
  _sysadmin_install_package zoxide zoxide
}

install_tldr() {
  if [ "${FORCE:-0}" != 1 ] && { have tldr || [ -x "$HOME/.local/bin/tldr" ]; }; then
    ok "tldr is already installed; skipping"
    return 0
  fi

  have pipx || pkg_install pipx
  if [ "${FORCE:-0}" = 1 ]; then
    run pipx install --force tldr
  else
    run pipx install tldr
  fi
  local rc line="export PATH=\"\$HOME/.local/bin:\$PATH\""
  for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$rc" ] || continue    # do not create rc files
    [ -L "$rc" ] && continue    # do not modify dotfiles-managed symlinks
    append_once "$rc" "$line"
  done
  log "If ~/.local/bin is not in PATH, add it in your dotfiles"
}
