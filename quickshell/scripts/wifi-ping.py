#!/usr/bin/env python3
# usage: wifi-ping.py <gateway>   ->  {"ping": avg_ms|null, "loss": percent|null}
import json
import re
import subprocess
import sys

gw = sys.argv[1] if len(sys.argv) > 1 else ""
res = {"ping": None, "loss": None}
if gw:
    try:
        out = subprocess.run(["ping", "-c", "3", "-i", "0.2", "-W", "1", gw],
                             capture_output=True, text=True, timeout=6).stdout
        m = re.search(r"(\d+(?:\.\d+)?)% packet loss", out)
        if m:
            res["loss"] = float(m.group(1))
        m = re.search(r"= [\d.]+/([\d.]+)/", out)
        if m:
            res["ping"] = float(m.group(1))
    except Exception:
        pass
print(json.dumps(res))
