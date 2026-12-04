#!/usr/bin/env bash
# usage: theme-act.sh theme <name> | font <name>
case "$1" in
  theme) omarchy theme set "$2" ;;
  font)  omarchy font set "$2" ;;
esac
