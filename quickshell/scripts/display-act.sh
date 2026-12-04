#!/usr/bin/env bash
# usage: display-act.sh brightness <percent> | scale <scale> <monitor> | night
# Omarchy 4 / Hyprland 0.56 use a Lua config: `hyprctl keyword` is rejected (and still exits 0),
# so the scale goes through Omarchy's own command, which applies it with `hyprctl eval`
# and also saves it in ~/.config/hypr/monitors.lua.
case "$1" in
  brightness) brightnessctl -q set "$2%" ;;
  scale)
    if command -v omarchy-hyprland-monitor-scaling >/dev/null 2>&1; then
      omarchy-hyprland-monitor-scaling "$2"
    else
      hyprctl eval "hl.monitor({ output = \"$3\", mode = \"preferred\", position = \"auto\", scale = $2 })"
    fi ;;
  night)
    if pgrep -x hyprsunset >/dev/null; then pkill -x hyprsunset; else setsid -f hyprsunset -t 4000 >/dev/null 2>&1; fi ;;
esac
