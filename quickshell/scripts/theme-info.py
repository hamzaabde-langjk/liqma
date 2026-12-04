#!/usr/bin/env python3
# {"themes": [...], "fonts": [...], "current": "theme name"}  from the omarchy CLI
import json
import os
import re
import subprocess


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=6).stdout
    except Exception:
        return ""


def names(text):
    out = []
    for line in text.splitlines():
        line = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", line)       # colours
        line = re.sub(r"^[\s*>\-•]+", "", line).strip()
        if line:
            out.append(line)
    return out


cur = ""
try:
    cur = open(os.path.expanduser("~/.local/state/omarchy/current/theme.name")).read().strip()
except Exception:
    pass

print(json.dumps({"themes": names(run("omarchy", "theme", "list")),
                  "fonts": names(run("omarchy", "font", "list")),
                  "current": cur}))
