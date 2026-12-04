import QtQuick
import Quickshell
import Quickshell.Io

// Real power settings: battery, power profile, lock / suspend / restart / shut down
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ bat: null, status: "", ac: false, profile: "", profiles: [] })
    property string confirm: ""

    readonly property string headerTitle: "Power"
    readonly property string headerSub: info.bat !== null ? info.bat + "%  " + info.status.toUpperCase() : (info.ac ? "ON AC POWER" : "NO BATTERY")

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/power-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    function dangerous(what) {
        if (confirm === what) {
            confirm = ""
            act([what])
        } else {
            confirm = what
            confirmTimer.restart()
        }
    }

    Timer {
        id: confirmTimer
        interval: 3000
        onTriggered: root.confirm = ""
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/power-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.info = JSON.parse(text) } catch (e) { }
            }
        }
    }

    Process {
        id: actProc
        onExited: (exitCode, exitStatus) => afterAct.restart()
    }

    Timer {
        id: afterAct
        interval: 600
        onTriggered: if (!infoProc.running) infoProc.running = true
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
        spacing: 12

        Text {
            text: "BATTERY"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterHSlider {
            width: col.width
            visible: root.info.bat !== null
            interactive: false
            label: root.info.status.toUpperCase()
            value: (root.info.bat || 0) / 100
            valueText: (root.info.bat || 0) + "%"
        }
        Text {
            visible: root.info.bat === null
            text: "No battery found"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }

        Text {
            topPadding: 6
            text: "POWER PROFILE"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            Repeater {
                model: root.info.profiles
                WaterToggle {
                    required property var modelData
                    width: (col.width - 8 * (root.info.profiles.length - 1)) / Math.max(1, root.info.profiles.length)
                    height: 42
                    compact: true
                    glyph: modelData === "power-saver" ? "SAVER" : (modelData === "performance" ? "PERFORMANCE" : modelData.toUpperCase())
                    level: root.info.profile === modelData ? 1.0 : 0.0
                    onClicked: root.act(["profile", modelData])
                }
            }
        }
        Text {
            visible: root.info.profiles.length === 0
            text: "powerprofilesctl not available"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }

        Text {
            topPadding: 6
            text: "SESSION"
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
                glyph: "LOCK"
                onClicked: root.act(["lock"])
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 44
                compact: true
                glyph: "SUSPEND"
                onClicked: root.act(["suspend"])
            }
        }
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) / 2
                height: 44
                compact: true
                glyph: root.confirm === "reboot" ? "TAP AGAIN" : "RESTART"
                level: root.confirm === "reboot" ? 1.0 : 0.0
                onClicked: root.dangerous("reboot")
            }
            WaterToggle {
                width: (col.width - 8) / 2
                height: 44
                compact: true
                glyph: root.confirm === "poweroff" ? "TAP AGAIN" : "SHUT DOWN"
                level: root.confirm === "poweroff" ? 1.0 : 0.0
                onClicked: root.dangerous("poweroff")
            }
        }
    }
}
