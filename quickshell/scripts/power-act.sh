#!/usr/bin/env bash
# usage: power-act.sh profile <name> | lock | suspend | reboot | poweroff
case "$1" in
  profile)  powerprofilesctl set "$2" ;;
  lock)     loginctl lock-session ;;
  suspend)  systemctl suspend ;;
  reboot)   systemctl reboot ;;
  poweroff) systemctl poweroff ;;
esac
