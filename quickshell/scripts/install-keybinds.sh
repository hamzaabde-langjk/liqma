#!/usr/bin/env bash
# Keys for the Liqma switchers, written into ~/.config/hypr/bindings.lua (Omarchy 4 / Hyprland Lua config).
#
#   install-keybinds.sh install   add the keys (replaces an older Liqma block, keeps everything else)
#   install-keybinds.sh remove    take the block out again
#   install-keybinds.sh show      print the block that would be written
#
#   SUPER + ALT + T   theme switcher
#   SUPER + ALT + P   wallpaper (background) switcher
#
# The keys call Hyprland global shortcuts that the running shell registers (GlobalShortcut "liqma:theme" and
# "liqma:wallpaper"), so no process is started and nothing depends on which Quickshell instance is running.
# To use other keys, change THEME_KEY / WALL_KEY below (or export them) and run install again.
set -u

ACTION="${1:-install}"
FILE="${LIQMA_BINDINGS:-$HOME/.config/hypr/bindings.lua}"
THEME_KEY="${THEME_KEY:-SUPER + ALT + T}"
WALL_KEY="${WALL_KEY:-SUPER + ALT + P}"

python3 - "$ACTION" "$FILE" "$THEME_KEY" "$WALL_KEY" << 'PY'
import os
import re
import shutil
import subprocess
import sys

action, path, theme_key, wall_key = sys.argv[1:5]
START = "-- >>> liqma keybinds (written by Liqma settings, edit the keys in scripts/install-keybinds.sh)"
END = "-- <<< liqma keybinds"

block = f"""{START}
pcall(hl.unbind, "{theme_key}")
hl.bind("{theme_key}", hl.dsp.global("liqma:theme"))
pcall(hl.unbind, "{wall_key}")
hl.bind("{wall_key}", hl.dsp.global("liqma:wallpaper"))
{END}
"""

if action == "show":
    print(block, end="")
    sys.exit(0)
if action not in ("install", "remove"):
    sys.exit("usage: install-keybinds.sh install | remove | show")

existed = os.path.exists(path)
text = open(path).read() if existed else ""

# drop an older block of ours
text = re.sub(re.escape(START).replace("written by Liqma settings, edit the keys in scripts/install-keybinds\\.sh", ".*?") + r".*?" + re.escape(END) + r"\n?",
              "", text, flags=re.S)
text = re.sub(r"-- >>> liqma keybinds.*?-- <<< liqma keybinds\n?", "", text, flags=re.S)

if action == "install":
    if existed and not os.path.exists(path + ".liqma-bak"):
        shutil.copy(path, path + ".liqma-bak")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if text and not text.endswith("\n"):
        text += "\n"
    text += ("\n" if text else "") + block
else:
    if not existed:
        print("nothing to remove: " + path + " does not exist")
        sys.exit(0)

tmp = path + ".tmp"
with open(tmp, "w") as f:
    f.write(text)
os.replace(tmp, path)

msg = "Keys installed: %s = theme, %s = wallpaper" % (theme_key, wall_key) if action == "install" else "Keys removed"
if action == "install" and not existed:
    msg += " (bindings.lua did not exist, I created it; if Hyprland does not load it, tell me)"
print(msg)

# make Hyprland read the file now
try:
    out = subprocess.run(["hyprctl", "reload"], capture_output=True, text=True, timeout=8)
    if out.returncode == 0:
        print("hyprctl reload: " + (out.stdout.strip() or "ok"))
    else:
        print("hyprctl reload failed: " + (out.stderr.strip() or out.stdout.strip()))
except FileNotFoundError:
    print("hyprctl not found: reload Hyprland yourself")
PY
