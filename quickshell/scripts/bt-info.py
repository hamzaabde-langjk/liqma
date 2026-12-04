#!/usr/bin/env python3
# Bluetooth state as one JSON line (bluetoothctl)
import json
import re
import subprocess


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=4).stdout
    except Exception:
        return ""


show = run("bluetoothctl", "show")
res = {"powered": "Powered: yes" in show, "name": "", "paired": [], "nearby": []}
m = re.search(r"Alias: (.+)", show)
if m:
    res["name"] = m.group(1).strip()

devices = []
for line in run("bluetoothctl", "devices").splitlines():
    m = re.match(r"Device ([0-9A-Fa-f:]{17}) (.+)", line.strip())
    if m:
        devices.append((m.group(1), m.group(2)))

for mac, name in devices[:16]:
    info = run("bluetoothctl", "info", mac)
    paired = "Paired: yes" in info
    d = {"mac": mac, "name": name, "connected": "Connected: yes" in info, "battery": None}
    b = re.search(r"Battery Percentage: 0x[0-9a-fA-F]+ \((\d+)\)", info)
    if b:
        d["battery"] = int(b.group(1))
    (res["paired"] if paired else res["nearby"]).append(d)

res["paired"].sort(key=lambda d: (not d["connected"], d["name"].lower()))
print(json.dumps(res))
