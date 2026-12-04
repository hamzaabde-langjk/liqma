#!/usr/bin/env python3
# {"monitors": [{name,w,h,hz,scale}], "brightness": %|null, "night": bool}
import json
import subprocess


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=4).stdout
    except Exception:
        return ""


mons = []
try:
    for m in json.loads(run("hyprctl", "monitors", "-j")):
        hz = m.get("refreshRate", 60)
        mons.append({"name": m.get("name", ""), "w": m.get("width", 0), "h": m.get("height", 0),
                     "hz": round(hz, 1), "scale": round(m.get("scale", 1), 2),
                     "mode": "%dx%d@%.3f" % (m.get("width", 0), m.get("height", 0), hz),
                     "pos": "%dx%d" % (m.get("x", 0), m.get("y", 0))})
except Exception:
    pass

bright = None
f = run("brightnessctl", "-m").strip().split(",")
if len(f) >= 4 and f[3].endswith("%") and f[3][:-1].isdigit():
    bright = int(f[3][:-1])

night = subprocess.run(["pgrep", "-x", "hyprsunset"], capture_output=True).returncode == 0
print(json.dumps({"monitors": mons, "brightness": bright, "night": night}))
