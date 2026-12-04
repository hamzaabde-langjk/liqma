import QtQuick
import Quickshell
import Quickshell.Io

// Native liquid Bluetooth page (bluetoothctl)
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ powered: false, name: "", paired: [], nearby: [] })
    property bool scanning: false

    readonly property string headerTitle: "Bluetooth"
    readonly property string headerSub: !info.powered ? "OFF" : (info.name ? info.name.toUpperCase() : "ON")

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/bt-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/bt-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.info = JSON.parse(text) } catch (e) { }
            }
        }
    }

    Process {
        id: actProc
        onExited: (exitCode, exitStatus) => {
            root.scanning = false
            afterAct.restart()
        }
    }

    Timer {
        id: afterAct
        interval: 1200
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
        spacing: 14

        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) * 0.6
                height: 40
                label: "BLUETOOTH"
                sub: root.info.powered ? "On" : "Off"
                level: root.info.powered ? 1.0 : 0.0
                onClicked: root.act(["power", root.info.powered ? "off" : "on"])
            }
            WaterToggle {
                width: (col.width - 8) * 0.4
                height: 40
                compact: true
                glyph: root.scanning ? "SCANNING" : "SCAN"
                level: root.scanning ? 1.0 : 0.0
                unavailable: !root.info.powered
                onClicked: {
                    root.scanning = true
                    root.act(["scan"])
                }
            }
        }

        Text {
            text: "PAIRED DEVICES"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Text {
            visible: root.info.paired.length === 0
            text: root.info.powered ? "No paired devices" : "Bluetooth is off"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }
        Repeater {
            model: root.info.paired
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.name
                sub: (modelData.connected ? "Connected" : "Paired") + (modelData.battery !== null ? "  " + modelData.battery + "%" : "")
                level: modelData.connected ? 1.0 : 0.0
                onClicked: root.act([modelData.connected ? "disconnect" : "connect", modelData.mac])
            }
        }

        Text {
            visible: root.info.nearby.length > 0
            text: "NEARBY"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Repeater {
            model: root.info.nearby.slice(0, 8)
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.name
                sub: "Tap to pair"
                onClicked: root.act(["pair", modelData.mac])
            }
        }
    }
}
