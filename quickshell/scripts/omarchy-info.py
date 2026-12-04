#!/usr/bin/env python3
# State of the Omarchy toggles and the idle timings (omarchy manual: toggles, idle & screensaver)
import json
import os
import re
import subprocess

HOME = os.path.expanduser("~")


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=4).stdout
    except Exception:
        return ""


res = {}

# night light: hyprsunset reports the current temperature (6500 = off)
m = re.search(r"\d+", run("hyprctl", "hyprsunset", "temperature"))
res["nightlight"] = bool(m and int(m.group()) < 6000)

# do not disturb (shell IPC)
res["dnd"] = "true" in run("omarchy-shell", "notifications", "dndState").lower()

# stay awake
out = run("omarchy", "toggle", "idle", "status")
awake = False
try:
    j = json.loads(out)
    vals = j.values() if isinstance(j, dict) else [j]
    awake = any(v is True or (isinstance(v, str) and v.lower() in ("on", "true", "enabled", "active", "awake")) for v in vals)
except Exception:
    awake = bool(re.search(r"\b(true|on|enabled|active)\b", out.lower()))
res["idle"] = awake

# flag files are named for the OFF state: screensaver-off, suspend-off, bar-off
tdir = os.path.join(HOME, ".local/state/omarchy/toggles")
flags = sorted(os.listdir(tdir)) if os.path.isdir(tdir) else []
res["screensaverOn"] = "screensaver-off" not in flags
res["barOn"] = "bar-off" not in flags
res["suspendOn"] = "suspend-off" not in flags

# idle timings, in seconds
sc, lk = 150, 300
try:
    idle = json.load(open(os.path.join(HOME, ".config/omarchy/shell.json"))).get("idle", {})
    sc = int(idle.get("screensaver", sc))
    lk = int(idle.get("lock", lk))
except Exception:
    pass
res["screensaver"] = sc
res["lock"] = lk

print(json.dumps(res))
