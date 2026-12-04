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
