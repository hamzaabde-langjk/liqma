#!/usr/bin/env bash
# usage: wifi-act.sh radio on|off | rescan | up <conn> | down <conn> | connect <ssid> [password]
#        wifi-act.sh dns dhcp|cloudflare|google|custom <conn> ["servers"]
case "$1" in
  radio)   nmcli radio wifi "$2" ;;
  rescan)  nmcli device wifi rescan ;;
  up)      nmcli connection up id "$2" ;;
  down)    nmcli connection down id "$2" ;;
  connect)
    if [ -n "$3" ]; then nmcli device wifi connect "$2" password "$3"; else nmcli device wifi connect "$2"; fi ;;
  dns)
    conn="$3"
    case "$2" in
      dhcp)       nmcli connection modify "$conn" ipv4.dns "" ipv4.ignore-auto-dns no ;;
      cloudflare) nmcli connection modify "$conn" ipv4.dns "1.1.1.1 1.0.0.1" ipv4.ignore-auto-dns yes ;;
      google)     nmcli connection modify "$conn" ipv4.dns "8.8.8.8 8.8.4.4" ipv4.ignore-auto-dns yes ;;
      custom)     nmcli connection modify "$conn" ipv4.dns "${4//,/ }" ipv4.ignore-auto-dns yes ;;
    esac
    nmcli connection up id "$conn" ;;
esac
