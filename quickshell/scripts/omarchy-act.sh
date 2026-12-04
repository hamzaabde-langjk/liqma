#!/usr/bin/env bash
# usage: omarchy-act.sh nightlight|dnd|idle|screensaver|bar|touchpad|suspend | idle-set <screensaver|lock> <seconds>
here="$(dirname "$0")"
case "$1" in
  nightlight)  omarchy toggle nightlight ;;
  dnd)         omarchy-toggle-notification-silencing ;;
  idle)        omarchy toggle idle ;;
  screensaver) omarchy toggle screensaver ;;
  bar)         omarchy toggle bar ;;
  touchpad)    omarchy toggle touchpad ;;
  suspend)     omarchy toggle suspend ;;
  idle-set)    python3 "$here/idle-set.py" "$2" "$3" ;;
esac
