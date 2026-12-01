#!/usr/bin/env bash
# shellcheck disable=SC2329

register netmiko "Python library for network device connections"
register nornir "Python network automation framework"
register routeros-api "Python API client for MikroTik RouterOS"
register scapy "Python packet manipulation library"

_network_python_venv="${XDG_DATA_HOME:-$HOME/.local/share}/my-setup/network-python"

_network_install_python_package() {
  local package="$1"
  if [ "$PM" = apt ]; then
    pkg_install python3 python3-venv
  else
    pkg_install python3 python3-pip
  fi

  if [ "$DRY_RUN" = 1 ]; then
    run python3 -m venv "$_network_python_venv"
    run "$_network_python_venv/bin/python" -m pip install --upgrade "$package"
    printf '\033[0;36m[dry-run]\033[0m activate the environment with: source %s/bin/activate\n' "$_network_python_venv"
    return 0
  fi

  if [ ! -x "$_network_python_venv/bin/python" ]; then
    run python3 -m venv "$_network_python_venv"
  fi
  run "$_network_python_venv/bin/python" -m pip install --upgrade "$package"
  ok "$package is installed in $_network_python_venv"
  log "Activate the network Python environment with: source $_network_python_venv/bin/activate"
}

install_netmiko() {
  _network_install_python_package netmiko
}

install_nornir() {
  _network_install_python_package nornir
}

install_routeros_api() {
  _network_install_python_package routeros-api
}

install_scapy() {
  _network_install_python_package scapy
}
