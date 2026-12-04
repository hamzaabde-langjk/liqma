# Liqma (Zephyr): a liquid shell for Omarchy

A Quickshell shell for Omarchy 4 on Hyprland. The bar, the sidebars and every window are made of
moving water, they react to your music, and almost everything is controlled from one settings window.

Made as an add-on to an existing Quickshell project (`~/Downloads/zephyr/quickshell`). It never overwrites your
own `shell.qml`, `Config.qml`, `Colors.qml` or `cava.conf`.

> **Honest note.** This was written without being able to run Quickshell. The scripts and the layout maths were
> tested, the QML was checked for syntax, but the first real run is yours. If something is wrong, run
> `qs -c ~/Downloads/zephyr/quickshell/ -n` in a terminal and read the messages (see Troubleshooting).

---

### how it look like 

https://github.com/user-attachments/assets/886ae143-ec91-47d1-960d-0b1bba0d0d60



## What you get

| Part | What it does |
|---|---|
| **Main bar** (`ZBar`) | Top **or** bottom, size 48 to 120 px. Four themes: **liquid** (water you can grab and pull with the mouse), **glass**, **solid**, **neon**. Accent colour, music (cava) effect on/off, colour that drifts with the music, and show/hide of Workspaces, Music line and Clock. |
| **Right sidebar** | A wall of water on the right edge (move the pointer there). Tubes for **volume, bass, brightness**, water buttons for mute, Wi-Fi, Bluetooth, night light, do-not-disturb, power profile. **Fish** swim in it: grab one with the mouse and pull it out and it swims over the whole screen; drop it back on the sidebar and it rejoins the school. The **PLUGINS** button lists your Omarchy plugins (ENABLED / DISABLED tabs) so you can switch them and pin them to the dock. |
| **Left dock** | Appears when the pointer touches the left edge. Clock, gauges (battery, volume, brightness, CPU, RAM, temperature), your pinned Omarchy plugins, your open windows (middle click closes one) and the **SET** button. |
| **Plugin panels** | Click a pinned plugin in the dock and you get a liquid panel instead of the default one. Native pages for **Wi-Fi, Bluetooth and Display**; every other plugin gets a details page with enable / disable / pin / open the original panel. Panels can be resized from the corner. |
| **Settings window** | Real system settings in a liquid window you can move, resize from any edge or corner, and maximize: Display (scale, brightness, night light), Sound, Network, Bluetooth, Power, Bar, Theme and fonts, Switcher, Omarchy toggles and idle times, the **Plugin store** and Liqma's own options. |
| **Plugin store** | The catalog of plugins.omarchy.org as cards (preview, author, stars, tags) with search, categories and sorting; install, enable, disable, remove. |
| **Wallpaper and theme switchers** | Full-screen pickers with nine looks (slant, fan, strips, 3D ring, spotlight, grid, stack, wheel, bubbles), chosen separately for wallpapers and themes in Settings. |

## Keys

| Key | Action |
|---|---|
| `SUPER + ALT + T` | Theme switcher |
| `SUPER + ALT + P` | Background (wallpaper) switcher |
| Mouse at the **right** screen edge | Right sidebar |
| Mouse at the **left** screen edge | Left dock (then **SET** for the settings) |
| `Esc` | Close a window, or clear the filter in a switcher |

In a switcher: left / right or scroll to move, `Enter` applies, type to filter, click a card to select it and click it
again to apply. In the grid style, up / down move a whole row.

The keys are written into `~/.config/hypr/bindings.lua` as Hyprland global shortcuts (`liqma:theme`, `liqma:wallpaper`).
Change them at the top of `scripts/install-keybinds.sh`, then run it again.

---

## Requirements

Required: `quickshell` (the `qs` command), `python3`, `qsb` (package `qt6-shadertools`).

```bash
sudo pacman -S quickshell python qt6-shadertools
```

Optional, each one only switches on its own feature: `cava` (music effects), `brightnessctl` (brightness),
`networkmanager` (Wi-Fi page), `bluez-utils` (Bluetooth page), `pipewire-pulse` (Sound page and bass),
`power-profiles-daemon`, `hyprsunset` (night light), `mako` (do not disturb), `omarchy` (themes, plugins).

## Install

```bash
cd ~/Downloads
unzip -o water-sidebar.zip -d liqma-setup
cd liqma-setup
chmod +x setup.sh
./setup.sh
```

`setup.sh` backs up your project, copies the shell, compiles the shaders, puts `Components.ZBar {}` and
`Components.WaterSidebar {}` into `Main.qml`, installs the keys and the `toggle-zephyr` command, and restarts the shell.
You can run it again at any time.

| Option | Meaning |
|---|---|
| `--dir PATH` | Your project folder (needs a `shell.qml`). Default: `$ZEPHYR_DIR` or `~/Downloads/zephyr/quickshell` |
| `--bass` | Also set up the PipeWire bass filter (adds a virtual output and makes it your default output) |
| `--no-bass` | Skip the bass question |
| `--no-keys` | Do not touch `~/.config/hypr/bindings.lua` |
| `--no-restart` | Do not restart the shell at the end |
| `--slimebar` | Keep your old `SlimeBar` in `Main.qml` instead of the new `ZBar` |
| `-y`, `--yes` | Answer yes to every question |

### The setup script

This is the whole `setup.sh` (the same file is in the zip):

```bash
#!/usr/bin/env bash
# =============================================================================
#  Liqma (Zephyr) shell - setup
#
#  Copies the shell into your Quickshell project, compiles the shaders, switches
#  Main.qml to the new bar and sidebar, installs the keys and restarts the shell.
#  Safe to run again: it keeps a backup, never overwrites your cava.conf, Config.qml,
#  Colors.qml or shell.qml, and replaces its own parts only.
#
#  Usage:  ./setup.sh [options]
#    --dir PATH      your Quickshell project (folder with shell.qml)
#                    default: $ZEPHYR_DIR or ~/Downloads/zephyr/quickshell
#    --bass          set up the PipeWire bass filter (changes your default audio output)
#    --no-bass       skip it without asking
#    --no-keys       do not touch ~/.config/hypr/bindings.lua
#    --no-restart    do not restart the shell at the end
#    --slimebar      keep your old SlimeBar in Main.qml instead of the new ZBar
#    -y, --yes       answer yes to every question
#    -h, --help      this text
# =============================================================================
set -u

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${ZEPHYR_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/zephyr/quickshell}"
BASS=ask
KEYS=yes
RESTART=yes
SLIMEBAR=no
YES=no

if [ -t 1 ]; then B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; N=$'\e[0m'; else B=; G=; Y=; R=; N=; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%s✗ %s%s\n' "$R" "$*" "$N" >&2; exit 1; }

ask() {   # ask "question" default(y|n)
    [ "$YES" = yes ] && return 0
    [ -t 0 ] || { [ "$2" = y ]; return; }
    local a; read -r -p "  $1 [$( [ "$2" = y ] && echo Y/n || echo y/N )] " a
    a="${a:-$2}"; [[ "$a" =~ ^[Yy] ]]
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dir)        DEST="${2:?--dir needs a path}"; shift ;;
        --bass)       BASS=yes ;;
        --no-bass)    BASS=no ;;
        --no-keys)    KEYS=no ;;
        --no-restart) RESTART=no ;;
        --slimebar)   SLIMEBAR=yes ;;
        -y|--yes)     YES=yes ;;
        -h|--help)    sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)            die "unknown option: $1 (try --help)" ;;
    esac
    shift
done
DEST="${DEST%/}"
STAMP="$(date +%Y%m%d-%H%M%S)"

# ----------------------------------------------------------------------------
step "1/9  Checking this computer"
[ -d "$SRC/quickshell" ] || die "run setup.sh from the unpacked folder: $SRC/quickshell is missing"
[ -f "$DEST/shell.qml" ] || die "no shell.qml in $DEST - give your project folder with --dir"
ok "project: $DEST"

QSB=""
for c in "${QSB_BIN:-}" /usr/lib/qt6/bin/qsb "$(command -v qsb 2>/dev/null)"; do
    [ -n "$c" ] && [ -x "$c" ] && { QSB="$c"; break; }
done
MISSING=0
for t in qs python3 bash; do
    command -v "$t" >/dev/null 2>&1 && ok "$t" || { warn "$t is missing (required)"; MISSING=1; }
done
[ -n "$QSB" ] && ok "qsb: $QSB" || { warn "qsb is missing (required, package qt6-shadertools)"; MISSING=1; }
[ "$MISSING" = 0 ] || die "install the required tools first:  sudo pacman -S quickshell python qt6-shadertools"

echo "  optional tools (a feature is simply disabled without its tool):"
for pair in "cava:music effects" "brightnessctl:brightness" "nmcli:Wi-Fi page" "bluetoothctl:Bluetooth page" \
            "pactl:Sound page" "powerprofilesctl:power profiles" "hyprctl:Hyprland" "omarchy:theme, plugins" \
            "hyprsunset:night light" "makoctl:do not disturb" "xdg-open:GitHub links"; do
    t="${pair%%:*}"
    command -v "$t" >/dev/null 2>&1 && ok "$t  (${pair#*:})" || warn "$t not found  (${pair#*:})"
done

# ----------------------------------------------------------------------------
step "2/9  Backup"
BACKUP="$DEST.backup-$STAMP.tar.gz"
if tar czf "$BACKUP" -C "$(dirname "$DEST")" "$(basename "$DEST")" 2>/dev/null; then
    ok "saved your project as $BACKUP"
else
    warn "could not make a backup (continuing)"
fi

# ----------------------------------------------------------------------------
step "3/9  Cleaning names that break Quickshell"
# a file name with a space or a bracket (for example "Main (Copy).qml") breaks the whole config
TRASH="$HOME/.cache/liqma/moved-$STAMP"
BAD="$(find "$DEST" \( -name '*[ ()]*' \) -not -path '*/.git/*' 2>/dev/null)"
if [ -n "$BAD" ]; then
    mkdir -p "$TRASH"
    while IFS= read -r f; do
        mv --backup=numbered -- "$f" "$TRASH/" && warn "moved out of the project: ${f#$DEST/}"
    done <<< "$BAD"
    ok "moved to $TRASH"
else
    ok "no odd file names"
fi
for old in components/WaterCardBackground.qml components/PluginStore.qml components/PluginFrame.qml \
           components/WaterFrame.frag components/WaterFrame.frag.qsb; do
    [ -e "$DEST/$old" ] && rm -f "$DEST/$old" && warn "removed an old file: $old"
done

# ----------------------------------------------------------------------------
step "4/9  Copying the shell"
KEEP_CAVA=""
[ -f "$DEST/cava.conf" ] && { KEEP_CAVA="$(mktemp)"; cp "$DEST/cava.conf" "$KEEP_CAVA"; }
cp -r "$SRC/quickshell/." "$DEST/" || die "copy failed"
[ -n "$KEEP_CAVA" ] && { cp "$KEEP_CAVA" "$DEST/cava.conf"; rm -f "$KEEP_CAVA"; ok "kept your cava.conf"; }
chmod +x "$DEST"/scripts/* 2>/dev/null
ok "$(find "$SRC/quickshell" -type f | wc -l) files copied"

# ----------------------------------------------------------------------------
step "5/9  Compiling the shaders"
FAIL=0
for name in SlimeShader BarFlat WaterPanel WaterSlider WaterTile WaterCard CardImage FishLayer; do
    f="$DEST/components/$name.frag"
    if [ ! -f "$f" ]; then warn "$name.frag is missing"; FAIL=1; continue; fi
    if out="$("$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 "$f" -o "$f.qsb" 2>&1)"; then
        ok "$name"
    else
        warn "$name failed:"; printf '%s\n' "$out" | sed 's/^/      /'; FAIL=1
    fi
done
[ "$FAIL" = 0 ] || warn "some shaders failed: the parts that use them will be blank. Send the messages above to get help."

# ----------------------------------------------------------------------------
step "6/9  Main.qml"
MAIN="$DEST/Main.qml"
if [ -f "$MAIN" ]; then
    [ -f "$MAIN.liqma-bak" ] || cp "$MAIN" "$MAIN.liqma-bak"
    if [ "$SLIMEBAR" = no ] && grep -q 'Components\.SlimeBar *{}' "$MAIN"; then
        sed -i 's/Components\.SlimeBar *{}/Components.ZBar {}/' "$MAIN"
        ok "SlimeBar -> ZBar (back: restore Main.qml.liqma-bak)"
    fi
    if ! grep -q 'Components\.WaterSidebar' "$MAIN"; then
        if grep -q 'Components\.\(ZBar\|SlimeBar\) *{}' "$MAIN"; then
            sed -i '/Components\.\(ZBar\|SlimeBar\) *{}/a\    Components.WaterSidebar {}' "$MAIN"
            ok "added Components.WaterSidebar {}"
        else
            warn "add this line to Main.qml yourself:   Components.WaterSidebar {}"
        fi
    else
        ok "WaterSidebar is already in Main.qml"
    fi
else
    warn "no Main.qml in the project: add  Components.ZBar {}  and  Components.WaterSidebar {}  yourself"
fi

# ----------------------------------------------------------------------------
step "7/9  The toggle command"
mkdir -p "$HOME/.local/bin"
install -m 755 "$DEST/scripts/toggle-zephyr" "$HOME/.local/bin/toggle-zephyr" && ok "~/.local/bin/toggle-zephyr"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) warn "~/.local/bin is not in your PATH" ;; esac

# ----------------------------------------------------------------------------
step "8/9  Optional: bass filter and keys"
if [ "$BASS" = ask ]; then
    if [ -f "$SRC/config_pipewire/zephyr-bass.conf" ] && command -v pactl >/dev/null 2>&1 \
       && ask "Set up the BASS slider? (adds a PipeWire virtual output and makes it your default)" n; then BASS=yes; else BASS=no; fi
fi
if [ "$BASS" = yes ]; then
    mkdir -p "$HOME/.config/pipewire/pipewire.conf.d"
    cp "$SRC/config_pipewire/zephyr-bass.conf" "$HOME/.config/pipewire/pipewire.conf.d/" && ok "bass filter installed"
    systemctl --user restart pipewire pipewire-pulse wireplumber 2>/dev/null && sleep 2
    if pactl list short sinks 2>/dev/null | grep -q zephyr_bass_sink; then
        pactl set-default-sink zephyr_bass_sink && ok "default output: zephyr_bass_sink"
    else
        warn "the bass sink did not appear: check  journalctl --user -u pipewire -n 30"
    fi
else
    ok "bass filter skipped"
fi

if [ "$KEYS" = yes ]; then
    if [ -x "$DEST/scripts/install-keybinds.sh" ]; then
        bash "$DEST/scripts/install-keybinds.sh" install | sed 's/^/  /'
    fi
else
    ok "keys skipped"
fi

# ----------------------------------------------------------------------------
step "9/9  Starting the shell"
if [ "$RESTART" = yes ]; then
    ZEPHYR_DIR="$DEST" "$HOME/.local/bin/toggle-zephyr" restart | sed 's/^/  /'
else
    ok "not restarted (run:  toggle-zephyr restart)"
fi

cat << DONE

${B}Done.${N}
  Theme switcher        SUPER + ALT + T
  Wallpaper switcher    SUPER + ALT + P
  Settings              move the pointer to the left edge, then press SET
  Right sidebar         move the pointer to the right edge
  Toggle the shell      toggle-zephyr            (restart | stop | start | status)
  Logs (run by hand)    qs -c $DEST/ -n
  Undo                  tar xzf $BACKUP -C $(dirname "$DEST")   and   cp $MAIN.liqma-bak $MAIN
DONE
```

---

## Using it

- **Toggle the shell:** `toggle-zephyr` (also `start`, `stop`, `restart`, `status`). Bind it to a key if you like.
  It is the Zephyr version of the old `toggle-dotmarchy` script.
- **From a terminal:** `qs ipc call sidebar toggle`, `qs ipc call switcher show theme|wallpaper`. If Omarchy's own
  shell is running too, `qs` may complain about more than one instance; the keys above do not have that problem.
- **Grab the water (liquid bar):** press on an empty part of the bar, pull, let go.
- **Grab a fish:** press on it in the right sidebar and drag.

## Settings, page by page

| Page | Contents |
|---|---|
| DISPLAY | Monitors, brightness, scale x1 to x4 (through `omarchy-hyprland-monitor-scaling`), night light |
| SOUND | Output and input devices, volume, mute |
| NETWORK | Wi-Fi on/off, live stats, DNS provider, known and other networks |
| BLUETOOTH | Power, scan, paired and nearby devices |
| POWER | Battery, power profile, lock, suspend, restart, shut down |
| BAR | Position, size, theme, accent colour, music effect, widgets |
| THEME | Omarchy themes and fonts |
| SWITCHER | Look of the wallpaper switcher and of the theme switcher, install / remove the keys |
| OMARCHY | Toggles (night light, notifications, stay awake, screensaver, top bar, suspend, touchpad) and idle times |
| PLUGIN STORE | plugins.omarchy.org: search, install, enable, disable, remove |
| LIQMA | Sidebars, music effect, number of fish, restart the shell |

The window title bar moves the window (double-click to maximize). Edges and corners resize it.

---

## Project layout

```
quickshell/                     your project folder
├── shell.qml  Main.qml  Config.qml  Colors.qml      yours (setup only edits two lines of Main.qml)
├── cava.conf                   cava settings (kept if you already have one)
├── Cava.qml                    one shared cava reader (singleton)
├── ZSettings.qml               all options, saved automatically (singleton)
├── components/
│   ├── ZBar.qml  SlimeShader.*  BarFlat.frag          the main bar and its water / flat themes
│   ├── WaterSidebar.qml  WaterPanel.frag              right sidebar
│   ├── FishSim.qml  FishLayer.*  FishOverlay.qml      the fish
│   ├── LeftDock.qml  InfoGauge.qml  SysInfo.qml       left dock
│   ├── PluginPanel.qml  *Content.qml                  plugin panels and settings pages
│   ├── SettingsWindow.qml  StoreContent.qml           settings window, plugin store
│   ├── Switcher.qml  SwitcherLayouts.js  CardImage.frag  StylePreview.qml   wallpaper / theme switchers
│   └── Water*.qml / *.frag, LiquidCard.qml            water widgets (sliders, buttons, cards)
└── scripts/                    small helpers the pages call (python3 / bash)
    ├── toggle-zephyr  install-keybinds.sh  plugin-install.sh  plugins-catalog.py  switcher-data.py
    └── wifi-* bt-* audio-* power-* display-* omarchy-* theme-* sysinfo.py ...
config_pipewire/zephyr-bass.conf     optional bass filter
setup.sh  README.md
```

## Where things are saved

| File | What |
|---|---|
| `~/.local/state/zephyr/settings.json` | All options of the shell |
| `~/.local/state/zephyr/pins.json` | Plugins pinned in the dock |
| `~/.cache/zephyr/plugins-catalog.json` | Saved copy of the plugin catalog (works offline) |
| `~/.config/omarchy/shell.json` | Idle times written by the OMARCHY page (backup: `shell.json.zephyr-bak`) |
| `~/.config/hypr/bindings.lua` | A marked Liqma block with the two keys (backup: `bindings.lua.liqma-bak`) |
| `<project>/Main.qml.liqma-bak` | Your `Main.qml` before setup |
| `<project>.backup-<date>.tar.gz` | Your whole project before setup |

## Troubleshooting

| Problem | Fix |
|---|---|
| `Failed to load configuration ... qmldir ... unexpected token` | A file name with a space or a bracket, like `Main (Copy).qml`, is in the project. `setup.sh` moves them out; or do it by hand: `find ~/Downloads/zephyr/quickshell -name '*[ ()]*'` |
| A part is blank or an image does not show | A shader is not compiled. Run `setup.sh` again and read the "Compiling the shaders" step |
| `Unresolvable import ... Commons` | A leftover `WaterCardBackground.qml`. Delete it (`setup.sh` does) |
| The keys do nothing | The shell must be running. Check `hyprctl globalshortcuts` for `liqma:theme` and `liqma:wallpaper`; run `bash scripts/install-keybinds.sh install` |
| Scale buttons do nothing | Your Hyprland uses the Lua config, where `hyprctl keyword` is rejected. The page uses `omarchy-hyprland-monitor-scaling`; the status line under the buttons shows its answer |
| BASS says "setup" | Run `./setup.sh --bass`, then check `pactl list short sinks \| grep zephyr_bass_sink` |
| No music effects | Check `cava -p ~/Downloads/zephyr/quickshell/cava.conf` prints numbers while music plays; try `method = pipewire` in `cava.conf` |
| Plugin store is empty | Press REFRESH (needs internet once, then it works offline from the saved copy) |
| Anything else | Run `qs -c ~/Downloads/zephyr/quickshell/ -n` and read the first ERROR line |

## Known limits

- Only the first monitor is used for positions and sizes.
- The 3D ring is a flat 3D look (cards scale and turn), not a real 3D engine.
- Widgets of the old bar (Workspace, Clock, music line) keep their 80 px design and are scaled to the chosen bar size,
  so their own hover ripples are slightly off at other sizes.
- Only Wi-Fi, Bluetooth and Display have native plugin pages; other plugins get the details page.
- The plugin store installs through `omarchy plugin add <repository> --enable --yes`. That runs someone else's code
  inside your shell: install only plugins you trust.

## Uninstall

```bash
toggle-zephyr stop
bash ~/Downloads/zephyr/quickshell/scripts/install-keybinds.sh remove
cp ~/Downloads/zephyr/quickshell/Main.qml.liqma-bak ~/Downloads/zephyr/quickshell/Main.qml
# or restore the whole project from the backup that setup.sh made:
# tar xzf ~/Downloads/zephyr/quickshell.backup-<date>.tar.gz -C ~/Downloads/zephyr
rm -rf ~/.local/state/zephyr ~/.cache/zephyr
```
