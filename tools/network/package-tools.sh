#!/usr/bin/env bash
# shellcheck disable=SC2329

register mtr "Combined traceroute and ping"
register traceroute "Trace network routes"
register dig "Query DNS records"
register whois "Query WHOIS records"
register iproute2 "IP and socket utilities"
register ethtool "Inspect and configure network interfaces"
register socat "Network relay utility"
register netcat "Test TCP and UDP connections"
register tcpdump "Command-line packet capture"
register wireshark "Wireshark GUI and tshark CLI"
register nmap "Network discovery and port scanner"
register arp-scan "Discover hosts on a local network"
register iperf3 "Measure network throughput"
register iftop "Per-connection bandwidth monitor"
register bmon "Bandwidth monitor"
register speedtest-cli "Command-line internet speed test"
register minicom "Serial terminal"
register picocom "Minimal serial terminal"
register wireguard-tools "WireGuard command-line tools"
register sshuttle "VPN tunnel over SSH"
register snmpwalk "Query SNMP agents"

_network_install_package_tool() {
  local command_name="$1"
  shift
  if [ "${FORCE:-0}" != 1 ] && have "$command_name"; then
    ok "$command_name is already installed; skipping"
    return 0
  fi
  pkg_install "$@"
}

_network_add_user_to_group() {
  local group="$1" username
  username="$(id -un)"
  [ "$username" != root ] || return 0

  if id -nG "$username" | tr ' ' '\n' | grep -qxF "$group"; then
    return 0
  fi

  if [ "$DRY_RUN" = 1 ]; then
    run "${SUDO[@]}" usermod -aG "$group" "$username"
    warn "Log out and back in for the $group group change to take effect"
    return 0
  fi

  getent group "$group" >/dev/null || {
    warn "The required group does not exist: $group"
    return 1
  }
  run "${SUDO[@]}" usermod -aG "$group" "$username"
  warn "Log out and back in for the $group group change to take effect"
}

_network_set_wireshark_capture_access() {
  if [ "$PM" = apt ]; then
    have debconf-set-selections || pkg_install debconf-utils
    if [ "$DRY_RUN" = 1 ]; then
      run "${SUDO[@]}" debconf-set-selections
    else
      printf '%s\n' 'wireshark-common wireshark-common/install-setuid boolean true' |
        run "${SUDO[@]}" debconf-set-selections
    fi
  fi
}

_network_install_tshark() {
  _network_set_wireshark_capture_access
  if [ "$PM" = apt ]; then
    if [ "${FORCE:-0}" = 1 ] || ! have tshark; then
      pkg_install tshark
    fi
    run "${SUDO[@]}" dpkg-reconfigure --frontend=noninteractive wireshark-common
  elif [ "${FORCE:-0}" = 1 ] || ! have tshark; then
    pkg_install wireshark-cli
  fi
}

install_mtr() {
  _network_install_package_tool mtr mtr
}

install_traceroute() {
  _network_install_package_tool traceroute traceroute
}

install_dig() {
  if [ "$PM" = apt ]; then
    _network_install_package_tool dig dnsutils
  else
    _network_install_package_tool dig bind-utils
  fi
}

install_whois() {
  _network_install_package_tool whois whois
}

install_iproute2() {
  if [ "${FORCE:-0}" != 1 ] && have ip && have ss; then
    ok "iproute2 is already installed; skipping"
    return 0
  fi
  if [ "$PM" = apt ]; then
    pkg_install iproute2
  else
    pkg_install iproute
  fi
}

install_ethtool() {
  _network_install_package_tool ethtool ethtool
}

install_socat() {
  _network_install_package_tool socat socat
}

install_netcat() {
  if [ "$PM" = apt ]; then
    _network_install_package_tool nc netcat-openbsd
  else
    _network_install_package_tool nc nmap-ncat
  fi
}

install_tcpdump() {
  _network_install_package_tool tcpdump tcpdump
}

install_wireshark() {
  _network_install_tshark
  if [ "${FORCE:-0}" = 1 ] || ! have wireshark; then
    pkg_install wireshark
  else
    ok "Wireshark is already installed; skipping package installation"
  fi
  _network_add_user_to_group wireshark
}

install_nmap() {
  _network_install_package_tool nmap nmap
}

install_arp_scan() {
  _network_install_package_tool arp-scan arp-scan
}

install_iperf3() {
  _network_install_package_tool iperf3 iperf3
}

install_iftop() {
  _network_install_package_tool iftop iftop
}

install_bmon() {
  _network_install_package_tool bmon bmon
}

install_speedtest_cli() {
  _network_install_package_tool speedtest-cli speedtest-cli
}

install_minicom() {
  _network_install_package_tool minicom minicom
}

install_picocom() {
  _network_install_package_tool picocom picocom
}

install_wireguard_tools() {
  _network_install_package_tool wg wireguard-tools
}

install_sshuttle() {
  _network_install_package_tool sshuttle sshuttle
}

install_snmpwalk() {
  if [ "$PM" = apt ]; then
    _network_install_package_tool snmpwalk snmp
  else
    _network_install_package_tool snmpwalk net-snmp-utils
  fi
}
