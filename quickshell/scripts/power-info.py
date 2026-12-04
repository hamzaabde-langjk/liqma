#!/usr/bin/env python3
# {"bat": %|null, "status": str, "ac": bool, "profile": str, "profiles": [str]}
import glob
import json
import re
import subprocess


def read(p):
    try:
        return open(p).read().strip()
    except Exception:
        return ""


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=4).stdout
    except Exception:
        return ""


bat, status = None, ""
for d in sorted(glob.glob("/sys/class/power_supply/BAT*")):
    c = read(d + "/capacity")
    if c.isdigit():
        bat, status = int(c), read(d + "/status")
        break

ac = any(read(p) == "1" for p in glob.glob("/sys/class/power_supply/A*/online"))
profile = run("powerprofilesctl", "get").strip()
profiles = re.findall(r"^[ *]*([a-z-]+):\s*$", run("powerprofilesctl", "list"), re.M)
print(json.dumps({"bat": bat, "status": status, "ac": ac, "profile": profile, "profiles": profiles}))
