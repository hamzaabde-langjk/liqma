#!/usr/bin/env bash
# Open a plugin panel first, then run this: shows the layer surfaces Hyprland knows about.
hyprctl layers -j | python3 -c '
import json, sys
d = json.load(sys.stdin)
for mon, m in d.items():
    for lv, arr in m["levels"].items():
        for l in arr:
            print(f"{mon} level {lv}: {l[\"namespace\"]:40} {l[\"x\"]},{l[\"y\"]} {l[\"w\"]}x{l[\"h\"]}")
'
