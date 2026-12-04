import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness through brightnessctl
Item {
    id: root
    visible: false
    width: 0
    height: 0

    property bool active: false          // poll only while the sidebar is open
    property real value: 0.5             // 0..1
    property bool available: true
    property double holdUntil: 0         // ignore polled values right after the user moved the slider

    function setValue(v) {
        value = Math.max(0.05, Math.min(1, v))   // never go fully black
        holdUntil = Date.now() + 1200
        writeTimer.restart()
    }

    Timer {
        id: writeTimer
        interval: 70
        onTriggered: root.write()
    }

    property bool dirty: false
    function write() {
        if (writer.running) {
            dirty = true
            return
        }
        writer.command = ["brightnessctl", "-q", "set", Math.round(value * 100) + "%"]
        writer.running = true
    }

    Process {
        id: writer
        onExited: (exitCode, exitStatus) => {
            if (root.dirty) {
                root.dirty = false
                root.write()
            }
        }
    }

    // brightnessctl -m  ->  device,class,current,percent,max
    Process {
        id: reader
        command: ["brightnessctl", "-m"]
        stdout: SplitParser {
            onRead: data => {
                var f = data.split(",")
                if (f.length < 4) return
                var pct = parseFloat(f[3])
                if (isNaN(pct)) return
                root.available = true
                if (Date.now() > root.holdUntil) root.value = pct / 100
            }
        }
        onExited: (exitCode, exitStatus) => { if (exitCode !== 0) root.available = false }
    }

    Timer {
        interval: 2500
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!reader.running) reader.running = true
    }
}
