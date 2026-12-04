#!/usr/bin/env python3
# {"sinks": [...], "sources": [...]}  from pactl (PipeWire-pulse)
import json
import subprocess


def pactl(*a):
    try:
        out = subprocess.run(("pactl", "--format=json") + a, capture_output=True, text=True, timeout=4).stdout
        return json.loads(out)
    except Exception:
        return None


def pct(v):
    best = 0
    if isinstance(v, dict):
        for ch in v.values():
            p = str(ch.get("value_percent", "0%")).rstrip("%")
            if p.isdigit():
                best = max(best, int(p))
    return best


info = pactl("info") or {}
dsink = info.get("default_sink_name", "")
dsrc = info.get("default_source_name", "")


def collect(kind, default):
    out = []
    for s in pactl("list", kind) or []:
        name = s.get("name", "")
        if name.endswith(".monitor"):
            continue
        out.append({"name": name, "desc": s.get("description", name), "volume": pct(s.get("volume")),
                    "mute": bool(s.get("mute")), "default": name == default})
    return out


print(json.dumps({"sinks": collect("sinks", dsink), "sources": collect("sources", dsrc)}))
