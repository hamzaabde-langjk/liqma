#!/usr/bin/env python3
"""
Data for the full-screen wallpaper / theme switcher.

  switcher-data.py themes       every theme with its preview image
  switcher-data.py wallpapers   the wallpapers of the current theme

Prints {"items": [{"name", "id", "image"}], "current": <index of the active one>}.
Places used (from the Omarchy theming docs): themes in /usr/share/omarchy/themes/<name>/ and
~/.config/omarchy/themes/<name>/ (preview.png), wallpapers in ~/.local/state/omarchy/current/theme/backgrounds/
and ~/.config/omarchy/backgrounds/<theme>/, the active wallpaper is ~/.local/state/omarchy/current/background.
"""
import json
import os
import re
import subprocess
import sys

HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".local/state/omarchy/current")
IMG = (".png", ".jpg", ".jpeg", ".webp", ".bmp")


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=8).stdout
    except Exception:
        return ""


def kebab(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def clean(line):
    line = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", line)
    return re.sub(r"^[\s*>\-•]+", "", line).strip()


def current_theme():
    try:
        return open(os.path.join(STATE, "theme.name")).read().strip()
    except Exception:
        return ""


def theme_dir(name):
    k = kebab(name)
    roots = [os.path.join(HOME, ".config/omarchy/themes"), "/usr/share/omarchy/themes"]
    if os.environ.get("OMARCHY_PATH"):
        roots.append(os.path.join(os.environ["OMARCHY_PATH"], "themes"))
    for r in roots:
        for cand in (k, name):
            d = os.path.join(r, cand)
            if os.path.isdir(d):
                return d
    d = run("omarchy", "theme", "dir", k).strip()
    return d if d and os.path.isdir(d) else ""


def themes():
    cur = kebab(current_theme())
    items, current = [], 0
    for line in run("omarchy", "theme", "list").splitlines():
        name = clean(line)
        if not name:
            continue
        d = theme_dir(name)
        image = ""
        for fn in ("preview.png", "preview.jpg", "preview.jpeg", "preview.webp"):
            if d and os.path.isfile(os.path.join(d, fn)):
                image = "file://" + os.path.join(d, fn)
                break
        if kebab(name) == cur:
            current = len(items)
        items.append({"name": name, "id": kebab(name), "image": image})
    return items, current


def wallpapers():
    dirs = [os.path.join(STATE, "theme/backgrounds"),
            os.path.join(HOME, ".config/omarchy/backgrounds", kebab(current_theme()))]
    seen, files = set(), []
    for d in dirs:
        if not os.path.isdir(d):
            continue
        for fn in sorted(os.listdir(d)):
            p = os.path.join(d, fn)
            real = os.path.realpath(p)
            if fn.lower().endswith(IMG) and os.path.isfile(real) and real not in seen:
                seen.add(real)
                files.append((fn, p, real))
    active = os.path.realpath(os.path.join(STATE, "background"))
    items, current = [], 0
    for fn, p, real in files:
        if real == active:
            current = len(items)
        items.append({"name": os.path.splitext(fn)[0], "id": p, "image": "file://" + p})
    return items, current


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "themes"
    items, current = wallpapers() if what == "wallpapers" else themes()
    print(json.dumps({"items": items, "current": current}, ensure_ascii=False))


if __name__ == "__main__":
    main()
