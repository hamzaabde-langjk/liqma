import QtQuick
import Quickshell
import Quickshell.Io
import qs as Shell

// Options of this shell (Liqma): sidebars, the music effect, the aquarium
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    readonly property string headerTitle: "Liqma"
    readonly property string headerSub: "SHELL OPTIONS"
    readonly property bool on: root.panel ? root.panel.opened : false

    Column {
        id: col
        width: root.width
        spacing: 12

        Text {
            text: "SIDEBARS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Grid {
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            width: col.width
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                active: root.on
                label: "LEFT DOCK"
                sub: Shell.ZSettings.dockHover ? "Hover only" : "Always visible"
                level: Shell.ZSettings.dockHover ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("dockHover", !Shell.ZSettings.dockHover)
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                active: root.on
                label: "RIGHT EDGE"
                sub: Shell.ZSettings.sidebarHover ? "Opens on hover" : "Keybind only"
                level: Shell.ZSettings.sidebarHover ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("sidebarHover", !Shell.ZSettings.sidebarHover)
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                active: root.on
                label: "PLUGIN PANELS"
                sub: Shell.ZSettings.panelAutoClose ? "Auto-close" : "Stay open"
                level: Shell.ZSettings.panelAutoClose ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("panelAutoClose", !Shell.ZSettings.panelAutoClose)
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                active: root.on
                label: "NEON BARS"
                sub: Shell.ZSettings.neonBars ? "On" : "Off"
                level: Shell.ZSettings.neonBars ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("neonBars", !Shell.ZSettings.neonBars)
            }
        }

        Text {
            topPadding: 6
            text: "MUSIC EFFECT"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterHSlider {
            width: col.width
            active: root.on
            label: "NEON BAR LENGTH"
            value: (Shell.ZSettings.barScale - 0.3) / 1.2
            valueText: Math.round(Shell.ZSettings.barScale * 100) + "%"
            onMoved: v => Shell.ZSettings.set("barScale", 0.3 + v * 1.2)
        }
        WaterHSlider {
            width: col.width
            active: root.on
            label: "EDGE PUSH"
            value: Shell.ZSettings.edgeScale / 2.0
            valueText: Math.round(Shell.ZSettings.edgeScale * 100) + "%"
            onMoved: v => Shell.ZSettings.set("edgeScale", v * 2.0)
        }

        Text {
            topPadding: 6
            text: "AQUARIUM"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterHSlider {
            width: col.width
            active: root.on
            label: "FISH"
            value: Shell.ZSettings.fishCount / 8
            valueText: Shell.ZSettings.fishCount === 0 ? "off" : String(Shell.ZSettings.fishCount)
            onMoved: v => Shell.ZSettings.set("fishCount", Math.round(v * 8))
        }

        Text {
            topPadding: 6
            text: "SHELL"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterToggle {
            width: col.width
            height: 44
            label: "RESTART LIQMA"
            sub: "Stops the shell and starts it again (scripts/toggle-zephyr)"
            active: root.on
            onClicked: {
                restartProc.command = ["setsid", "-f", "bash", Quickshell.shellPath("scripts/toggle-zephyr"), "restart"]
                restartProc.running = true
            }
        }
        Process { id: restartProc }

        WaterToggle {
            width: col.width
            height: 44
            compact: true
            glyph: "RESET TO DEFAULTS"
            active: root.on
            onClicked: Shell.ZSettings.reset()
        }

        Text {
            width: col.width
            wrapMode: Text.WordWrap
            text: "Saved in ~/.local/state/zephyr/settings.json. Pinned plugins are in pins.json next to it."
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
    }
}
