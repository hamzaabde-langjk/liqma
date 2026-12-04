#!/usr/bin/env bash
# usage: bt-act.sh power on|off | connect MAC | disconnect MAC | pair MAC | scan
case "$1" in
  power)      bluetoothctl power "$2" ;;
  connect)    bluetoothctl connect "$2" ;;
  disconnect) bluetoothctl disconnect "$2" ;;
  pair)       bluetoothctl pair "$2" && bluetoothctl trust "$2" && bluetoothctl connect "$2" ;;
  scan)       bluetoothctl --timeout 8 scan on ;;
esac
