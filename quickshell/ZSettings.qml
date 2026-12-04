pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Zephyr shell settings, saved in ~/.local/state/zephyr/settings.json
Singleton {
    id: root

    property bool dockHover: true          // left dock only appears on hover
    property bool sidebarHover: true       // right sidebar opens when the pointer touches the edge
    property bool panelAutoClose: true     // plugin panels close when the pointer leaves
    property bool neonBars: true           // neon equalizer bars in the sidebars
    property real barScale: 1.0            // 0.3 .. 1.5
    property real edgeScale: 1.0           // 0 .. 2
    property int fishCount: 6              // 0 .. 8 swimming fish in the right sidebar
    property string wallpaperStyle: "slant"   // look of the wallpaper switcher: slant | fan | strips | ring
    property string themeStyle: "strips"      // look of the theme switcher
    property int settingsW: 900           // size of the settings window
    property int settingsH: 720

    // ---- top / bottom bar ----
    property bool barEnabled: true
    property string barPosition: "top"     // "top" | "bottom"
    property int barHeight: 80             // 48 .. 120 px
    property string barTheme: "liquid"     // "liquid" | "glass" | "solid" | "neon"
    property real barHue: 0.0              // 0 .. 1 = a full turn of the accent colour
    property bool barCava: true            // music effect on the bar
    property bool barMusicColor: true      // colour drifts while music plays
    property bool barGrab: true            // grab the water with the mouse (liquid theme)
    property bool showWorkspace: true
    property bool showMusic: true
    property bool showClock: true

    // space taken by the bar, used by the sidebars and the dock so nothing overlaps it
    readonly property bool barAtTop: barEnabled && barPosition === "top"
    readonly property bool barAtBottom: barEnabled && barPosition === "bottom"
    readonly property real topInset: barAtTop ? barHeight : 0
    readonly property real bottomInset: barAtBottom ? barHeight : 0

    readonly property var keys: ["dockHover", "sidebarHover", "panelAutoClose", "neonBars", "barScale", "edgeScale", "fishCount", "settingsW", "settingsH", "wallpaperStyle", "themeStyle",
                              "barEnabled", "barPosition", "barHeight", "barTheme", "barHue", "barCava",
                              "barMusicColor", "barGrab", "showWorkspace", "showMusic", "showClock"]

    function set(k, v) {
        root[k] = v
        saveTimer.restart()
    }

    function reset() {
        dockHover = true
        sidebarHover = true
        panelAutoClose = true
        neonBars = true
        barScale = 1.0
        edgeScale = 1.0
        fishCount = 6
        wallpaperStyle = "slant"
        themeStyle = "strips"
        settingsW = 900
        settingsH = 720
        barEnabled = true
        barPosition = "top"
        barHeight = 80
        barTheme = "liquid"
        barHue = 0.0
        barCava = true
        barMusicColor = true
        barGrab = true
        showWorkspace = true
        showMusic = true
        showClock = true
        saveTimer.restart()
    }

    function load(text) {
        try {
            var o = JSON.parse(text)
            for (var i = 0; i < keys.length; i++) {
                var k = keys[i]
                if (o[k] !== undefined) root[k] = o[k]
            }
        } catch (e) {
        }
    }

    Process {
        running: true
        command: ["bash", "-c", "cat \"$HOME/.local/state/zephyr/settings.json\" 2>/dev/null"]
        stdout: SplitParser {
            onRead: data => root.load(data)
        }
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: root.save()
    }

    property bool dirty: false
    function save() {
        if (saver.running) {
            dirty = true
            return
        }
        var o = {}
        for (var i = 0; i < keys.length; i++) o[keys[i]] = root[keys[i]]
        saver.command = ["bash", "-c",
            "mkdir -p \"$HOME/.local/state/zephyr\" && printf '%s' \"$1\" > \"$HOME/.local/state/zephyr/settings.json\"",
            "_", JSON.stringify(o)]
        saver.running = true
    }

    Process {
        id: saver
        onExited: (exitCode, exitStatus) => {
            if (root.dirty) {
                root.dirty = false
                root.save()
            }
        }
    }
}
