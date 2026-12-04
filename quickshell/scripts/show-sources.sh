#!/usr/bin/env bash
# Prints the shared Omarchy panel components so the liquid patch can be written exactly.
D=/usr/share/omarchy/shell/Ui
for f in KeyboardPanel BorderSurface; do
  echo "=================== $f.qml"
  cat "$D/$f.qml"
done
