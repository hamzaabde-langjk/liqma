#!/usr/bin/env python3
# usage: idle-set.py screensaver|lock <seconds>   -> edits the idle block of ~/.config/omarchy/shell.json
import json
import os
import shutil
import sys

key, secs = sys.argv[1], int(sys.argv[2])
if key not in ("screensaver", "lock"):
    sys.exit("unknown key " + key)

path = os.path.expanduser("~/.config/omarchy/shell.json")
try:
    data = json.load(open(path))
except FileNotFoundError:
    data = {"version": 1}
except Exception as e:
    sys.exit("cannot read %s: %s" % (path, e))

bak = path + ".zephyr-bak"
if os.path.exists(path) and not os.path.exists(bak):
    shutil.copy(path, bak)

data.setdefault("idle", {})[key] = secs
tmp = path + ".tmp"
with open(tmp, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)          # the shell reloads the file by itself
print("idle.%s = %ds" % (key, secs))
