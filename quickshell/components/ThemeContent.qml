import QtQuick
import Quickshell
import Quickshell.Io

// Omarchy themes and fonts (omarchy theme list/set, omarchy font list/set)
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ themes: [], fonts: [], current: "" })
    property string status: ""
    property bool busy: false

    readonly property string headerTitle: "Appearance"
    readonly property string headerSub: info.current ? ("THEME  " + info.current.toUpperCase()) : "THEMES AND FONTS"

    function norm(s) { return s.toLowerCase().replace(/[\s_]+/g, "-") }

    function act(args) {
        if (actProc.running) return
        status = "Applying..."
        actProc.command = ["bash", Quickshell.shellPath("scripts/theme-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/theme-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.info = JSON.parse(text) } catch (e) { }
            }
        }
    }

    Process {
        id: actProc
        stdout: StdioCollector { id: actOut }
        stderr: StdioCollector { id: actErr }
        onExited: (exitCode, exitStatus) => {
            var msg = (actErr.text + " " + actOut.text).trim()
            root.status = exitCode === 0 ? "Done" : ("Failed: " + msg)
            infoProc.running = true
        }
    }

    // read once when the page opens (the list is long, so no polling)
    Component.onCompleted: infoProc.running = true

    Column {
        id: col
        width: root.width
        spacing: 12

        Text {
            text: "THEMES"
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
                model: root.info.themes
                WaterToggle {
                    required property var modelData
                    width: (col.width - 8) / 2
                    height: 40
                    compact: true
                    glyph: modelData
                    level: root.norm(modelData) === root.norm(root.info.current) ? 1.0 : 0.0
                    onClicked: root.act(["theme", modelData])
                }
            }
        }
        Text {
            visible: root.info.themes.length === 0
            text: "omarchy theme list returned nothing"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }

        Text {
            topPadding: 6
            visible: root.info.fonts.length > 0
            text: "FONTS"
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
                model: root.info.fonts
                WaterToggle {
                    required property var modelData
                    width: (col.width - 8) / 2
                    height: 40
                    compact: true
                    glyph: modelData
                    onClicked: root.act(["font", modelData])
                }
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
    }
}
