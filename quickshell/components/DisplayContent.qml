import QtQuick
import Quickshell
import Quickshell.Io

// Native liquid Display page: monitors, brightness, scale, night light
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ monitors: [], brightness: null, night: false })
    property real wantBrightness: -1

    readonly property var primary: info.monitors.length > 0 ? info.monitors[0] : null
    readonly property string headerTitle: "Display"
    readonly property string headerSub: primary ? primary.w + "x" + primary.h + " @ " + primary.hz + " HZ" : "NO MONITOR"

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/display-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/display-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var o = JSON.parse(text)
                    if (root.wantBrightness < 0) root.info = o
                    else {
                        o.brightness = root.info.brightness
                        root.info = o
                    }
                } catch (e) { }
            }
        }
    }

    property string status: ""

    Process {
        id: actProc
        stdout: StdioCollector { id: actOut }
        stderr: StdioCollector { id: actErr }
        onExited: (exitCode, exitStatus) => {
            var msg = (actErr.text + " " + actOut.text).trim()
            root.status = exitCode === 0 ? (msg !== "" ? msg : "") : ("Failed: " + msg)
            afterAct.restart()
        }
    }

    Timer {
        id: afterAct
        interval: 700
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    // brightness slider: write at most every 90 ms
    Timer {
        id: brightTimer
        interval: 90
        onTriggered: {
            if (root.wantBrightness < 0) return
            if (actProc.running) { brightTimer.restart(); return }
            root.act(["brightness", Math.round(root.wantBrightness)])
            root.wantBrightness = -1
        }
    }

    Timer {
        interval: 4000
        running: root.panel && root.panel.opened
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    Column {
        id: col
        width: root.width
        spacing: 14

        Text {
            text: "MONITORS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Repeater {
            model: root.info.monitors
            Item {
                required property var modelData
                width: col.width
                height: 18
                Text {
                    text: modelData.name
                    color: "#bfe6fa"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
                Text {
                    anchors.right: parent.right
                    text: modelData.w + "x" + modelData.h + "  " + modelData.hz + " Hz  x" + modelData.scale
                    color: "#f2fbff"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
            }
        }

        Text {
            text: "BRIGHTNESS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterHSlider {
            width: col.width
            label: "LIGHT"
            visible: root.info.brightness !== null
            value: (root.wantBrightness >= 0 ? root.wantBrightness : (root.info.brightness || 0)) / 100
            valueText: Math.round(root.wantBrightness >= 0 ? root.wantBrightness : (root.info.brightness || 0)) + "%"
            onMoved: v => {
                var pct = Math.max(5, Math.round(v * 100))
                root.wantBrightness = pct
                root.info = { monitors: root.info.monitors, brightness: pct, night: root.info.night }
                brightTimer.restart()
            }
        }
        Text {
            visible: root.info.brightness === null
            text: "brightnessctl not available"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }

        Text {
            text: "SCALE"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Grid {
            columns: 3
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: [1.0, 1.25, 1.5, 2.0, 3.0, 4.0]
                WaterToggle {
                    required property var modelData
                    width: (col.width - 16) / 3
                    height: 38
                    compact: true
                    glyph: "x" + modelData
                    unavailable: root.primary === null
                    level: root.primary && Math.abs(root.primary.scale - modelData) < 0.01 ? 1.0 : 0.0
                    onClicked: root.act(["scale", modelData, root.primary.name])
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

        WaterToggle {
            width: col.width
            height: 44
            label: "NIGHT LIGHT"
            sub: root.info.night ? "On" : "Off"
            level: root.info.night ? 1.0 : 0.0
            onClicked: root.act(["night"])
        }
    }
}
