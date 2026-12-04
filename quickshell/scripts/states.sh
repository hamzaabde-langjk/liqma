#!/usr/bin/env bash
# prints key=value lines, read by SystemControl.qml
[ "$(nmcli radio wifi 2>/dev/null)" = "enabled" ] && echo wifi=1 || echo wifi=0
bluetoothctl show 2>/dev/null | grep -q "Powered: yes" && echo bt=1 || echo bt=0
pgrep -x hyprsunset >/dev/null 2>&1 && echo night=1 || echo night=0
makoctl mode 2>/dev/null | grep -q "do-not-disturb" && echo dnd=1 || echo dnd=0
echo "power=$(powerprofilesctl get 2>/dev/null)"
