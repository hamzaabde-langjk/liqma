#!/usr/bin/env bash
# usage: action.sh wifi|bt|night|dnd|power
case "$1" in
  wifi)
    if [ "$(nmcli radio wifi)" = "enabled" ]; then nmcli radio wifi off; else nmcli radio wifi on; fi ;;
  bt)
    if bluetoothctl show | grep -q "Powered: yes"; then bluetoothctl power off; else bluetoothctl power on; fi ;;
  night)
    if pgrep -x hyprsunset >/dev/null; then pkill -x hyprsunset; else setsid -f hyprsunset -t 4000 >/dev/null 2>&1; fi ;;
  dnd)
    makoctl mode -t do-not-disturb ;;
  power)
    case "$(powerprofilesctl get)" in
      power-saver) powerprofilesctl set balanced ;;
      balanced)    powerprofilesctl set performance || powerprofilesctl set power-saver ;;
      *)           powerprofilesctl set power-saver ;;
    esac ;;
esac
