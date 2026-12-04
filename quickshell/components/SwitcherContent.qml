import QtQuick
import Quickshell
import Quickshell.Io
import qs as Shell

// Settings page: pick the look of the wallpaper switcher and of the theme switcher
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    readonly property bool on: root.panel ? root.panel.opened : false
    readonly property string headerTitle: "Switcher"
    readonly property string headerSub: "WALLPAPER AND THEME PICKERS"

    readonly property var styles: [
        { id: "slant", t: "SLANT", s: "Slanted strips" },
        { id: "fan", t: "FAN", s: "Cards in an arc" },
        { id: "strips", t: "STRIPS", s: "Wide card, thin sides" },
        { id: "ring", t: "3D RING", s: "Turning 3D carousel" },
        { id: "spotlight", t: "SPOTLIGHT", s: "Full picture + rail" },
        { id: "grid", t: "GRID", s: "Gallery of thumbnails" },
        { id: "stack", t: "STACK", s: "Pile of photos" },
        { id: "wheel", t: "WHEEL", s: "Big curved wheel" },
        { id: "bubbles", t: "BUBBLES", s: "Round floating pictures" }
    ]
    readonly property int perRow: Math.max(2, Math.floor((col.width + 10) / 175))
    readonly property var sections: [
        { key: "wallpaperStyle", mode: "wallpaper", title: "WALLPAPER SWITCHER" },
        { key: "themeStyle", mode: "theme", title: "THEME SWITCHER" }
    ]

    Column {
        id: col
        width: root.width
        spacing: 12

        Repeater {
            model: root.sections

            Column {
                id: sec
                required property var modelData
                width: col.width
                spacing: 10

                Text {
                    topPadding: 6
                    text: sec.modelData.title
                    color: "#bfe6fa"
                    font.pixelSize: 10
                    font.letterSpacing: 2
                    font.family: "monospace"
                }

                Grid {
                    columns: root.perRow
                    columnSpacing: 10
                    rowSpacing: 10
                    width: col.width

                    Repeater {
                        model: root.styles

                        Column {
                            id: cell
                            required property var modelData
                            readonly property bool picked: Shell.ZSettings[sec.modelData.key] === modelData.id
                            width: (col.width - (root.perRow - 1) * 10) / root.perRow
                            spacing: 6

                            StylePreview {
                                width: cell.width
                                height: 70
                                style: cell.modelData.id
                                selected: cell.picked
                            }
                            WaterToggle {
                                width: cell.width
                                height: 46
                                active: root.on
                                label: cell.modelData.t
                                sub: cell.modelData.s
                                level: cell.picked ? 1.0 : 0.0
                                onClicked: Shell.ZSettings.set(sec.modelData.key, cell.modelData.id)
                            }
                        }
                    }
                }

                WaterToggle {
                    width: col.width
                    height: 44
                    compact: true
                    glyph: "OPEN THE " + sec.modelData.title
                    active: root.on
                    onClicked: {
                        if (root.panel && root.panel.openSwitcher) root.panel.openSwitcher(sec.modelData.mode)
                    }
                }
            }
        }

        Text {
            topPadding: 6
            text: "KEYS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) / 2
                height: 46
                active: root.on
                label: "SUPER + ALT + T"
                sub: "Theme switcher"
                onClicked: { if (root.panel && root.panel.openSwitcher) root.panel.openSwitcher("theme") }
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 46
                active: root.on
                label: "SUPER + ALT + P"
                sub: "Background switcher"
                onClicked: { if (root.panel && root.panel.openSwitcher) root.panel.openSwitcher("wallpaper") }
            }
        }
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) * 0.6
                height: 44
                compact: true
                glyph: "INSTALL THE KEYS"
                active: root.on
                onClicked: root.keys("install")
            }
            WaterToggle {
                width: (col.width - 8) * 0.4
                height: 44
                compact: true
                glyph: "REMOVE THE KEYS"
                active: root.on
                onClicked: root.keys("remove")
            }
        }
        Text {
            visible: root.status !== ""
            width: col.width
            wrapMode: Text.WordWrap
            text: root.status
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
        Text {
            width: col.width
            wrapMode: Text.WordWrap
            text: "INSTALL THE KEYS adds SUPER+ALT+T and SUPER+ALT+P to ~/.config/hypr/bindings.lua (a backup is kept as bindings.lua.liqma-bak) and reloads Hyprland. In the switcher: left / right or scroll to move (up / down move a row in GRID), Enter applies, Esc cancels, type to filter, click a card to select it and click it again to apply."
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
    }

    property string status: ""

    function keys(action) {
        if (keyProc.running) return
        status = action === "install" ? "Installing the keys ..." : "Removing the keys ..."
        keyProc.command = ["bash", Quickshell.shellPath("scripts/install-keybinds.sh"), action]
        keyProc.running = true
    }

    Process {
        id: keyProc
        stdout: StdioCollector { id: keyOut }
        stderr: StdioCollector { id: keyErr }
        onExited: (exitCode, exitStatus) => {
            var msg = (keyOut.text + " " + keyErr.text).trim()
            root.status = exitCode === 0 ? msg : ("Failed: " + msg)
        }
    }
}
