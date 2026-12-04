import QtQuick
import qs as Shell

// Full control of the main bar: position, size, theme, colour, music effect, widgets
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    readonly property bool on: root.panel ? root.panel.opened : false
    readonly property string headerTitle: "Bar"
    readonly property string headerSub: Shell.ZSettings.barEnabled ? (Shell.ZSettings.barPosition.toUpperCase() + "  " + Shell.ZSettings.barTheme.toUpperCase()) : "HIDDEN"

    function title(t) { return t }

    Column {
        id: col
        width: root.width
        spacing: 12

        Text {
            text: "POSITION"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) / 2
                height: 44
                compact: true
                glyph: "TOP"
                active: root.on
                level: Shell.ZSettings.barPosition === "top" ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barPosition", "top")
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 44
                compact: true
                glyph: "BOTTOM"
                active: root.on
                level: Shell.ZSettings.barPosition === "bottom" ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barPosition", "bottom")
            }
        }

        WaterHSlider {
            width: col.width
            active: root.on
            label: "SIZE"
            value: (Shell.ZSettings.barHeight - 48) / 72
            valueText: Shell.ZSettings.barHeight + " px"
            onMoved: v => Shell.ZSettings.set("barHeight", Math.round((48 + v * 72) / 2) * 2)
        }

        Text {
            topPadding: 6
            text: "THEME"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Grid {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            width: col.width
            Repeater {
                model: [
                    { id: "liquid", t: "LIQUID", s: "Water you can grab" },
                    { id: "glass", t: "GLASS", s: "Frosted, see-through" },
                    { id: "solid", t: "SOLID", s: "Plain dark bar" },
                    { id: "neon", t: "NEON", s: "Glow and equalizer" }
                ]
                WaterToggle {
                    required property var modelData
                    width: (col.width - 8) / 2
                    height: 48
                    active: root.on
                    label: modelData.t
                    sub: modelData.s
                    level: Shell.ZSettings.barTheme === modelData.id ? 1.0 : 0.0
                    onClicked: Shell.ZSettings.set("barTheme", modelData.id)
                }
            }
        }
        WaterHSlider {
            width: col.width
            active: root.on
            label: "ACCENT COLOUR"
            value: Shell.ZSettings.barHue
            valueText: Math.round(Shell.ZSettings.barHue * 360) + " deg"
            onMoved: v => Shell.ZSettings.set("barHue", v)
        }

        Text {
            topPadding: 6
            text: "EFFECTS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Grid {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            width: col.width
            WaterToggle {
                width: (col.width - 8) / 2
                height: 48
                active: root.on
                label: "CAVA EFFECT"
                sub: Shell.ZSettings.barCava ? "Reacts to music" : "Off"
                level: Shell.ZSettings.barCava ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barCava", !Shell.ZSettings.barCava)
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 48
                active: root.on
                label: "MUSIC COLOUR"
                sub: Shell.ZSettings.barMusicColor ? "Drifts with music" : "Fixed"
                level: Shell.ZSettings.barMusicColor ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barMusicColor", !Shell.ZSettings.barMusicColor)
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 48
                active: root.on
                label: "WATER GRAB"
                sub: Shell.ZSettings.barGrab ? "Liquid theme only" : "Off"
                level: Shell.ZSettings.barGrab ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barGrab", !Shell.ZSettings.barGrab)
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 48
                active: root.on
                label: "BAR"
                sub: Shell.ZSettings.barEnabled ? "Visible" : "Hidden"
                level: Shell.ZSettings.barEnabled ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("barEnabled", !Shell.ZSettings.barEnabled)
            }
        }

        Text {
            topPadding: 6
            text: "WIDGETS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 16) / 3
                height: 44
                compact: true
                glyph: "WORKSPACES"
                active: root.on
                level: Shell.ZSettings.showWorkspace ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("showWorkspace", !Shell.ZSettings.showWorkspace)
            }
            WaterToggle {
                width: (col.width - 16) / 3
                height: 44
                compact: true
                glyph: "MUSIC LINE"
                active: root.on
                level: Shell.ZSettings.showMusic ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("showMusic", !Shell.ZSettings.showMusic)
            }
            WaterToggle {
                width: (col.width - 16) / 3
                height: 44
                compact: true
                glyph: "CLOCK"
                active: root.on
                level: Shell.ZSettings.showClock ? 1.0 : 0.0
                onClicked: Shell.ZSettings.set("showClock", !Shell.ZSettings.showClock)
            }
        }

        Text {
            width: col.width
            wrapMode: Text.WordWrap
            text: "The sidebars and the left dock move out of the way of the bar. If the bar is hidden here, bring it back with the BAR switch."
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
    }
}
