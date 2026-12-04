import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi, Bluetooth, night light, do-not-disturb and power profile.
// Reads all states with scripts/states.sh and changes them with scripts/action.sh
Item {
    id: root
    visible: false
    width: 0
    height: 0

    property bool active: false
    property bool wifi: false
    property bool bt: false
    property bool night: false
    property bool dnd: false
    property string power: "balanced"

    function refresh() {
        if (!states.running) states.running = true
    }

    function toggle(name) {
        if (action.running) return
        // optimistic update, the refresh below corrects it if the command failed
        if (name === "wifi") wifi = !wifi
        else if (name === "bt") bt = !bt
        else if (name === "night") night = !night
        else if (name === "dnd") dnd = !dnd
        else if (name === "power")
            power = power === "power-saver" ? "balanced" : (power === "balanced" ? "performance" : "power-saver")

        action.command = ["bash", Quickshell.shellPath("scripts/action.sh"), name]
        action.running = true
    }

    Process {
        id: action
        onExited: (exitCode, exitStatus) => refreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: 600
        onTriggered: root.refresh()
    }

    Process {
        id: states
        command: ["bash", Quickshell.shellPath("scripts/states.sh")]
        stdout: SplitParser {
            onRead: data => {
                var i = data.indexOf("=")
                if (i < 0) return
                var k = data.substring(0, i)
                var v = data.substring(i + 1).trim()
                if (k === "wifi") root.wifi = (v === "1")
                else if (k === "bt") root.bt = (v === "1")
                else if (k === "night") root.night = (v === "1")
                else if (k === "dnd") root.dnd = (v === "1")
                else if (k === "power" && v.length > 0) root.power = v
            }
        }
    }

    Timer {
        interval: 3000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
