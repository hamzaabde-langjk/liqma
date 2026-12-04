#!/usr/bin/env python3
# {"bat": %|null, "status": "Charging|Discharging|Full|...", "cpu": %, "ram": %, "temp": C|null}
import glob
import json
import time


def read(p):
    try:
        return open(p).read().strip()
    except Exception:
        return ""


bat, status = None, ""
for d in sorted(glob.glob("/sys/class/power_supply/BAT*")):
    c = read(d + "/capacity")
    if c.isdigit():
        bat, status = int(c), read(d + "/status")
        break


def snap():
    v = list(map(int, read("/proc/stat").splitlines()[0].split()[1:]))
    return v[3] + v[4], sum(v)          # idle + iowait, total


try:
    i1, t1 = snap()
    time.sleep(0.25)
    i2, t2 = snap()
    cpu = 0 if t2 - t1 <= 0 else round(100 * (1 - (i2 - i1) / (t2 - t1)))
except Exception:
    cpu = 0

mem = {}
for line in read("/proc/meminfo").splitlines():
    k, _, v = line.partition(":")
    parts = v.split()
    if parts:
        mem[k] = int(parts[0])
ram = round(100 * (1 - mem.get("MemAvailable", 0) / mem["MemTotal"])) if mem.get("MemTotal") else 0

temp = None
for z in glob.glob("/sys/class/thermal/thermal_zone*/temp"):
    t = read(z)
    if t.lstrip("-").isdigit():
        temp = max(temp if temp is not None else 0, int(t) // 1000)

print(json.dumps({"bat": bat, "status": status, "cpu": cpu, "ram": ram, "temp": temp}))
